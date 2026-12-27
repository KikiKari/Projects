// abstraction-provenance: {"artifact_sha256": "894e418ed652f549052ec70575df858e29e1867721a625e203737893a70c7155", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "c"}
// test-embeddings.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static int wait_for_child(pid_t pid, int *status)
{
    while (waitpid(pid, status, 0) == -1) {
        if (errno != EINTR) {
            perror("waitpid");
            return -1;
        }
    }

    if (WIFEXITED(*status)) {
        return WEXITSTATUS(*status);
    }
    if (WIFSIGNALED(*status)) {
        return 128 + WTERMSIG(*status);
    }
    return 1;
}

static int run_curl(char *const argv[], char **output)
{
    int pipefd[2];
    if (pipe(pipefd) == -1) {
        perror("pipe");
        return -1;
    }

    pid_t pid = fork();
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

    size_t length = 0;
    size_t capacity = 64;
    char *buffer = malloc(capacity);
    if (buffer == NULL) {
        perror("malloc");
        close(pipefd[0]);
        int status;
        wait_for_child(pid, &status);
        return -1;
    }

    for (;;) {
        if (length + 32 >= capacity) {
            size_t new_capacity = capacity * 2;
            char *resized = realloc(buffer, new_capacity);
            if (resized == NULL) {
                perror("realloc");
                free(buffer);
                close(pipefd[0]);
                int status;
                wait_for_child(pid, &status);
                return -1;
            }
            buffer = resized;
            capacity = new_capacity;
        }

        ssize_t count = read(pipefd[0], buffer + length, capacity - length - 1);
        if (count == 0) {
            break;
        }
        if (count == -1) {
            if (errno == EINTR) {
                continue;
            }
            perror("read");
            free(buffer);
            close(pipefd[0]);
            int status;
            wait_for_child(pid, &status);
            return -1;
        }
        length += (size_t)count;
    }

    close(pipefd[0]);
    buffer[length] = '\0';

    int status;
    int result = wait_for_child(pid, &status);
    if (result == -1) {
        free(buffer);
        return -1;
    }
    if (result != 0) {
        free(buffer);
        return result;
    }

    *output = buffer;
    return 0;
}

static int run_jq(const char *path)
{
    static const char *expression =
        "{keys: keys, model:(.model // null), "
        "item_count:((.data // []) | length), "
        "first_dim:(((.data // [])[0].embedding // []) | length), "
        "error:(.error // null)}";

    pid_t pid = fork();
    if (pid == -1) {
        perror("fork");
        return -1;
    }

    if (pid == 0) {
        execlp("jq", "jq", expression, path, (char *)NULL);
        perror("jq");
        _exit(127);
    }

    int status;
    return wait_for_child(pid, &status);
}

int main(void)
{
    const char *api_key = getenv("PERPLEXITY_API_KEY");
    if (api_key == NULL || *api_key == '\0') {
        fprintf(stderr, "PERPLEXITY_API_KEY is required\n");
        return 1;
    }

    const char *tmpdir = getenv("TMPDIR");
    if (tmpdir == NULL || *tmpdir == '\0') {
        tmpdir = "/tmp";
    }

    size_t path_length = strlen(tmpdir) + sizeof("/perplexity-embeddings-test.json");
    char *output_path = malloc(path_length);
    if (output_path == NULL) {
        perror("malloc");
        return 1;
    }
    snprintf(output_path, path_length, "%s/perplexity-embeddings-test.json", tmpdir);

    size_t header_length = strlen("Authorization: Bearer ") + strlen(api_key) + 1;
    char *authorization = malloc(header_length);
    if (authorization == NULL) {
        perror("malloc");
        free(output_path);
        return 1;
    }
    snprintf(authorization, header_length, "Authorization: Bearer %s", api_key);

    static char payload[] =
        "{\"input\":["
        "\"Scientists explore the universe driven by curiosity.\","
        "\"Curiosity compels us to seek explanations, not just observations.\","
        "\"Historical discoveries began with curious questions.\","
        "\"The pursuit of knowledge distinguishes human curiosity from mere stimulus response.\","
        "\"Philosophy examines the nature of curiosity.\""
        "],\"model\":\"pplx-embed-v1-4b\"}";

    char *curl_argv[] = {
        "curl",
        "-sS",
        "-o",
        output_path,
        "-w",
        "%{http_code}",
        "-X",
        "POST",
        "https://api.perplexity.ai/v1/embeddings",
        "-H",
        authorization,
        "-H",
        "Content-Type: application/json",
        "-d",
        payload,
        NULL
    };

    char *http_code = NULL;
    int curl_result = run_curl(curl_argv, &http_code);
    free(authorization);

    if (curl_result != 0) {
        free(output_path);
        return curl_result < 0 ? 1 : curl_result;
    }

    printf("embeddings_http=%s\n", http_code);
    free(http_code);

    int jq_result = run_jq(output_path);
    free(output_path);
    return jq_result < 0 ? 1 : jq_result;
}
