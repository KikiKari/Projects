// abstraction-provenance: {"artifact_sha256": "4eed7814206c3bf3b48187c059f4b60d235eca49bdad86a925a72b12d0dcf3ee", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "c"}
// websearch-crawl.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <ctype.h>
#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <unistd.h>

static char *read_all(int fd)
{
    size_t length = 0, capacity = 4096;
    char *buffer = malloc(capacity);
    if (!buffer)
        return NULL;

    for (;;) {
        if (length + 2048 + 1 > capacity) {
            capacity *= 2;
            char *grown = realloc(buffer, capacity);
            if (!grown) {
                free(buffer);
                return NULL;
            }
            buffer = grown;
        }

        ssize_t count = read(fd, buffer + length, capacity - length - 1);
        if (count == 0)
            break;
        if (count < 0) {
            if (errno == EINTR)
                continue;
            free(buffer);
            return NULL;
        }
        length += (size_t)count;
    }

    buffer[length] = '\0';
    return buffer;
}

static char *run_command(char *const argv[])
{
    int pipefd[2];
    if (pipe(pipefd) < 0)
        return NULL;

    pid_t pid = fork();
    if (pid < 0) {
        close(pipefd[0]);
        close(pipefd[1]);
        return NULL;
    }

    if (pid == 0) {
        close(pipefd[0]);
        if (dup2(pipefd[1], STDOUT_FILENO) < 0)
            _exit(127);
        close(pipefd[1]);
        execvp(argv[0], argv);
        _exit(127);
    }

    close(pipefd[1]);
    char *output = read_all(pipefd[0]);
    close(pipefd[0]);

    int status;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR)
        ;
    return output;
}

static char *json_escape(const char *value)
{
    size_t length = 0;
    for (const unsigned char *p = (const unsigned char *)value; *p; ++p) {
        if (*p == '"' || *p == '\\')
            length += 2;
        else if (*p < 0x20)
            length += 6;
        else
            length++;
    }

    char *escaped = malloc(length + 1);
    if (!escaped)
        return NULL;

    char *out = escaped;
    for (const unsigned char *p = (const unsigned char *)value; *p; ++p) {
        if (*p == '"' || *p == '\\') {
            *out++ = '\\';
            *out++ = (char)*p;
        } else if (*p < 0x20) {
            sprintf(out, "\\u%04x", *p);
            out += 6;
        } else {
            *out++ = (char)*p;
        }
    }
    *out = '\0';
    return escaped;
}

static void skip_whitespace(const char **cursor)
{
    while (isspace((unsigned char)**cursor))
        ++*cursor;
}

static void append_utf8(char *out, size_t *length, unsigned int codepoint)
{
    if (codepoint <= 0x7f) {
        out[(*length)++] = (char)codepoint;
    } else if (codepoint <= 0x7ff) {
        out[(*length)++] = (char)(0xc0 | (codepoint >> 6));
        out[(*length)++] = (char)(0x80 | (codepoint & 0x3f));
    } else if (codepoint <= 0xffff) {
        out[(*length)++] = (char)(0xe0 | (codepoint >> 12));
        out[(*length)++] = (char)(0x80 | ((codepoint >> 6) & 0x3f));
        out[(*length)++] = (char)(0x80 | (codepoint & 0x3f));
    } else {
        out[(*length)++] = (char)(0xf0 | (codepoint >> 18));
        out[(*length)++] = (char)(0x80 | ((codepoint >> 12) & 0x3f));
        out[(*length)++] = (char)(0x80 | ((codepoint >> 6) & 0x3f));
        out[(*length)++] = (char)(0x80 | (codepoint & 0x3f));
    }
}

static int hex_digit(char c)
{
    if (c >= '0' && c <= '9')
        return c - '0';
    if (c >= 'a' && c <= 'f')
        return c - 'a' + 10;
    if (c >= 'A' && c <= 'F')
        return c - 'A' + 10;
    return -1;
}

