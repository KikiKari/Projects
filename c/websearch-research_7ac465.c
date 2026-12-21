// abstraction-provenance: {"artifact_sha256": "1be2813176d0dad599f2d4f6384e242136902dd4048c357e3b26149a9eb586fb", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "c"}
// websearch-research.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <fcntl.h>
#include <locale.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static int make_directories(const char *path)
{
    char *copy = strdup(path);
    if (copy == NULL)
        return -1;

    size_t len = strlen(copy);
    while (len > 1 && copy[len - 1] == '/')
        copy[--len] = '\0';

    for (char *p = copy + (copy[0] == '/'); ; ++p) {
        if (*p != '/' && *p != '\0')
            continue;

        char saved = *p;
        *p = '\0';

        if (copy[0] != '\0' && mkdir(copy, 0777) != 0 && errno != EEXIST) {
            free(copy);
            return -1;
        }

        if (saved == '\0')
            break;

        *p = saved;
    }

    struct stat st;
    int result = stat(copy, &st);
    if (result == 0 && !S_ISDIR(st.st_mode)) {
        errno = ENOTDIR;
        result = -1;
    }

    free(copy);
    return result;
}

static char *json_quote(const char *input)
{
    size_t len = strlen(input);
    if (len > (SIZE_MAX - 3) / 6)
        return NULL;

    char *output = malloc(len * 6 + 3);
    if (output == NULL)
        return NULL;

    char *p = output;
    *p++ = '"';

    for (const unsigned char *s = (const unsigned char *)input; *s; ++s) {
        switch (*s) {
        case '"':
            *p++ = '\\';
            *p++ = '"';
            break;
        case '\\':
            *p++ = '\\';
            *p++ = '\\';
            break;
        case '\b':
            *p++ = '\\';
            *p++ = 'b';
            break;
        case '\f':
            *p++ = '\\';
            *p++ = 'f';
            break;
        case '\n':
            *p++ = '\\';
            *p++ = 'n';
            break;
        case '\r':
            *p++ = '\\';
            *p++ = 'r';
            break;
        case '\t':
            *p++ = '\\';
            *p++ = 't';
            break;
        default:
            if (*s < 0x20) {
                sprintf(p, "\\u%04x", *s);
                p += 6;
            } else {
                *p++ = (char)*s;
            }
        }
    }

    *p++ = '"';
    *p = '\0';
    return output;
}

static char *make_request_body(const char *model, const char *query,
                               int use_exa)
{
    char *quoted_query = json_quote(query);
    if (quoted_query == NULL)
        return NULL;

    const char *suffix = use_exa ? "" : " troubleshooting";
    size_t query_len = strlen(query);
    size_t suffix_len = strlen(suffix);

    if (query_len > SIZE_MAX - suffix_len - 1) {
        free(quoted_query);
        return NULL;
    }

    char *full_query = malloc(query_len + suffix_len + 1);
    if (full_query == NULL) {
        free(quoted_query);
        return NULL;
    }
    memcpy(full_query, query, query_len);
    memcpy(full_query + query_len, suffix, suffix_len + 1);

    char *quoted_full_query = use_exa ? quoted_query : json_quote(full_query);
    if (!use_exa)
        free(quoted_query);
    free(full_query);

    if (quoted_full_query == NULL)
        return NULL;

    const char *format_exa =
        "{\"model\":\"%s\",\"messages\":[{\"role\":\"user\",\"content\":%s}],"
        "\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]}";
    const char *format_plain =
        "{\"model\":\"%s\",\"messages\":[{\"role\":\"user\",\"content\":%s}]}";

    int needed = snprintf(NULL, 0, use_exa ? format_exa : format_plain,
                          model, quoted_full_query);
    if (needed < 0) {
        free(quoted_full_query);
        return NULL;
    }

    char *body = malloc((size_t)needed + 1);
    if (body != NULL)
        snprintf(body, (size_t)needed + 1,
                 use_exa ? format_exa : format_plain, model,
                 quoted_full_query);

    free(quoted_full_query);
    return body;
}

