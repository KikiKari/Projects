// abstraction-provenance: {"artifact_sha256": "105b9d91fb4070e6392a533f253ea98e35bfe10c6067d7cec60698eb9a0b0966", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "c"}
// test-agent.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static const char *default_prompt =
    "Compare recent open-source LLMs in terms of performance, licensing, and practical use.";

static int append_bytes(char **buffer, size_t *length, size_t *capacity,
                        const char *data, size_t count)
{
    if (count > (size_t)-1 - *length - 1) {
        errno = ENOMEM;
        return -1;
    }

    size_t needed = *length + count + 1;
    if (needed > *capacity) {
        size_t new_capacity = *capacity ? *capacity : 128;
        while (new_capacity < needed) {
            if (new_capacity > (size_t)-1 / 2) {
                new_capacity = needed;
                break;
            }
            new_capacity *= 2;
        }
        char *new_buffer = realloc(*buffer, new_capacity);
        if (!new_buffer)
            return -1;
        *buffer = new_buffer;
        *capacity = new_capacity;
    }

    memcpy(*buffer + *length, data, count);
    *length += count;
    (*buffer)[*length] = '\0';
    return 0;
}

static char *make_request(const char *prompt)
{
    char *buffer = NULL;
    size_t length = 0, capacity = 0;

    if (append_bytes(&buffer, &length, &capacity,
                     "{\"preset\":\"fast-search\",\"input\":\"",
                     strlen("{\"preset\":\"fast-search\",\"input\":\"")) < 0)
        goto fail;

    for (const unsigned char *p = (const unsigned char *)prompt; *p; ++p) {
        char escaped[6];
        const char *text = (const char *)p;
        size_t count = 1;

        switch (*p) {
        case '"':  text = "\\\""; count = 2; break;
        case '\\': text = "\\\\"; count = 2; break;
        case '\b': text = "\\b"; count = 2; break;
        case '\f': text = "\\f"; count = 2; break;
        case '\n': text = "\\n"; count = 2; break;
        case '\r': text = "\\r"; count = 2; break;
        case '\t': text = "\\t"; count = 2; break;
        default:
            if (*p < 0x20) {
                static const char hex[] = "0123456789abcdef";
                escaped[0] = '\\';
                escaped[1] = 'u';
                escaped[2] = '0';
                escaped[3] = '0';
                escaped[4] = hex[*p >> 4];
                escaped[5] = hex[*p & 0x0f];
                text = escaped;
                count = 6;
            }
            break;
        }

        if (append_bytes(&buffer, &length, &capacity, text, count) < 0)
            goto fail;
    }

    if (append_bytes(&buffer, &length, &capacity, "\"}", 2) < 0)
        goto fail;

    return buffer;

fail:
    free(buffer);
    return NULL;
}

static int wait_for_child(pid_t pid, int *status)
{
    while (waitpid(pid, status, 0) < 0) {
        if (errno != EINTR)
            return -1;
    }
    return 0;
}

static int child_exit_code(int status)
{
    if (WIFEXITED(status))
        return WEXITSTATUS(status);
    if (WIFSIGNALED(status))
        return 128 + WTERMSIG(status);
    return 1;
}

int main(int argc, char **argv)
{
    const char *api_key = getenv("PERPLEXITY_API_KEY");
    if (!api_key || !*api_key) {
        fprintf(stderr, "PERPLEXITY_API_KEY is required\n");
        return 1;
    }

    const char *prompt = (argc > 1 && argv[1][0] != '\0')
                             ? argv[1]
                             : default_prompt;
    const char *tmpdir = getenv("TMPDIR");
    if (!tmpdir || !*tmpdir)
        tmpdir = "/tmp";

    size_t out_length = strlen(tmpdir) + strlen("/perplexity-agent-test.json") + 1;
    char *out_path = malloc(out_length);
    if (!out_path) {
        perror("malloc");
        return 1;
    }
    snprintf(out_path, out_length, "%s/perplexity-agent-test.json", tmpdir);

    char *request = make_request(prompt);
    if (!request) {
        perror("allocating request");
        free(out_path);
        return 1;
    }

    size_t auth_length = strlen("Authorization: Bearer ") + strlen(api_key) + 1;
    char *auth_header = malloc(auth_length);
    if (!auth_header) {
        perror("malloc");
        free(request);
        free(out_path);
        return 1;
    }
    snprintf(auth_header, auth_length, "Authorization: Bearer %s", api_key);

    int output_pipe[2];
    if (pipe(output_pipe) < 0) {
        perror("pipe");
        free(auth_header);
        free(request);
        free(out_path);
        return 1;
    }

    pid_t pid = fork();
    if (pid < 0) {
        perror("fork");
        close(output_pipe[0]);
        close(output_pipe[1]);
        free(auth_header);
        free(request);
        free(out_path);
        return 1;
    }

    if (pid == 0) {
        close(output_pipe[0]);
        if (dup2(output_pipe[1], STDOUT_FILENO) < 0) {
            perror("dup2");
            _exit(127);
        }
        close(output_pipe[1]);

        char *const curl_argv[] = {
            "curl", "-sS", "-o", out_path, "-w", "%{http_code}",
            "https://api.perplexity.ai/v1/agent",
            "-H", auth_header,
            "-H", "Content-Type: application/json",
            "-d", request,
            NULL
        };
        execvp(curl_argv[0], curl_argv);
        perror("curl");
        _exit(127);
    }

    close(output_pipe[1]);
    char *http_code = NULL;
    size_t code_length = 0, code_capacity = 0;
    char chunk[128];
    int read_failed = 0;

    for (;;) {
        ssize_t n = read(output_pipe[0], chunk, sizeof(chunk));
        if (n > 0) {
            if (append_bytes(&http_code, &code_length, &code_capacity,
                             chunk, (size_t)n) < 0) {
                perror("allocating HTTP status");
                read_failed = 1;
                break;
            }
        } else if (n == 0) {
            break;
        } else if (errno != EINTR) {
            perror("read");
            read_failed = 1;
            break;
        }
    }

    close(output_pipe[0]);

    int status;
    if (wait_for_child(pid, &status) < 0) {
        perror("waitpid");
        free(http_code);
        free(auth_header);
        free(request);
        free(out_path);
        return 1;
    }

    int curl_status = child_exit_code(status);
    if (read_failed || curl_status != 0) {
        free(http_code);
        free(auth_header);
        free(request);
        free(out_path);
        return read_failed ? 1 : curl_status;
    }

    if (!http_code)
        http_code = strdup("");
    if (!http_code) {
        perror("allocating HTTP status");
        free(auth_header);
        free(request);
        free(out_path);
        return 1;
    }

    if (printf("agent_http=%s\n", http_code) < 0 || fflush(stdout) == EOF) {
        perror("stdout");
        free(http_code);
        free(auth_header);
        free(request);
        free(out_path);
        return 1;
    }

    free(http_code);
    free(auth_header);
    free(request);

    execlp("jq", "jq",
           "{keys: keys, id:(.id // null), status:(.status // null), output_count:((.output // []) | length), error:(.error // null)}",
           out_path, (char *)NULL);
    perror("jq");
    free(out_path);
    return 127;
}
