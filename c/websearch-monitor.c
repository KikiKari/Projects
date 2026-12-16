// abstraction-provenance: {"artifact_sha256": "00e049f69bab7a20271f1c4b9060c370776c400bf8fc73aead78576b2f66b8f2", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "c"}
// websearch-monitor.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>

static int command_exists(const char *cmd) {
    if (strchr(cmd, '/')) {
        return access(cmd, X_OK) == 0;
    }
    const char *path = getenv("PATH");
    if (!path) return 0;
    char *path_copy = strdup(path);
    if (!path_copy) return 0;
    char *dir = strtok(path_copy, ":");
    int found = 0;
    while (dir) {
        char full[4096];
        snprintf(full, sizeof(full), "%s/%s", dir, cmd);
        if (access(full, X_OK) == 0) {
            struct stat st;
            if (stat(full, &st) == 0 && S_ISREG(st.st_mode)) {
                found = 1;
                break;
            }
        }
        dir = strtok(NULL, ":");
    }
    free(path_copy);
    return found;
}

static char *shell_quote(const char *s) {
    size_t len = strlen(s);
    size_t alloc = len * 4 + 3;
    char *out = malloc(alloc);
    if (!out) return NULL;
    char *p = out;
    *p++ = '\'';
    for (size_t i = 0; i < len; i++) {
        if (s[i] == '\'') {
            *p++ = '\'';
            *p++ = '\\';
            *p++ = '\'';
            *p++ = '\'';
        } else {
            *p++ = s[i];
        }
    }
    *p++ = '\'';
    *p = '\0';
    return out;
}

static int run_command(const char *cmd) {
    FILE *fp = popen(cmd, "r");
    if (!fp) return -1;
    char buf[4096];
    while (fgets(buf, sizeof(buf), fp)) {
        fputs(buf, stdout);
    }
    int status = pclose(fp);
    if (status == -1) return -1;
    if (WIFEXITED(status)) return WEXITSTATUS(status);
    return -1;
}

int main(int argc, char *argv[]) {
    const char *topic = (argc > 1) ? argv[1] : "Linux kernel security updates";
    printf("Prüfe: %s\n", topic);

    if (command_exists("tvly")) {
        char *quoted = shell_quote(topic);
        if (!quoted) {
            perror("malloc");
            return 1;
        }
        size_t cmd_len = strlen(quoted) + 256;
        char *cmd = malloc(cmd_len);
        if (!cmd) {
            free(quoted);
            perror("malloc");
            return 1;
        }
        snprintf(cmd, cmd_len,
                 "tvly search %s --topic news --time-range week --max-results 5 --include-answer advanced 2>/dev/null | jq -r '.answer // \"Keine Zusammenfassung verfügbar\"'",
                 quoted);
        run_command(cmd);
        free(cmd);
        free(quoted);
    } else {
        char *encoded = strdup(topic);
        if (!encoded) {
            perror("malloc");
            return 1;
        }
        for (char *p = encoded; *p; p++) {
            if (*p == ' ') *p = '+';
        }
        char url[8192];
        snprintf(url, sizeof(url), "http://localhost:8888/search?q=%s&format=json", encoded);
        char *quoted_url = shell_quote(url);
        if (!quoted_url) {
            free(encoded);
            perror("malloc");
            return 1;
        }
        size_t cmd_len = strlen(quoted_url) + 256;
        char *cmd = malloc(cmd_len);
        if (!cmd) {
            free(quoted_url);
            free(encoded);
            perror("malloc");
            return 1;
        }
        snprintf(cmd, cmd_len,
                 "curl -s %s 2>/dev/null | jq -r '.results[:3] | .[] | \"\\(.title)\\n\\(.url)\"'",
                 quoted_url);
        int status = run_command(cmd);
        if (status != 0) {
            printf("SearXNG nicht verfügbar\n");
        }
        free(cmd);
        free(quoted_url);
        free(encoded);
    }
    return 0;
}
