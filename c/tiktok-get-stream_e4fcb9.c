// abstraction-provenance: {"artifact_sha256": "4c5336f4b4992df1bcd552c8e0a9baeb381baa7aebf26abe06ed97510d988ab5", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "c"}
// tiktok-get-stream.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define FALLBACK_TIMEOUT_SECONDS 45
#define FALLBACK_MAX_OUTPUT (1024 * 1024)
#define MAX_FIELD 8192

typedef struct {
    int code;
    char *stdout_data;
    char *stderr_data;
} Execution;

typedef struct {
    bool success;
    char status[64];
    char method[32];
    char username[256];
    char url[MAX_FIELD];
    char quality[64];
    char message[MAX_FIELD];
    char error[MAX_FIELD];
    char reason[MAX_FIELD];
    char raw[MAX_FIELD * 3];
} Result;

static void log_message(const char *format, ...)
{
    va_list ap;
    va_start(ap, format);
    vfprintf(stderr, format, ap);
    fputc('\n', stderr);
    va_end(ap);
}

static void copy_string(char *dst, size_t size, const char *src)
{
    if (size == 0)
        return;
    snprintf(dst, size, "%s", src ? src : "");
}

static char *trim(char *s)
{
    size_t len;
    while (*s && isspace((unsigned char)*s))
        s++;
    len = strlen(s);
    while (len && isspace((unsigned char)s[len - 1]))
        s[--len] = '\0';
    return s;
}

static char *json_string_field(const char *json, const char *key)
{
    char needle[256];
    const char *p;
    char *out;
    size_t used = 0;

    snprintf(needle, sizeof needle, "\"%s\"", key);
    p = strstr(json, needle);
    if (!p)
        return NULL;
    p += strlen(needle);
    while (*p && isspace((unsigned char)*p))
        p++;
    if (*p++ != ':')
        return NULL;
    while (*p && isspace((unsigned char)*p))
        p++;
    if (*p++ != '"')
        return NULL;

    out = calloc(MAX_FIELD, 1);
    if (!out)
        return NULL;

    while (*p && *p != '"' && used + 1 < MAX_FIELD) {
        if (*p == '\\') {
            p++;
            if (!*p)
                break;
            switch (*p) {
                case 'n': out[used++] = '\n'; break;
                case 'r': out[used++] = '\r'; break;
                case 't': out[used++] = '\t'; break;
                case 'b': out[used++] = '\b'; break;
                case 'f': out[used++] = '\f'; break;
                default: out[used++] = *p; break;
            }
        } else {
            out[used++] = *p;
        }
        p++;
    }
    out[used] = '\0';
    return out;
}

static bool json_true_field(const char *json, const char *key)
{
    char needle[256];
    const char *p;
    snprintf(needle, sizeof needle, "\"%s\"", key);
    p = strstr(json, needle);
    if (!p)
        return false;
    p += strlen(needle);
    while (*p && isspace((unsigned char)*p))
        p++;
    if (*p++ != ':')
        return false;
    while (*p && isspace((unsigned char)*p))
        p++;
    return strncmp(p, "true", 4) == 0;
}

static bool valid_stream_url(const char *url)
{
    const char *host;
    const char *path;
    const char *end;
    char hostname[512];
    size_t n;

    if (strncmp(url, "https://", 8) != 0)
        return false;
    host = url + 8;
    end = strpbrk(host, "/?#");
    if (!end)
        return false;
    n = (size_t)(end - host);
    if (n == 0 || n >= sizeof hostname)
        return false;
    memcpy(hostname, host, n);
    hostname[n] = '\0';

    if (strchr(hostname, '@') || strchr(hostname, ':'))
        return false;
    if (!strstr(hostname, "tiktokcdn"))
        return false;

    path = end;
    end = strpbrk(path, "?#");
    n = end ? (size_t)(end - path) : strlen(path);
    if (n < 4 || strcasecmp(path + n - 4, ".flv") != 0)
        return false;

    return true;
}

