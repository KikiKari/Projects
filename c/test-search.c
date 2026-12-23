// abstraction-provenance: {"artifact_sha256": "6b0461720ee3bb94c505d26e8a98215b04df2c528508107be60e675c24290c71", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "c"}
// test-search.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static int run_capture(char *const argv[], char **output)
{
    int pipefd[2];
    pid_t pid;
    char *buffer = NULL;
    size_t length = 0;
    size_t capacity = 0;
    int status;

    if (pipe(pipefd) == -1) {
        perror("pipe");
        return -1;
    }

    pid = fork();
    if (pid == -1) {
        perror("fork");
        close(pipefd[0]);
        close(pipefd[1]);
        return -1;
    }

    if (pid == 0) {
        close(pipefd[0]);
        if (dup2(pipefd[1], STDOUT_FILENO) == -1) {
            perror("dup2");
            _exit(127);
        }
        close(pipefd[1]);
        execvp(argv[0], argv);
        perror(argv[0]);
        _exit(127);
    }

    close(pipefd[1]);

    for (;;) {
        char chunk[4096];
        ssize_t n = read(pipefd[0], chunk, sizeof(chunk));

        if (n == 0)
            break;
        if (n == -1) {
            if (errno == EINTR)
                continue;
            perror("read");
            free(buffer);
            close(pipefd[0]);
            while (waitpid(pid, &status, 0) == -1 && errno == EINTR) {
            }
            return -1;
        }

        if (length + (size_t)n + 1 > capacity) {
            size_t new_capacity = capacity ? capacity : 4096;
            while (new_capacity < length + (size_t)n + 1)
                new_capacity *= 2;
            char *new_buffer = realloc(buffer, new_capacity);
            if (new_buffer == NULL) {
                perror("realloc");
                free(buffer);
                close(pipefd[0]);
                while (waitpid(pid, &status, 0) == -1 && errno == EINTR) {
                }
                return -1;
            }
            buffer = new_buffer;
            capacity = new_capacity;
        }

        memcpy(buffer + length, chunk, (size_t)n);
        length += (size_t)n;
    }

    close(pipefd[0]);

    while (waitpid(pid, &status, 0) == -1) {
        if (errno != EINTR) {
            perror("waitpid");
            free(buffer);
            return -1;
        }
    }

    if (buffer == NULL) {
        buffer = malloc(1);
        if (buffer == NULL) {
            perror("malloc");
            return -1;
        }
    }
    buffer[length] = '\0';
    *output = buffer;

    if (WIFEXITED(status))
        return WEXITSTATUS(status);
    return 128;
}

static int run(char *const argv[])
{
    pid_t pid = fork();
    int status;

    if (pid == -1) {
        perror("fork");
        return -1;
    }

    if (pid == 0) {
        execvp(argv[0], argv);
        perror(argv[0]);
        _exit(127);
    }

    while (waitpid(pid, &status, 0) == -1) {
        if (errno != EINTR) {
            perror("waitpid");
            return -1;
        }
    }

    if (WIFEXITED(status))
        return WEXITSTATUS(status);
    return 128;
}

static const char *env_or_default(const char *name, const char *fallback)
{
    const char *value = getenv(name);
    return value != NULL && value[0] != '\0' ? value : fallback;
}

int main(int argc, char **argv)
{
    const char *api_key = getenv("PERPLEXITY_API_KEY");
    const char *query = argc > 1 ? argv[1] : "Perplexity API Platform";
    const char *max_results = env_or_default("PERPLEXITY_MAX_RESULTS", "3");
    const char *max_tokens = env_or_default("PERPLEXITY_MAX_TOKENS_PER_PAGE", "256");
    const char *tmpdir = env_or_default("TMPDIR", "/tmp");
    const char *request_expression =
        "{query:$query,max_results:$max_results,max_tokens_per_page:$max_tokens_per_page}";
    const char *result_expression =
        "{keys: keys, result_count: ((.results // .data // []) | length), first: ((.results // .data // [])[0] // null)}";
    char *out;
    char *request_body = NULL;
    char *http_code = NULL;
    char *authorization;
    char *request_argv[13];
    char *curl_argv[14];
    char *result_argv[3];
    int n;
    int rc;

    if (api_key == NULL || api_key[0] == '\0') {
        fprintf(stderr, "PERPLEXITY_API_KEY is required\n");
        return 1;
    }

    n = snprintf(NULL, 0, "%s/perplexity-search-test.json", tmpdir);
    if (n < 0) {
        fprintf(stderr, "failed to format output path\n");
        return 1;
    }
    out = malloc((size_t)n + 1);
    if (out == NULL) {
        perror("malloc");
        return 1;
    }
    snprintf(out, (size_t)n + 1, "%s/perplexity-search-test.json", tmpdir);

    request_argv[0] = "jq";
    request_argv[1] = "-nc";
    request_argv[2] = "--arg";
    request_argv[3] = "query";
    request_argv[4] = (char *)query;
    request_argv[5] = "--argjson";
    request_argv[6] = "max_results";
    request_argv[7] = (char *)max_results;
    request_argv[8] = "--argjson";
    request_argv[9] = "max_tokens_per_page";
    request_argv[10] = (char *)max_tokens;
    request_argv[11] = (char *)request_expression;
    request_argv[12] = NULL;

    rc = run_capture(request_argv, &request_body);
    if (rc != 0) {
        free(out);
        free(request_body);
        return rc;
    }

    n = snprintf(NULL, 0, "Authorization: Bearer %s", api_key);
    if (n < 0) {
        fprintf(stderr, "failed to format authorization header\n");
        free(out);
        free(request_body);
        return 1;
    }
    authorization = malloc((size_t)n + 1);
    if (authorization == NULL) {
        perror("malloc");
        free(out);
        free(request_body);
        return 1;
    }
    snprintf(authorization, (size_t)n + 1, "Authorization: Bearer %s", api_key);

    curl_argv[0] = "curl";
    curl_argv[1] = "-sS";
    curl_argv[2] = "-o";
    curl_argv[3] = out;
    curl_argv[4] = "-w";
    curl_argv[5] = "%{http_code}";
    curl_argv[6] = "-X";
    curl_argv[7] = "POST";
    curl_argv[8] = "https://api.perplexity.ai/search";
    curl_argv[9] = "-H";
    curl_argv[10] = authorization;
    curl_argv[11] = "-H";
    curl_argv[12] = "Content-Type: application/json";
    curl_argv[13] = NULL;

    {
        char *curl_full_argv[16];
        memcpy(curl_full_argv, curl_argv, 13 * sizeof(char *));
        curl_full_argv[13] = "-d";
        curl_full_argv[14] = request_body;
        curl_full_argv[15] = NULL;

        rc = run_capture(curl_full_argv, &http_code);
    }

    free(authorization);
    free(request_body);

    if (rc != 0) {
        free(out);
        free(http_code);
        return rc;
    }

    if (http_code == NULL)
        http_code = strdup("");

    while (strlen(http_code) > 0 &&
           (http_code[strlen(http_code) - 1] == '\n' ||
            http_code[strlen(http_code) - 1] == '\r')) {
        http_code[strlen(http_code) - 1] = '\0';
    }

    printf("search_http=%s\n", http_code);

    result_argv[0] = "jq";
    result_argv[1] = (char *)result_expression;
    result_argv[2] = out;
    result_argv[3] = NULL;

    rc = run(result_argv);

    free(http_code);
    free(out);
    return rc == 0 ? 0 : rc;
}