static char *parse_json_string(const char **cursor)
{
    if (**cursor != '"')
        return NULL;

    ++*cursor;
    size_t capacity = strlen(*cursor) + 1;
    char *result = malloc(capacity);
    if (!result)
        return NULL;

    size_t length = 0;
    while (**cursor && **cursor != '"') {
        unsigned char c = (unsigned char)*(*cursor)++;
        if (c == '\\') {
            char escaped = *(*cursor)++;
            switch (escaped) {
            case '"': result[length++] = '"'; break;
            case '\\': result[length++] = '\\'; break;
            case '/': result[length++] = '/'; break;
            case 'b': result[length++] = '\b'; break;
            case 'f': result[length++] = '\f'; break;
            case 'n': result[length++] = '\n'; break;
            case 'r': result[length++] = '\r'; break;
            case 't': result[length++] = '\t'; break;
            case 'u': {
                unsigned int codepoint = 0;
                int valid = 1;
                for (int i = 0; i < 4; ++i) {
                    int digit = hex_digit(**cursor);
                    if (digit < 0) {
                        valid = 0;
                        break;
                    }
                    codepoint = (codepoint << 4) | (unsigned int)digit;
                    ++*cursor;
                }
                if (valid)
                    append_utf8(result, &length, codepoint);
                break;
            }
            default:
                result[length++] = escaped;
                break;
            }
        } else {
            result[length++] = (char)c;
        }
    }

    if (**cursor == '"')
        ++*cursor;
    result[length] = '\0';
    return result;
}

static void skip_json_value(const char **cursor)
{
    skip_whitespace(cursor);

    if (**cursor == '"') {
        char *string = parse_json_string(cursor);
        free(string);
        return;
    }

    if (**cursor == '{' || **cursor == '[') {
        char closing = **cursor == '{' ? '}' : ']';
        ++*cursor;
        skip_whitespace(cursor);
        while (**cursor && **cursor != closing) {
            if (**cursor == ',' || **cursor == ':') {
                ++*cursor;
            } else {
                skip_json_value(cursor);
            }
            skip_whitespace(cursor);
        }
        if (**cursor == closing)
            ++*cursor;
        return;
    }

    while (**cursor && **cursor != ',' && **cursor != '}' &&
           **cursor != ']' && !isspace((unsigned char)**cursor))
        ++*cursor;
}

static char *json_root_field(const char *json, const char *field)
{
    const char *cursor = json;
    skip_whitespace(&cursor);
    if (*cursor != '{')
        return NULL;
    ++cursor;

    for (;;) {
        skip_whitespace(&cursor);
        if (*cursor != '"')
            return NULL;

        char *key = parse_json_string(&cursor);
        if (!key)
            return NULL;

        skip_whitespace(&cursor);
        if (*cursor != ':') {
            free(key);
            return NULL;
        }
        ++cursor;
        skip_whitespace(&cursor);

        if (strcmp(key, field) == 0) {
            free(key);
            if (*cursor == '"')
                return parse_json_string(&cursor);

            const char *start = cursor;
            skip_json_value(&cursor);
            size_t length = (size_t)(cursor - start);
            char *value = malloc(length + 1);
            if (!value)
                return NULL;
            memcpy(value, start, length);
            value[length] = '\0';
            if (strcmp(value, "null") == 0) {
                free(value);
                return NULL;
            }
            return value;
        }

        free(key);
        skip_json_value(&cursor);
        skip_whitespace(&cursor);
        if (*cursor != ',')
            return NULL;
        ++cursor;
    }
}

static char *get_api_key(void)
{
    const char *environment_key = getenv("FIRECRAWL_API_KEY");
    if (environment_key && *environment_key)
        return strdup(environment_key);

    const char *home = getenv("HOME");
    if (!home || !*home)
        home = ".";

    size_t path_length = strlen(home) + sizeof("/.openclaw/openclaw.env");
    char *path = malloc(path_length);
    if (!path)
        return strdup("");

    snprintf(path, path_length, "%s/.openclaw/openclaw.env", home);
    FILE *file = fopen(path, "r");
    free(path);
    if (!file)
        return strdup("");

    char *line = NULL;
    size_t capacity = 0;
    char *key = NULL;
    while (getline(&line, &capacity, file) != -1) {
        if (!strstr(line, "OPENROUTER"))
            continue;

        char *first_quote = strchr(line, '"');
        if (first_quote) {
            char *second_quote = strchr(first_quote + 1, '"');
            if (second_quote)
                key = strndup(first_quote + 1,
                              (size_t)(second_quote - first_quote - 1));
            else
                key = strdup(first_quote + 1);
        } else {
            key = strdup(line);
        }

        if (key) {
            size_t length = strlen(key);
            while (length > 0 && (key[length - 1] == '\n' || key[length - 1] == '\r'))
                key[--length] = '\0';
        }
        break;
    }

    free(line);
    fclose(file);
    return key ? key : strdup("");
}

static int make_directories(const char *path)
{
    if (!path || !*path)
        return -1;

    char *copy = strdup(path);
    if (!copy)
        return -1;

    size_t length = strlen(copy);
    while (length > 1 && copy[length - 1] == '/')
        copy[--length] = '\0';

    for (char *p = copy + 1; *p; ++p) {
        if (*p == '/') {
            *p = '\0';
            if (mkdir(copy, 0777) < 0 && errno != EEXIST) {
                free(copy);
                return -1;
            }
            *p = '/';
        }
    }

    int result = mkdir(copy, 0777);
    if (result < 0 && errno != EEXIST) {
        free(copy);
        return -1;
    }

    struct stat info;
    result = stat(copy, &info);
    free(copy);
    return result == 0 && S_ISDIR(info.st_mode) ? 0 : -1;
}