static bool normalize_username(const char *input, char *output, size_t size)
{
    const unsigned char *p = (const unsigned char *)input;
    size_t used = 0;

    if (*p == '@')
        p++;
    if (!*p || strlen((const char *)p) >= size)
        return false;

    while (*p) {
        if (!(isalnum(*p) || *p == '_' || *p == '.' || *p == '-'))
            return false;
        output[used++] = (char)*p++;
    }
    output[used] = '\0';
    return true;
}

static bool valid_quality(const char *quality)
{
    static const char *qualities[] = {
        "original", "1080p60", "720p60", "720p", "540p", "360p", "auto"
    };
    size_t i;
    for (i = 0; i < sizeof qualities / sizeof qualities[0]; i++)
        if (strcmp(quality, qualities[i]) == 0)
            return true;
    return false;
}

static double monotonic_seconds(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec / 1000000000.0;
}

static void append_output(char **buffer, size_t *used, const char *data,
                          size_t length, bool *overflow)
{
    if (*used + length > FALLBACK_MAX_OUTPUT) {
        *overflow = true;
        return;
    }
    if (*used + length + 1 > FALLBACK_MAX_OUTPUT + 1) {
        *overflow = true;
        return;
    }
    memcpy(*buffer + *used, data, length);
    *used += length;
    (*buffer)[*used] = '\0';
}

static Execution run_fallback(const char *script, char *const args[])
{
    Execution result = { 2, NULL, NULL };
    int out_pipe[2], err_pipe[2];
    pid_t pid;
    size_t out_used = 0, err_used = 0;
    bool out_open = true, err_open = true, overflow = false;
    bool timed_out = false;
    int status = 0;
    double started;

    result.stdout_data = calloc(FALLBACK_MAX_OUTPUT + 1, 1);
    result.stderr_data = calloc(FALLBACK_MAX_OUTPUT + 1, 1);
    if (!result.stdout_data || !result.stderr_data)
        return result;
    if (pipe(out_pipe) != 0 || pipe(err_pipe) != 0)
        return result;

    pid = fork();
    if (pid < 0) {
        close(out_pipe[0]); close(out_pipe[1]);
        close(err_pipe[0]); close(err_pipe[1]);
        return result;
    }
    if (pid == 0) {
        setpgid(0, 0);
        close(out_pipe[0]);
        close(err_pipe[0]);
        close(STDIN_FILENO);
        dup2(out_pipe[1], STDOUT_FILENO);
        dup2(err_pipe[1], STDERR_FILENO);
        close(out_pipe[1]);
        close(err_pipe[1]);
        execv("/bin/bash", (char *const[]){"bash", (char *)script,
              args[0], args[1], args[2], NULL});
        _exit(127);
    }

    setpgid(pid, pid);
    close(out_pipe[1]);
    close(err_pipe[1]);
    fcntl(out_pipe[0], F_SETFL, fcntl(out_pipe[0], F_GETFL) | O_NONBLOCK);
    fcntl(err_pipe[0], F_SETFL, fcntl(err_pipe[0], F_GETFL) | O_NONBLOCK);
    started = monotonic_seconds();

    while (out_open || err_open) {
        fd_set readfds;
        struct timeval tv;
        int maxfd = -1;
        char chunk[8192];
        int ready;

        if (!timed_out && monotonic_seconds() - started >= FALLBACK_TIMEOUT_SECONDS) {
            timed_out = true;
            kill(-pid, SIGTERM);
            sleep(3);
            if (waitpid(pid, &status, WNOHANG) == 0)
                kill(-pid, SIGKILL);
        }

        FD_ZERO(&readfds);
        if (out_open) {
            FD_SET(out_pipe[0], &readfds);
            maxfd = out_pipe[0];
        }
        if (err_open) {
            FD_SET(err_pipe[0], &readfds);
            if (err_pipe[0] > maxfd)
                maxfd = err_pipe[0];
        }
        tv.tv_sec = 0;
        tv.tv_usec = 200000;
        ready = select(maxfd + 1, &readfds, NULL, NULL, &tv);

        if (ready > 0 && out_open && FD_ISSET(out_pipe[0], &readfds)) {
            ssize_t n = read(out_pipe[0], chunk, sizeof chunk);
            if (n == 0) {
                out_open = false;
                close(out_pipe[0]);
            } else if (n > 0) {
                append_output(&result.stdout_data, &out_used, chunk, (size_t)n, &overflow);
            }
        }
        if (ready > 0 && err_open && FD_ISSET(err_pipe[0], &readfds)) {
            ssize_t n = read(err_pipe[0], chunk, sizeof chunk);
            if (n == 0) {
                err_open = false;
                close(err_pipe[0]);
            } else if (n > 0) {
                append_output(&result.stderr_data, &err_used, chunk, (size_t)n, &overflow);
            }
        }

        if (overflow) {
            kill(-pid, SIGTERM);
            kill(-pid, SIGKILL);
            break;
        }

        if (!out_open && !err_open)
            break;
    }

    if (out_open) close(out_pipe[0]);
    if (err_open) close(err_pipe[0]);
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR)
        ;

    if (overflow) {
        result.code = 2;
        result.stdout_data[0] = '\0';
        copy_string(result.stderr_data, FALLBACK_MAX_OUTPUT + 1,
                    "fallback output exceeded limit");
    } else if (timed_out) {
        result.code = 2;
        if (err_used + 16 < FALLBACK_MAX_OUTPUT) {
            strcat(result.stderr_data, "\nfallback timeout");
        }
    } else if (WIFEXITED(status)) {
        result.code = WEXITSTATUS(status);
    } else {
        result.code = 2;
    }

    trim(result.stdout_data);
    trim(result.stderr_data);
    return result;
}

