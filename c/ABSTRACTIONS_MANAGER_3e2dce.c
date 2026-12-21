// abstraction-provenance: {"artifact_sha256": "078a5e14ebc664e660492afba323a493de5d4bf9b1eeb49d1ed0c42e002c17e9", "source_sha256": "3e2dced1583229aab95dc56f3e3cfe0c2b6d405bdfb1ee630f0bd593ab520aa9", "target_language": "c"}
// ABSTRACTIONS_MANAGER.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int is_file(const char *path)
{
    return access(path, R_OK) == 0;
}

static int join_path(char *dest, size_t size, const char *dir, const char *name)
{
    int n = snprintf(dest, size, "%s/%s", dir, name);
    return n >= 0 && (size_t)n < size;
}

static int find_script(char *path, size_t size, const char *argv0)
{
    const char *override = getenv("ABSTRACTIONS_MANAGER_PY");
    if (override && *override && is_file(override)) {
        if (snprintf(path, size, "%s", override) < (int)size)
            return 1;
    }

    if (is_file("ABSTRACTIONS_MANAGER.py")) {
        if (snprintf(path, size, "%s", "ABSTRACTIONS_MANAGER.py") < (int)size)
            return 1;
    }

    char executable[PATH_MAX];
    ssize_t len = readlink("/proc/self/exe", executable, sizeof(executable) - 1);
    if (len >= 0) {
        executable[len] = '\0';
        char *slash = strrchr(executable, '/');
        if (slash) {
            *slash = '\0';
            if (join_path(path, size, executable, "ABSTRACTIONS_MANAGER.py") &&
                is_file(path))
                return 1;
        }
    }

    if (argv0 && strchr(argv0, '/')) {
        char copy[PATH_MAX];
        if (snprintf(copy, sizeof(copy), "%s", argv0) < (int)sizeof(copy)) {
            char *slash = strrchr(copy, '/');
            if (slash) {
                *slash = '\0';
                if (join_path(path, size, copy, "ABSTRACTIONS_MANAGER.py") &&
                    is_file(path))
                    return 1;
            }
        }
    }

    return 0;
}

int main(int argc, char **argv)
{
    char script[PATH_MAX];
    if (!find_script(script, sizeof(script), argv[0])) {
        fprintf(stderr,
                "ABSTRACTIONS_MANAGER.py nicht gefunden. "
                "Legen Sie die Datei neben das Programm oder setzen Sie "
                "ABSTRACTIONS_MANAGER_PY.\n");
        return 2;
    }

    const char *python = getenv("PYTHON");
    if (!python || !*python)
        python = "python3";

    char **args = calloc((size_t)argc + 2, sizeof(*args));
    if (!args) {
        perror("calloc");
        return 2;
    }

    args[0] = (char *)python;
    args[1] = script;
    for (int i = 1; i < argc; ++i)
        args[i + 1] = argv[i];
    args[argc + 1] = NULL;

    execvp(python, args);
    int saved_errno = errno;
    fprintf(stderr, "Python-Interpreter '%s' konnte nicht gestartet werden: %s\n",
            python, strerror(saved_errno));
    free(args);
    return 127;
}
