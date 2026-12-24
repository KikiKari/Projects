// abstraction-provenance: {"artifact_sha256": "d36394a6934a60c7739335bffaf80f393dde88281489146036d18839391e0546", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "c"}
// tiktok-get-stream.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <ctype.h>
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define MAX_URLS 100
#define MAX_URL_LENGTH 16384
#define MAX_LOG_SIZE (128U * 1024U * 1024U)

typedef struct {
    char url[MAX_URL_LENGTH];
    int quality;
    char timestamp[32];
} Stream;

static void iso_timestamp(char out[32]) {
    time_t now = time(NULL);
    struct tm tm_now;
    gmtime_r(&now, &tm_now);
    strftime(out, 32, "%Y-%m-%dT%H:%M:%S.000Z", &tm_now);
}

static void json_string(const char *value) {
    putchar('"');
    for (const unsigned char *p = (const unsigned char *)value; *p; ++p) {
        switch (*p) {
            case '"': fputs("\\\"", stdout); break;
            case '\\': fputs("\\\\", stdout); break;
            case '\b': fputs("\\b", stdout); break;
            case '\f': fputs("\\f", stdout); break;
            case '\n': fputs("\\n", stdout); break;
            case '\r': fputs("\\r", stdout); break;
            case '\t': fputs("\\t", stdout); break;
            default:
                if (*p < 0x20)
                    printf("\\u%04x", *p);
                else
                    putchar(*p);
        }
    }
    putchar('"');
}

static int is_executable_file(const char *path) {
    return path && access(path, X_OK) == 0;
}

static int find_chromium(char *out, size_t out_size) {
    const char *env_paths[] = {
        "PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH",
        "CHROMIUM_PATH",
        "CHROME_PATH",
        NULL
    };

    for (int i = 0; env_paths[i]; ++i) {
        const char *value = getenv(env_paths[i]);
        if (value && is_executable_file(value)) {
            snprintf(out, out_size, "%s", value);
            return 1;
        }
    }

    const char *paths[] = {
        "chromium",
        "chromium-browser",
        "google-chrome",
        "google-chrome-stable",
        NULL
    };

    const char *path_env = getenv("PATH");
    if (!path_env)
        path_env = "/usr/local/bin:/usr/bin:/bin";

    char *path_copy = strdup(path_env);
    if (!path_copy)
        return 0;

    for (char *save = NULL, *dir = strtok_r(path_copy, ":", &save);
         dir;
         dir = strtok_r(NULL, ":", &save)) {
        for (int i = 0; paths[i]; ++i) {
            char candidate[4096];
            snprintf(candidate, sizeof(candidate), "%s/%s", *dir ? dir : ".", paths[i]);
            if (is_executable_file(candidate)) {
                snprintf(out, out_size, "%s", candidate);
                free(path_copy);
                return 1;
            }
        }
    }

    free(path_copy);
    return 0;
}

static void print_dependency_error(const char *message) {
    char timestamp[32];
    iso_timestamp(timestamp);
    fputs("{\"error\":true,\"status\":\"dependency_missing\","
          "\"method\":\"playwright_network_basic\",\"message\":", stderr);
    char escaped[8192];
    snprintf(escaped, sizeof(escaped), "Playwright Chromium unavailable: %s", message);
    /* JSON output is written through a temporary stream buffer. */
    FILE *tmp = tmpfile();
    if (tmp) {
        for (const unsigned char *p = (const unsigned char *)escaped; *p; ++p) {
            if (*p == '"' || *p == '\\') {
                fputc('\\', tmp);
                fputc(*p, tmp);
            } else if (*p == '\n') {
                fputs("\\n", tmp);
            } else if (*p == '\r') {
                fputs("\\r", tmp);
            } else {
                fputc(*p, tmp);
            }
        }
        rewind(tmp);
        fputc('"', stderr);
        int c;
        while ((c = fgetc(tmp)) != EOF)
            fputc(c, stderr);
        fputc('"', stderr);
        fclose(tmp);
    } else {
        fputs("\"Playwright Chromium unavailable\"", stderr);
    }
    fprintf(stderr, ",\"timestamp\":\"%s\"}\n", timestamp);
}

static int valid_username_char(unsigned char c) {
    return isalnum(c) || c == '_' || c == '.' || c == '-';
}