static void init_result(Result *result, const char *method, const char *username)
{
    memset(result, 0, sizeof *result);
    copy_string(result->method, sizeof result->method, method);
    copy_string(result->username, sizeof result->username, username);
}

static Result parse_fallback(const char *method, const char *username,
                             const Execution *execution)
{
    Result result;
    char *url = NULL, *status = NULL, *message = NULL, *error = NULL;
    char *quality = NULL, *reason = NULL;

    init_result(&result, method, username);

    if (execution->stdout_data && execution->stdout_data[0] == '{')
        copy_string(result.raw, sizeof result.raw, execution->stdout_data);
    else if (execution->stderr_data && execution->stderr_data[0] == '{')
        copy_string(result.raw, sizeof result.raw, execution->stderr_data);

    if (result.raw[0]) {
        result.success = json_true_field(result.raw, "success");
        url = json_string_field(result.raw, "url");
        status = json_string_field(result.raw, "status");
        message = json_string_field(result.raw, "message");
        error = json_string_field(result.raw, "error");
        quality = json_string_field(result.raw, "quality");
        reason = json_string_field(result.raw, "reason");

        if (url)
            copy_string(result.url, sizeof result.url, url);
        if (status)
            copy_string(result.status, sizeof result.status, status);
        if (message)
            copy_string(result.message, sizeof result.message, message);
        if (error)
            copy_string(result.error, sizeof result.error, error);
        if (quality)
            copy_string(result.quality, sizeof result.quality, quality);
        if (reason)
            copy_string(result.reason, sizeof result.reason, reason);

        if (result.success && !valid_stream_url(result.url)) {
            result.success = false;
            copy_string(result.status, sizeof result.status, "technical_error");
            copy_string(result.message, sizeof result.message,
                        "Extractor returned a URL that is not an allowed HTTPS TikTok CDN FLV URL");
        }
        if (!result.status[0])
            copy_string(result.status, sizeof result.status,
                        result.success ? "live" : "technical_error");
    } else {
        copy_string(result.status, sizeof result.status,
                    execution->code == 75 ? "overloaded" : "technical_error");
        if (execution->stderr_data && execution->stderr_data[0])
            copy_string(result.message, sizeof result.message, execution->stderr_data);
        else {
            snprintf(result.message, sizeof result.message,
                     "fallback exited %d", execution->code);
        }
    }

    free(url);
    free(status);
    free(message);
    free(error);
    free(quality);
    free(reason);
    return result;
}