static char *curl_request(const char *url, const char *key,
                          const char *method, const char *body)
{
    char *authorization = NULL;
    if (asprintf(&authorization, "Authorization: Bearer %s", key) < 0)
        return NULL;

    char *argv_post[] = {
        "curl", "-s", "-X", (char *)method, (char *)url,
        "-H", authorization,
        "-H", "Content-Type: application/json",
        "-d", (char *)(body ? body : ""),
        NULL
    };
    char *argv_get[] = {
        "curl", "-s", (char *)url,
        "-H", authorization,
        NULL
    };

    char *response = run_command(body ? argv_post : argv_get);
    free(authorization);
    return response;
}

int main(int argc, char **argv)
{
    const char *website_url = argc > 1 ? argv[1] : "";
    const char *output_dir = argc > 2 ? argv[2] : "./crawled";

    if (!*website_url) {
        printf("Verwendung: %s <URL> [OUTPUT_DIR]\n", argv[0]);
        return 1;
    }

    if (make_directories(output_dir) < 0) {
        fprintf(stderr, "Fehler: Ausgabeverzeichnis konnte nicht erstellt werden\n");
        return 1;
    }

    char *api_key = get_api_key();
    if (!api_key) {
        fprintf(stderr, "Fehler: Speicher konnte nicht zugewiesen werden\n");
        return 1;
    }

    printf("Crawling %s...\n", website_url);
    fflush(stdout);

    char *escaped_url = json_escape(website_url);
    if (!escaped_url) {
        free(api_key);
        return 1;
    }

    char *request_body = NULL;
    if (asprintf(&request_body,
                 "{\"url\":\"%s\",\"limit\":100,"
                 "\"scrapeOptions\":{\"formats\":[\"markdown\"]}}",
                 escaped_url) < 0)
        request_body = NULL;
    free(escaped_url);

    if (!request_body) {
        free(api_key);
        return 1;
    }

    char *crawl_response = curl_request(
        "https://api.firecrawl.dev/v1/crawl", api_key, "POST", request_body);
    free(request_body);

    if (!crawl_response)
        crawl_response = strdup("");

    char *crawl_id = json_root_field(crawl_response, "id");
    if (!crawl_id || !*crawl_id) {
        printf("Fehler: Crawl konnte nicht gestartet werden\n");
        fputs(crawl_response, stdout);
        if (*crawl_response && crawl_response[strlen(crawl_response) - 1] != '\n')
            putchar('\n');
        free(crawl_id);
        free(crawl_response);
        free(api_key);
        return 1;
    }

    printf("Crawl ID: %s\n", crawl_id);
    fflush(stdout);

    for (;;) {
        char *status_url = NULL;
        if (asprintf(&status_url, "https://api.firecrawl.dev/v1/crawl/%s",
                     crawl_id) < 0)
            status_url = NULL;

        if (!status_url) {
            free(crawl_id);
            free(crawl_response);
            free(api_key);
            return 1;
        }

        char *status_response = curl_request(status_url, api_key, "GET", NULL);
        free(status_url);
        if (!status_response)
            status_response = strdup("");

        char *status = json_root_field(status_response, "status");
        if (!status)
            status = strdup("unknown");

        printf("Status: %s\n", status ? status : "unknown");
        fflush(stdout);

        if (status && strcmp(status, "completed") == 0) {
            time_t now = time(NULL);
            struct tm *local = localtime(&now);
            char date[16];
            if (!local || !strftime(date, sizeof(date), "%Y%m%d", local))
                strcpy(date, "00000000");

            char *output_path = NULL;
            if (asprintf(&output_path, "%s/%s_crawl.json", output_dir, date) >= 0) {
                FILE *output = fopen(output_path, "w");
                if (output) {
                    fputs(status_response, output);
                    fputc('\n', output);
                    fclose(output);
                }
                free(output_path);
            }

            printf("Gespeichert in %s\n", output_dir);
            free(status);
            free(status_response);
            break;
        } else if (status && strcmp(status, "failed") == 0) {
            printf("Crawl fehlgeschlagen\n");
            free(status);
            free(status_response);
            free(crawl_id);
            free(crawl_response);
            free(api_key);
            return 1;
        }

        free(status);
        free(status_response);
        sleep(5);
    }

    free(crawl_id);
    free(crawl_response);
    free(api_key);
    return 0;
}
