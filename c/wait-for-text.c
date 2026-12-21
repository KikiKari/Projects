// abstraction-provenance: {"artifact_sha256": "3bc1cbf519cf99220862095d3ce34abff805c34ba74a591572bd359d7f1ce4e7", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "c"}
// wait-for-text.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <ctype.h>
#include <errno.h>
#include <getopt.h>
#include <limits.h>
#include <math.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static void usage(void)
{
    puts("Usage: wait-for-text.sh -t target -p pattern [options]");
    puts("");
    puts("Poll a tmux pane for text and exit when found.");
    puts("");
    puts("Options:");
    puts("  -t, --target    tmux target (session:window.pane), required");
    puts("  -p, --pattern   regex pattern to look for, required");
    puts("  -F, --fixed     treat pattern as a fixed string (grep -F)");
    puts("  -T, --timeout   seconds to wait (integer, default: 15)");
    puts("  -i, --interval  poll interval in seconds (default: 0.5)");
    puts("  -l, --lines     number of history lines to inspect (integer, default: 1000)");
    puts("  -h, --help      show this help");
}

static int is_unsigned_integer(const char *s)
{
    if (*s == '\0')
        return 0;
    for (; *s != '\0'; ++s) {
        if (!isdigit((unsigned char)*s))
            return 0;
    }
    return 1;
}

static int command_in_path(const char *name)
{
    const char *path = getenv("PATH");
    if (path == NULL)
        path = "/bin:/usr/bin";

    size_t name_len = strlen(name);
    const char *p = path;

    for (;;) {
        const char *end = strchr(p, ':');
        size_t dir_len = end ? (size_t)(end - p) : strlen(p);
        size_t needed = (dir_len ? dir_len : 1) + 1 + name_len + 1;
        char *candidate = malloc(needed);
        if (candidate == NULL)
            return 0;

        if (dir_len == 0) {
            snprintf(candidate, needed, "./%s", name);
        } else {
            snprintf(candidate, needed, "%.*s/%s", (int)dir_len, p, name);
        }

        int found = access(candidate, X_OK) == 0;
        free(candidate);
        if (found)
            return 1;

        if (end == NULL)
            break;
        p = end + 1;
    }
    return 0;
}

static char *capture_pane(const char *target, const char *lines)
{
    int fds[2];
    if (pipe(fds) != 0)
        return strdup("");

    pid_t pid = fork();
    if (pid < 0) {
        close(fds[0]);
        close(fds[1]);
        return strdup("");
    }

    if (pid == 0) {
        close(fds[0]);
        if (dup2(fds[1], STDOUT_FILENO) < 0)
            _exit(127);
        close(fds[1]);

        int devnull = open("/dev/null", O_WRONLY);
        if (devnull >= 0) {
            dup2(devnull, STDERR_FILENO);
            close(devnull);
        }

        char start_arg[sizeof("-") + strlen(lines) + 1];
        snprintf(start_arg, sizeof(start_arg), "-%s", lines);
        execlp("tmux", "tmux", "capture-pane", "-p", "-J", "-t",
               target, "-S", start_arg, (char *)NULL);
        _exit(127);
    }

    close(fds[1]);
    size_t capacity = 4096;
    size_t length = 0;
    char *buffer = malloc(capacity);
    if (buffer == NULL) {
        close(fds[0]);
        while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}
        return strdup("");
    }

    for (;;) {
        if (length + 2048 + 1 > capacity) {
            size_t new_capacity = capacity * 2;
            char *grown = realloc(buffer, new_capacity);
            if (grown == NULL)
                break;
            buffer = grown;
            capacity = new_capacity;
        }

        ssize_t n = read(fds[0], buffer + length, capacity - length - 1);
        if (n > 0) {
            length += (size_t)n;
        } else if (n == 0) {
            break;
        } else if (errno != EINTR) {
            break;
        }
    }

    close(fds[0]);
    while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}

    while (length > 0 && buffer[length - 1] == '\n')
        --length;
    buffer[length] = '\0';
    return buffer;
}

static int fixed_match(const char *text, const char *pattern)
{
    return strstr(text, pattern) != NULL;
}