static void executable_directory(const char *argv0, char *out, size_t size)
{
    const char *slash = strrchr(argv0, '/');
    if (!slash) {
        copy_string(out, size, ".");
    } else {
        size_t n = (size_t)(slash - argv0);
        if (n >= size)
            n = size - 1;
        memcpy(out, argv0, n);
        out[n] = '\0';
        if (!out[0])
            copy_string(out, size, "/");
    }
}

static Result run_streamlink(const char *base, const char *username,
                             const char *quality)
{
    char script[1024];
    char *args[3];
    Execution execution;
    Result result;

    snprintf(script, sizeof script, "%s/extraction-methods/extract-tiktok-streamlink.sh", base);
    args[0] = (char *)username;
    args[1] = (char *)quality;
    args[2] = "--json";
    execution = run_fallback(script, args);
    result = parse_fallback("streamlink", username, &execution);
    free(execution.stdout_data);
    free(execution.stderr_data);
    return result;
}

static Result run_ytdlp(const char *base, const char *username,
                        const char *quality)
{
    const char *format;
    char script[1024];
    char *args[3];
    Execution execution;
    Result result;

    if (strcmp(quality, "original") == 0)
        format = "hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld";
    else if (strcmp(quality, "1080p60") == 0)
        format = "hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld";
    else if (strcmp(quality, "720p60") == 0)
        format = "hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld";
    else if (strcmp(quality, "720p") == 0)
        format = "hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld";
    else if (strcmp(quality, "540p") == 0)
        format = "hls-sd/hls-ld/flv-sd/flv-ld";
    else if (strcmp(quality, "360p") == 0)
        format = "hls-ld/flv-ld";
    else
        format = "hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld";

    snprintf(script, sizeof script, "%s/extraction-methods/extract-tiktok-yt-dlp.sh", base);
    args[0] = (char *)username;
    args[1] = (char *)format;
    args[2] = "--json";
    execution = run_fallback(script, args);
    result = parse_fallback("yt-dlp", username, &execution);
    free(execution.stdout_data);
    free(execution.stderr_data);
    return result;
}

static const char *first_nonempty(const char *a, const char *b, const char *fallback)
{
    if (a && *a) return a;
    if (b && *b) return b;
    return fallback;
}

static void json_print_string(const char *s)
{
    const unsigned char *p = (const unsigned char *)(s ? s : "");
    putchar('"');
    while (*p) {
        switch (*p) {
            case '"': fputs("\\\"", stdout); break;
            case '\\': fputs("\\\\", stdout); break;
            case '\n': fputs("\\n", stdout); break;
            case '\r': fputs("\\r", stdout); break;
            case '\t': fputs("\\t", stdout); break;
            default:
                if (*p < 0x20)
                    printf("\\u%04x", *p);
                else
                    putchar(*p);
        }
        p++;
    }
    putchar('"');
}

static int result_exit_code(const Result *result)
{
    if (result->success)
        return 0;
    if (strcmp(result->status, "overloaded") == 0)
        return 75;
    if (strcmp(result->status, "dependency_missing") == 0 ||
        strcmp(result->status, "technical_error") == 0)
        return 2;
    return 1;
}