static int run_request(FILE *output, const char *api_key, const char *body,
                       int use_content_type)
{
    int pipes[2];
    if (pipe(pipes) != 0)
        return -1;

    pid_t curl_pid = fork();
    if (curl_pid < 0) {
        close(pipes[0]);
        close(pipes[1]);
        return -1;
    }

    if (curl_pid == 0) {
        close(pipes[0]);
        if (dup2(pipes[1], STDOUT_FILENO) < 0)
            _exit(127);
        close(pipes[1]);

        int null_fd = open("/dev/null", O_WRONLY);
        if (null_fd >= 0) {
            dup2(null_fd, STDERR_FILENO);
            close(null_fd);
        }

        char *auth_header;
        if (asprintf(&auth_header, "Authorization: Bearer %s", api_key) < 0)
            _exit(127);

        if (use_content_type) {
            execlp("curl", "curl", "-s", "-X", "POST",
                   "https://openrouter.ai/api/v1/chat/completions",
                   "-H", auth_header,
                   "-H", "Content-Type: application/json",
                   "-d", body, (char *)NULL);
        } else {
            execlp("curl", "curl", "-s", "-X", "POST",
                   "https://openrouter.ai/api/v1/chat/completions",
                   "-H", auth_header, "-d", body, (char *)NULL);
        }
        _exit(127);
    }

    close(pipes[1]);
    pid_t jq_pid = fork();
    if (jq_pid < 0) {
        close(pipes[0]);
        waitpid(curl_pid, NULL, 0);
        return -1;
    }

    if (jq_pid == 0) {
        if (dup2(pipes[0], STDIN_FILENO) < 0 ||
            dup2(fileno(output), STDOUT_FILENO) < 0)
            _exit(127);
        close(pipes[0]);
        execlp("jq", "jq", "-r",
               ".choices[0].message.content // \"Keine Ergebnisse\"",
               (char *)NULL);
        _exit(127);
    }

    close(pipes[0]);

    int curl_status;
    int jq_status;
    while (waitpid(curl_pid, &curl_status, 0) < 0 && errno == EINTR)
        ;
    while (waitpid(jq_pid, &jq_status, 0) < 0 && errno == EINTR)
        ;

    return 0;
}

int main(int argc, char **argv)
{
    setlocale(LC_TIME, "");

    const char *query = argc > 1 ? argv[1] : "";
    const char *output_dir = argc > 2 ? argv[2] : "./research";

    if (query[0] == '\0') {
        printf("Verwendung: %s \"Problem Beschreibung\" [OUTPUT_DIR]\n",
               argv[0]);
        return 1;
    }

    if (make_directories(output_dir) != 0)
        return 1;

    time_t now = time(NULL);
    struct tm file_time;
    if (localtime_r(&now, &file_time) == NULL)
        return 1;

    char timestamp[32];
    if (strftime(timestamp, sizeof(timestamp), "%Y%m%d_%H%M%S",
                 &file_time) == 0)
        return 1;

    size_t path_len = strlen(output_dir) + strlen(timestamp) + 32;
    char *output_path = malloc(path_len);
    if (output_path == NULL)
        return 1;

    snprintf(output_path, path_len, "%s/incident_%s.md", output_dir,
             timestamp);

    FILE *output = fopen(output_path, "w");
    if (output == NULL) {
        free(output_path);
        return 1;
    }

    now = time(NULL);
    struct tm current_time;
    char date_text[128] = "";
    if (localtime_r(&now, &current_time) != NULL)
        strftime(date_text, sizeof(date_text), "%a %b %e %H:%M:%S %Z %Y",
                 &current_time);

    fprintf(output, "# Incident Research\n");
    fprintf(output, "Datum: %s\n", date_text);
    fprintf(output, "Query: %s\n\n", query);
    fprintf(output, "## 1. Schnelle Recherche (EXA)\n");

    const char *api_key = getenv("OPENROUTER_API_KEY");
    if (api_key == NULL)
        api_key = "";

    char *exa_body = make_request_body("openai/gpt-5.4-mini", query, 1);
    if (exa_body != NULL) {
        fflush(output);
        run_request(output, api_key, exa_body, 1);
        free(exa_body);
    }

    fprintf(output, "\n---\n");
    fprintf(output, "## 2. Verifizierte Fakten (Perplexity)\n");

    char *perplexity_body =
        make_request_body("perplexity/sonar:online", query, 0);
    if (perplexity_body != NULL) {
        fflush(output);
        run_request(output, api_key, perplexity_body, 0);
        free(perplexity_body);
    }

    fprintf(output, "\n");
    fclose(output);

    printf("Gespeichert in: %s\n", output_path);
    free(output_path);
    return 0;
}