static int normalize_username(const char *input, char *output, size_t output_size,
                              char *error, size_t error_size) {
    if (!input) {
        snprintf(error, error_size, "Username is required");
        return 0;
    }

    while (isspace((unsigned char)*input))
        ++input;

    size_t length = strlen(input);
    while (length > 0 && isspace((unsigned char)input[length - 1]))
        --length;

    if (length && input[0] == '@') {
        ++input;
        --length;
    }

    if (length == 0) {
        snprintf(error, error_size, "Username must not be empty");
        return 0;
    }
    if (length >= output_size) {
        snprintf(error, error_size, "Username is too long");
        return 0;
    }

    for (size_t i = 0; i < length; ++i) {
        if (!valid_username_char((unsigned char)input[i])) {
            snprintf(error, error_size, "Username contains invalid characters");
            return 0;
        }
    }

    memcpy(output, input, length);
    output[length] = '\0';
    return 1;
}

static int env_truthy(const char *name) {
    const char *value = getenv(name);
    if (!value || !*value)
        return 0;
    return !(strcasecmp(value, "0") == 0 ||
             strcasecmp(value, "false") == 0 ||
             strcasecmp(value, "no") == 0);
}

static int is_forced_offline(void) {
    return env_truthy("TIKTOK_FORCE_OFFLINE") ||
           env_truthy("TIKTOK_FORCE_OFFLINE_PLAYWRIGHT_NETWORK_BASIC");
}

static int enforce_load_limit(void) {
    if (env_truthy("TIKTOK_PLAYWRIGHT_NETWORK_BASIC_LOAD_LIMIT_EXCEEDED") ||
        env_truthy("TIKTOK_LOAD_LIMIT_EXCEEDED"))
        return 1;

    const char *limit = getenv("TIKTOK_PLAYWRIGHT_NETWORK_BASIC_LOAD_LIMIT");
    if (!limit)
        return 0;

    char *end = NULL;
    long value = strtol(limit, &end, 10);
    return end != limit && *end == '\0' && value <= 0;
}

static int extract_quality(const char *url) {
    for (const char *p = url; *p; ++p) {
        if (isdigit((unsigned char)*p)) {
            char *end = NULL;
            long value = strtol(p, &end, 10);
            if (end != p && *end == 'p' && value > 0 && value < 10000)
                return (int)value;
            p = end ? end - 1 : p;
        }
    }
    return 0;
}

static int is_flv_url(const char *url) {
    const char *end = strpbrk(url, "?#");
    size_t length = end ? (size_t)(end - url) : strlen(url);
    if (length < 4)
        return 0;
    return strncasecmp(url + length - 4, ".flv", 4) == 0;
}

static int contains_success_status(const char *log, size_t length, size_t position) {
    size_t start = position > 6000 ? position - 6000 : 0;
    size_t end = position + 6000 < length ? position + 6000 : length;

    for (size_t i = start; i + 12 < end; ++i) {
        if (memcmp(log + i, "HTTP/1.", 7) == 0) {
            size_t j = i + 7;
            while (j < end && log[j] != ' ' && log[j] != '\\' && log[j] != '\r')
                ++j;
            if (j < end && log[j] == ' ') {
                ++j;
                if (j + 2 < end && log[j] == '2' &&
                    isdigit((unsigned char)log[j + 1]) &&
                    isdigit((unsigned char)log[j + 2]))
                    return 1;
            }
        }

        if (i + 14 < end && memcmp(log + i, "\"status\"", 8) == 0) {
            size_t j = i + 8;
            while (j < end && (isspace((unsigned char)log[j]) || log[j] == ':'))
                ++j;
            if (j + 2 < end && log[j] == '2' &&
                isdigit((unsigned char)log[j + 1]) &&
                isdigit((unsigned char)log[j + 2]) &&
                (j + 3 == end || !isdigit((unsigned char)log[j + 3])))
                return 1;
        }
    }
    return 0;
}

static int append_candidate(Stream streams[], int count, const char *url) {
    if (count >= MAX_URLS || strlen(url) >= MAX_URL_LENGTH)
        return count;

    for (int i = 0; i < count; ++i) {
        if (strcmp(streams[i].url, url) == 0)
            return count;
    }

    snprintf(streams[count].url, sizeof(streams[count].url), "%s", url);
    streams[count].quality = extract_quality(url);
    iso_timestamp(streams[count].timestamp);
    return count + 1;
}