int main(int argc, char **argv)
{
    char username[256], base[1024], quality[64] = "auto";
    bool json_output = false;
    int i;
    Result playwright, streamlink, ytdlp, final_result;

    if (argc < 2) {
        fprintf(stderr, "Usage: tiktok-get-stream <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]\n");
        return 1;
    }

    if (!normalize_username(argv[1], username, sizeof username)) {
        fprintf(stderr, "Invalid TikTok username\n");
        return 64;
    }

    for (i = 2; i < argc; i++) {
        if (strcmp(argv[i], "--json") == 0) {
            json_output = true;
        } else if (argv[i][0] != '-') {
            copy_string(quality, sizeof quality, argv[i]);
        }
    }

    if (!valid_quality(quality)) {
        fprintf(stderr, "Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto\n");
        return 64;
    }

    executable_directory(argv[0], base, sizeof base);

    log_message("[1/3] Trying Playwright for @%s...", username);
    init_result(&playwright, "playwright", username);
    copy_string(playwright.status, sizeof playwright.status, "dependency_missing");
    copy_string(playwright.error, sizeof playwright.error,
                "Playwright Chromium integration is unavailable in this C build");

    log_message("Playwright result: %s", playwright.error);

    log_message("[2/3] Trying streamlink for @%s (quality: %s)...", username, quality);
    streamlink = run_streamlink(base, username, quality);
    if (streamlink.success) {
        final_result = streamlink;
        goto print_result;
    }
    if (strcmp(streamlink.status, "restricted") == 0 ||
        strcmp(streamlink.status, "overloaded") == 0) {
        final_result = streamlink;
        goto print_result;
    }
    log_message("Streamlink result: %s",
                first_nonempty(streamlink.message, streamlink.error, "failed"));

    log_message("[3/3] Trying yt-dlp for @%s...", username);
    ytdlp = run_ytdlp(base, username, quality);
    if (ytdlp.success) {
        final_result = ytdlp;
        goto print_result;
    }
    if (strcmp(ytdlp.status, "restricted") == 0 ||
        strcmp(ytdlp.status, "overloaded") == 0) {
        final_result = ytdlp;
        goto print_result;
    }
    log_message("yt-dlp result: %s",
                first_nonempty(ytdlp.message, ytdlp.error, "failed"));

    init_result(&final_result, "", username);
    copy_string(final_result.status, sizeof final_result.status,
                (strcmp(streamlink.status, "offline") == 0 &&
                 strcmp(ytdlp.status, "offline") == 0) ? "offline" : "technical_error");
    snprintf(final_result.message, sizeof final_result.message,
             "All extraction methods failed (Playwright, streamlink, yt-dlp).");
    snprintf(final_result.reason, sizeof final_result.reason,
             "Playwright: %s; streamlink: %s; yt-dlp: %s",
             first_nonempty(playwright.reason, playwright.error, "failed"),
             first_nonempty(streamlink.message, streamlink.error, "failed"),
             first_nonempty(ytdlp.message, ytdlp.error, "failed"));

print_result:
    if (json_output) {
        printf("{\n  \"success\": %s,\n  \"status\": ", final_result.success ? "true" : "false");
        json_print_string(final_result.status);
        if (final_result.username[0]) {
            fputs(",\n  \"username\": ", stdout);
            json_print_string(final_result.username);
        }
        if (final_result.method[0]) {
            fputs(",\n  \"method\": ", stdout);
            json_print_string(final_result.method);
        }
        if (final_result.url[0]) {
            fputs(",\n  \"url\": ", stdout);
            json_print_string(final_result.url);
        }
        if (final_result.quality[0]) {
            fputs(",\n  \"quality\": ", stdout);
            json_print_string(final_result.quality);
        }
        if (final_result.message[0]) {
            fputs(",\n  \"message\": ", stdout);
            json_print_string(final_result.message);
        }
        if (final_result.error[0]) {
            fputs(",\n  \"error\": ", stdout);
            json_print_string(final_result.error);
        }
        if (final_result.reason[0]) {
            fputs(",\n  \"reason\": ", stdout);
            json_print_string(final_result.reason);
        }
        fputs("\n}\n", stdout);
    } else if (final_result.success) {
        puts(final_result.url);
    } else {
        fprintf(stderr, "%s\n",
                first_nonempty(final_result.message, final_result.error, "Stream extraction failed"));
    }

    return result_exit_code(&final_result);
}