static int regex_match(const char *text, const char *pattern)
{
    const char *part = pattern;

    for (;;) {
        const char *end = strchr(part, '\n');
        size_t part_len = end ? (size_t)(end - part) : strlen(part);
        char *expression = malloc(part_len + 1);
        if (expression == NULL)
            return 0;
        memcpy(expression, part, part_len);
        expression[part_len] = '\0';

        regex_t regex;
        int compiled = regcomp(&regex, expression, REG_EXTENDED | REG_NOSUB);
        free(expression);

        if (compiled == 0) {
            const char *line = text;
            for (;;) {
                const char *line_end = strchr(line, '\n');
                size_t line_len = line_end ? (size_t)(line_end - line) : strlen(line);
                char *line_copy = malloc(line_len + 1);
                if (line_copy == NULL) {
                    regfree(&regex);
                    return 0;
                }
                memcpy(line_copy, line, line_len);
                line_copy[line_len] = '\0';

                int matched = regexec(&regex, line_copy, 0, NULL, 0) == 0;
                free(line_copy);

                if (matched) {
                    regfree(&regex);
                    return 1;
                }
                if (line_end == NULL)
                    break;
                line = line_end + 1;
            }
            regfree(&regex);
        }

        if (end == NULL)
            break;
        part = end + 1;
    }
    return 0;
}

static void wait_interval(double seconds)
{
    if (seconds <= 0.0)
        return;

    double whole;
    double fraction = modf(seconds, &whole);
    if (whole > (double)LLONG_MAX)
        return;

    struct timespec remaining;
    remaining.tv_sec = (time_t)whole;
    remaining.tv_nsec = (long)(fraction * 1000000000.0);
    while (nanosleep(&remaining, &remaining) != 0 && errno == EINTR) {}
}

int main(int argc, char **argv)
{
    const char *target = "";
    const char *pattern = "";
    const char *timeout_text = "15";
    const char *interval_text = "0.5";
    const char *lines = "1000";
    int fixed = 0;

    static const struct option long_options[] = {
        {"target", required_argument, NULL, 't'},
        {"pattern", required_argument, NULL, 'p'},
        {"fixed", no_argument, NULL, 'F'},
        {"timeout", required_argument, NULL, 'T'},
        {"interval", required_argument, NULL, 'i'},
        {"lines", required_argument, NULL, 'l'},
        {"help", no_argument, NULL, 'h'},
        {NULL, 0, NULL, 0}
    };

    opterr = 0;
    int option;
    while ((option = getopt_long(argc, argv, "t:p:FT:i:l:h", long_options, NULL)) != -1) {
        switch (option) {
        case 't':
            target = optarg;
            break;
        case 'p':
            pattern = optarg;
            break;
        case 'F':
            fixed = 1;
            break;
        case 'T':
            timeout_text = optarg;
            break;
        case 'i':
            interval_text = optarg;
            break;
        case 'l':
            lines = optarg;
            break;
        case 'h':
            usage();
            return 0;
        default:
            fprintf(stderr, "Unknown option: %s\n",
                    optind > 0 && optind <= argc ? argv[optind - 1] : "");
            usage();
            return 1;
        }
    }

    if (*target == '\0' || *pattern == '\0') {
        fprintf(stderr, "target and pattern are required\n");
        usage();
        return 1;
    }

    if (!is_unsigned_integer(timeout_text)) {
        fprintf(stderr, "timeout must be an integer number of seconds\n");
        return 1;
    }

    if (!is_unsigned_integer(lines)) {
        fprintf(stderr, "lines must be an integer\n");
        return 1;
    }

    if (!command_in_path("tmux")) {
        fprintf(stderr, "tmux not found in PATH\n");
        return 1;
    }

    char *endptr;
    errno = 0;
    double interval = strtod(interval_text, &endptr);
    if (endptr == interval_text || *endptr != '\0' || errno == ERANGE || !isfinite(interval)) {
        fprintf(stderr, "sleep: invalid time interval '%s'\n", interval_text);
        return 1;
    }

    errno = 0;
    unsigned long long timeout_value = strtoull(timeout_text, &endptr, 10);
    if (errno == ERANGE || *endptr != '\0')
        timeout_value = ULLONG_MAX;

    time_t start = time(NULL);
    time_t deadline;
    if (timeout_value > (unsigned long long)(LLONG_MAX - (long long)start))
        deadline = (time_t)LLONG_MAX;
    else
        deadline = start + (time_t)timeout_value;

    for (;;) {
        char *pane_text = capture_pane(target, lines);
        if (pane_text == NULL)
            pane_text = strdup("");

        int matched = fixed ? fixed_match(pane_text, pattern)
                            : regex_match(pane_text, pattern);
        if (matched) {
            free(pane_text);
            return 0;
        }

        time_t now = time(NULL);
        if (now >= deadline) {
            fprintf(stderr, "Timed out after %s%s waiting for pattern: %s\n",
                    timeout_text, "s", pattern);
            fprintf(stderr, "Last %s lines from %s:\n", lines, target);
            fputs(pane_text, stderr);
            fputc('\n', stderr);
            free(pane_text);
            return 1;
        }

        free(pane_text);
        wait_interval(interval);
    }
}