static void decode_json_string(const char **cursor, char *out, size_t out_size) {
    const char *p = *cursor;
    size_t used = 0;
    if (*p == '"')
        ++p;

    while (*p && *p != '"' && used + 1 < out_size) {
        unsigned char c = (unsigned char)*p++;
        if (c == '\\' && *p) {
            c = (unsigned char)*p++;
            switch (c) {
                case 'n': c = '\n'; break;
                case 'r': c = '\r'; break;
                case 't': c = '\t'; break;
                case 'b': c = '\b'; break;
                case 'f': c = '\f'; break;
                case '/': c = '/'; break;
                case 'u':
                    if (isxdigit((unsigned char)p[0]) &&
                        isxdigit((unsigned char)p[1]) &&
                        isxdigit((unsigned char)p[2]) &&
                        isxdigit((unsigned char)p[3])) {
                        unsigned int code = 0;
                        for (int i = 0; i < 4; ++i) {
                            char h = *p++;
                            code <<= 4;
                            if (h >= '0' && h <= '9')
                                code |= (unsigned int)(h - '0');
                            else if (h >= 'a' && h <= 'f')
                                code |= (unsigned int)(h - 'a' + 10);
                            else
                                code |= (unsigned int)(h - 'A' + 10);
                        }
                        c = code < 128 ? (unsigned char)code : '?';
                    }
                    break;
                default: break;
            }
        }
        out[used++] = (char)c;
    }
    out[used] = '\0';
    if (*p == '"')
        ++p;
    *cursor = p;
}

static int collect_streams(const char *log, size_t length, Stream streams[]) {
    int count = 0;
    const char *cursor = log;
    const char *limit = log + length;

    while (cursor < limit && count < MAX_URLS) {
        const char *key = strstr(cursor, "\"url\"");
        if (!key || key >= limit)
            break;

        const char *colon = strchr(key, ':');
        if (!colon || colon >= limit)
            break;
        const char *value = colon + 1;
        while (value < limit && isspace((unsigned char)*value))
            ++value;
        if (value >= limit || *value != '"') {
            cursor = colon + 1;
            continue;
        }

        char url[MAX_URL_LENGTH];
        decode_json_string(&value, url, sizeof(url));
        cursor = value;

        if (strncmp(url, "https://", 8) != 0 || !is_flv_url(url))
            continue;

        size_t position = (size_t)(key - log);
        if (!contains_success_status(log, length, position))
            continue;

        count = append_candidate(streams, count, url);
    }

    return count;
}

static int compare_streams(const void *left, const void *right) {
    const Stream *a = (const Stream *)left;
    const Stream *b = (const Stream *)right;
    return b->quality - a->quality;
}

static void print_offline(const char *username) {
    char timestamp[32];
    iso_timestamp(timestamp);
    fprintf(stderr, "{\"success\":false,\"status\":\"offline\","
            "\"method\":\"playwright\",\"username\":");
    FILE *tmp = tmpfile();
    if (tmp) {
        /* Escape the username using the same JSON string rules. */
        for (const unsigned char *p = (const unsigned char *)username; *p; ++p) {
            if (*p == '"' || *p == '\\') {
                fputc('\\', tmp);
                fputc(*p, tmp);
            } else if (*p < 0x20) {
                fprintf(tmp, "\\u%04x", *p);
            } else {
                fputc(*p, tmp);
            }
        }
        rewind(tmp);
        fputc('"', stderr);
        int c;
        while ((c = fgetc(tmp)) != EOF)
            fputc(c, stderr);
        fputc('"', stderr);
        fclose(tmp);
    } else {
        fputs("\"\"", stderr);
    }
    fprintf(stderr, ",\"isLive\":false,"
            "\"error\":\"No stream URLs found - user may not be live\","
            "\"timestamp\":\"%s\"}\n", timestamp);
}

static void print_technical_error(const char *message) {
    char timestamp[32];
    iso_timestamp(timestamp);
    fprintf(stderr, "{\"error\":true,\"status\":\"technical_error\","
            "\"method\":\"playwright\",\"message\":");
    FILE *tmp = tmpfile();
    if (tmp) {
        for (const unsigned char *p = (const unsigned char *)message; *p; ++p) {
            if (*p == '"' || *p == '\\') {
                fputc('\\', tmp);
                fputc(*p, tmp);
            } else if (*p == '\n') {
                fputs("\\n", tmp);
            } else if (*p == '\r') {
                fputs("\\r", tmp);
            } else {
                fputc(*p, tmp);
            }
        }
        rewind(tmp);
        fputc('"', stderr);
        int c;
        while ((c = fgetc(tmp)) != EOF)
            fputc(c, stderr);
        fputc('"', stderr);
        fclose(tmp);
    } else {
        fputs("\"Browser operation failed\"", stderr);
    }
    fprintf(stderr, ",\"timestamp\":\"%s\"}\n", timestamp);
}

static int run_chromium(const char *executable, const char *username,
                        const char *netlog_path) {
    char url[2048];
    snprintf(url, sizeof(url), "https://www.tiktok.com/@%s/live", username);

    pid_t child = fork();
    if (child < 0)
        return -1;

    if (child == 0) {
        int nullfd = open("/dev/null", O_WRONLY);
        if (nullfd >= 0) {
            dup2(nullfd, STDOUT_FILENO);
            dup2(nullfd, STDERR_FILENO);
            close(nullfd);
        }

        execl(executable, executable,
              "--headless",
              "--no-sandbox",
              "--disable-gpu",
              "--disable-dev-shm-usage",
              "--disable-background-networking",
              "--disable-default-apps",
              "--no-first-run",
              "--disable-extensions",
              "--run-all-compositor-stages-before-draw",
              "--virtual-time-budget=15000",
              "--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
              "--log-net-log",
              netlog_path,
              "--net-log-capture-mode=Everything",
              "--dump-dom",
              url,
              (char *)NULL);
        _exit(127);
    }

    time_t started = time(NULL);
    int status = 0;
    for (;;) {
        pid_t result = waitpid(child, &status, WNOHANG);
        if (result == child)
            break;
        if (result < 0 && errno != EINTR)
            return -1;
        if (time(NULL) - started > 60) {
            kill(child, SIGKILL);
            waitpid(child, &status, 0);
            errno = ETIMEDOUT;
            return -1;
        }
        struct timespec delay = {0, 100000000};
        nanosleep(&delay, NULL);
    }

    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        errno = EIO;
        return -1;
    }
    return 0;
}

int main(int argc, char **argv) {
    char username[256];
    char error[512];

    if (argc < 2 || !normalize_username(argc > 1 ? argv[1] : NULL,
                                        username, sizeof(username),
                                        error, sizeof(error))) {
        fprintf(stderr, "Usage: node tiktok-get-stream.js <username>\n");
        if (argc < 2)
            fprintf(stderr, "Username is required\n");
        else
            fprintf(stderr, "%s\n", error);
        return 64;
    }

    if (enforce_load_limit())
        return 75;

    int json_output = 0;
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--json") == 0)
            json_output = 1;
    }

    if (is_forced_offline())
        return 1;

    char chromium[4096];
    if (!find_chromium(chromium, sizeof(chromium))) {
        print_dependency_error("executable not found");
        return 2;
    }

    char netlog_path[] = "/tmp/tiktok-netlog-XXXXXX";
    int temp_fd = mkstemp(netlog_path);
    if (temp_fd < 0) {
        print_technical_error(strerror(errno));
        return 2;
    }
    close(temp_fd);
    unlink(netlog_path);

    if (run_chromium(chromium, username, netlog_path) != 0) {
        char message[512];
        snprintf(message, sizeof(message), "Chromium navigation failed: %s",
                 strerror(errno));
        unlink(netlog_path);
        print_technical_error(message);
        return 2;
    }

    FILE *file = fopen(netlog_path, "rb");
    if (!file) {
        char message[512];
        snprintf(message, sizeof(message), "Could not read Chromium network log: %s",
                 strerror(errno));
        unlink(netlog_path);
        print_technical_error(message);
        return 2;
    }

    struct stat st;
    if (fstat(fileno(file), &st) != 0 || st.st_size < 0 ||
        (unsigned long long)st.st_size > MAX_LOG_SIZE) {
        fclose(file);
        unlink(netlog_path);
        print_technical_error("Chromium network log is too large or unreadable");
        return 2;
    }

    size_t length = (size_t)st.st_size;
    char *log = (char *)malloc(length + 1);
    if (!log) {
        fclose(file);
        unlink(netlog_path);
        print_technical_error("Out of memory while reading Chromium network log");
        return 2;
    }
    size_t read_length = fread(log, 1, length, file);
    fclose(file);
    unlink(netlog_path);
    log[read_length] = '\0';

    Stream streams[MAX_URLS];
    int count = collect_streams(log, read_length, streams);
    free(log);

    if (count == 0) {
        print_offline(username);
        return 1;
    }

    qsort(streams, (size_t)count, sizeof(Stream), compare_streams);

    if (!json_output) {
        puts(streams[0].url);
        return 0;
    }

    char timestamp[32];
    iso_timestamp(timestamp);
    int output_count = count < 10 ? count : 10;

    printf("{\"success\":true,\"status\":\"live\",\"method\":\"playwright\","
           "\"username\":");
    json_string(username);
    printf(",\"isLive\":true,\"streamCount\":%d,\"streams\":[", count);

    for (int i = 0; i < output_count; ++i) {
        if (i)
            putchar(',');
        printf("{\"url\":");
        json_string(streams[i].url);
        printf(",\"status\":200,\"timestamp\":");
        json_string(streams[i].timestamp);
        printf(",\"quality\":");
        if (streams[i].quality > 0) {
            char quality[32];
            snprintf(quality, sizeof(quality), "%dp", streams[i].quality);
            json_string(quality);
        } else {
            json_string("unknown");
        }
        putchar('}');
    }

    printf("],\"url\":");
    json_string(streams[0].url);
    printf(",\"timestamp\":\"%s\"}\n", timestamp);
    return 0;
}
