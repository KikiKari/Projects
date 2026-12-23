// abstraction-provenance: {"artifact_sha256": "b39ee9f2497276512b2a68648ebf66603a0f4ac2c6190556d8f1ef6f273799e7", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "c"}
// sync_agent_cron.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
#define GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
#define LOG_FILE "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
#define STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"
#define MODULE_DIR "/home/openclaw/.openclaw/workspace/scripts"

typedef struct {
    char **items;
    size_t count;
    size_t capacity;
} StringList;

typedef struct {
    char *name;
    double diff;
} Change;

typedef struct {
    Change *items;
    size_t count;
    size_t capacity;
} ChangeList;

static StringList new_in_clawhub = {0};
static StringList new_in_git = {0};
static StringList synced = {0};
static ChangeList clawhub_newer = {0};
static ChangeList git_newer = {0};

static StringList synced_to_git = {0};
static StringList synced_to_clawhub = {0};
static StringList errors = {0};

static void list_append(StringList *list, const char *value)
{
    if (list->count == list->capacity) {
        size_t capacity = list->capacity ? list->capacity * 2 : 8;
        char **items = realloc(list->items, capacity * sizeof(*items));
        if (!items) {
            perror("realloc");
            exit(1);
        }
        list->items = items;
        list->capacity = capacity;
    }
    list->items[list->count] = strdup(value);
    if (!list->items[list->count]) {
        perror("strdup");
        exit(1);
    }
    list->count++;
}

static void change_append(ChangeList *list, const char *name, double diff)
{
    if (list->count == list->capacity) {
        size_t capacity = list->capacity ? list->capacity * 2 : 8;
        Change *items = realloc(list->items, capacity * sizeof(*items));
        if (!items) {
            perror("realloc");
            exit(1);
        }
        list->items = items;
        list->capacity = capacity;
    }
    list->items[list->count].name = strdup(name);
    if (!list->items[list->count].name) {
        perror("strdup");
        exit(1);
    }
    list->items[list->count].diff = diff;
    list->count++;
}

static int compare_strings(const void *a, const void *b)
{
    const char *const *sa = a;
    const char *const *sb = b;
    return strcmp(*sa, *sb);
}

static void sort_list(StringList *list)
{
    qsort(list->items, list->count, sizeof(*list->items), compare_strings);
}

static bool list_contains(const StringList *list, const char *value)
{
    for (size_t i = 0; i < list->count; i++) {
        if (strcmp(list->items[i], value) == 0)
            return true;
    }
    return false;
}

static char *join_path(const char *left, const char *right)
{
    size_t length = strlen(left) + strlen(right) + 2;
    char *result = malloc(length);
    if (!result) {
        perror("malloc");
        exit(1);
    }
    snprintf(result, length, "%s/%s", left, right);
    return result;
}

static void format_timestamp(char *buffer, size_t size)
{
    time_t now = time(NULL);
    struct tm local;
    localtime_r(&now, &local);
    strftime(buffer, size, "%Y-%m-%d %H:%M:%S", &local);
}

static void format_iso_timestamp(char *buffer, size_t size)
{
    struct timeval tv;
    gettimeofday(&tv, NULL);
    struct tm local;
    localtime_r(&tv.tv_sec, &local);
    char base[32];
    strftime(base, sizeof(base), "%Y-%m-%dT%H:%M:%S", &local);
    snprintf(buffer, size, "%s.%06ld", base, (long)tv.tv_usec);
}

static void write_to_log(const char *level, const char *format, ...)
{
    char message[8192];
    va_list args;
    va_start(args, format);
    vsnprintf(message, sizeof(message), format, args);
    va_end(args);

    char timestamp[32];
    format_timestamp(timestamp, sizeof(timestamp));

    char entry[9000];
    snprintf(entry, sizeof(entry), "[%s] [%s] %s", timestamp, level, message);
    puts(entry);

    FILE *file = fopen(LOG_FILE, "a");
    if (file) {
        fprintf(file, "%s\n", entry);
        fclose(file);
    }
}

static double file_mtime_recursive(const char *path)
{
    DIR *directory = opendir(path);
    if (!directory)
        return 0;

    double maximum = 0;
    struct dirent *entry;
    while ((entry = readdir(directory)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
            continue;

        char *child = join_path(path, entry->d_name);
        if (strstr(child, ".git") != NULL) {
            free(child);
            continue;
        }

        struct stat st;
        if (stat(child, &st) == 0) {
            if (S_ISDIR(st.st_mode)) {
                double nested = file_mtime_recursive(child);
                if (nested > maximum)
                    maximum = nested;
            } else if (S_ISREG(st.st_mode)) {
                double value = (double)st.st_mtime;
#if defined(__linux__)
                value += (double)st.st_mtim.tv_nsec / 1000000000.0;
#endif
                if (value > maximum)
                    maximum = value;
            }
        }
        free(child);
    }

    closedir(directory);
    return maximum;
}

static double file_mtime(const char *path)
{
    return file_mtime_recursive(path);
}

static StringList get_skill_directories(const char *path)
{
    StringList result = {0};
    DIR *directory = opendir(path);
    if (!directory)
        return result;

    struct dirent *entry;
    while ((entry = readdir(directory)) != NULL) {
        if (entry->d_name[0] == '.')
            continue;

        char *child = join_path(path, entry->d_name);
        struct stat st;
        if (stat(child, &st) == 0 && S_ISDIR(st.st_mode))
            list_append(&result, entry->d_name);
        free(child);
    }

    closedir(directory);
    sort_list(&result);
    return result;
}

static void ensure_parent_directory(const char *path)
{
    char *copy = strdup(path);
    if (!copy) {
        perror("strdup");
        exit(1);
    }

    char *slash = strrchr(copy, '/');
    if (slash) {
        *slash = '\0';
        for (char *p = copy + 1; *p; p++) {
            if (*p == '/') {
                *p = '\0';
                mkdir(copy, 0755);
                *p = '/';
            }
        }
        mkdir(copy, 0755);
    }
    free(copy);
}

static bool run_python_call(const char *function, const char *skill, char **captured)
{
    int pipefd[2];
    if (pipe(pipefd) != 0) {
        *captured = strdup("");
        return false;
    }

    pid_t pid = fork();
    if (pid < 0) {
        close(pipefd[0]);
        close(pipefd[1]);
        *captured = strdup("");
        return false;
    }

    if (pid == 0) {
        close(pipefd[0]);
        dup2(pipefd[1], STDOUT_FILENO);
        dup2(pipefd[1], STDERR_FILENO);
        close(pipefd[1]);

        char code[1024];
        if (strcmp(function, "validate_skill") == 0) {
            snprintf(code, sizeof(code),
                     "import sys;sys.path.append('%s');import sync_clawhub_git as m;"
                     "print('__RESULT__'+str(bool(m.validate_skill(sys.argv[1]))))",
                     MODULE_DIR);
        } else {
            snprintf(code, sizeof(code),
                     "import sys;sys.path.append('%s');import sync_clawhub_git as m;"
                     "print('__RESULT__'+str(bool(m.%s(sys.argv[1],dry_run=False))))",
                     MODULE_DIR, function);
        }

        execlp("python3", "python3", "-c", code, skill, (char *)NULL);
        _exit(127);
    }

    close(pipefd[1]);
    size_t capacity = 4096;
    size_t length = 0;
    char *output = malloc(capacity);
    if (!output) {
        perror("malloc");
        exit(1);
    }

    for (;;) {
        if (length + 2048 + 1 > capacity) {
            capacity *= 2;
            char *grown = realloc(output, capacity);
            if (!grown) {
                perror("realloc");
                exit(1);
            }
            output = grown;
        }
        ssize_t count = read(pipefd[0], output + length, capacity - length - 1);
        if (count <= 0)
            break;
        length += (size_t)count;
    }
    close(pipefd[0]);
    output[length] = '\0';

    int status = 0;
    waitpid(pid, &status, 0);

    bool result = false;
    const char *marker = "__RESULT__";
    char *position = strstr(output, marker);
    if (position) {
        char *value = position + strlen(marker);
        result = strncmp(value, "True", 4) == 0;
        char *line_start = position;
        while (line_start > output && line_start[-1] != '\n')
            line_start--;
        char *line_end = strchr(position, '\n');
        if (!line_end)
            line_end = output + strlen(output);
        memmove(line_start, line_end, strlen(line_end) + 1);
    }

    if (output[0])
        fputs(output, stdout);

    *captured = output;
    return result && WIFEXITED(status) && WEXITSTATUS(status) == 0;
}

static void run_git_command(const char *directory, char *const argv[])
{
    pid_t pid = fork();
    if (pid == 0) {
        int nullfd = open("/dev/null", O_WRONLY);
        if (nullfd >= 0) {
            dup2(nullfd, STDOUT_FILENO);
            dup2(nullfd, STDERR_FILENO);
            close(nullfd);
        }
        if (chdir(directory) != 0)
            _exit(1);
        execvp(argv[0], argv);
        _exit(127);
    }
    if (pid > 0)
        waitpid(pid, NULL, 0);
}

static void git_initial_commit(const char *skill)
{
    char *directory = join_path(GIT_DIR, skill);
    char *init_argv[] = {"git", "init", "-q", NULL};
    char *add_argv[] = {"git", "add", ".", "-f", NULL};

    run_git_command(directory, init_argv);
    run_git_command(directory, add_argv);

    size_t message_size = strlen(skill) + 16;
    char *message = malloc(message_size);
    if (!message) {
        perror("malloc");
        exit(1);
    }
    snprintf(message, message_size, "Initial: %s", skill);
    char *commit_argv[] = {"git", "commit", "-m", message, "-q", NULL};
    run_git_command(directory, commit_argv);

    free(message);
    free(directory);
}

static void git_sync_commit(const char *skill)
{
    char *directory = join_path(GIT_DIR, skill);
    char *add_argv[] = {"git", "add", ".", "-f", NULL};
    run_git_command(directory, add_argv);

    char timestamp[32];
    time_t now = time(NULL);
    struct tm local;
    localtime_r(&now, &local);
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", &local);

    size_t message_size = strlen(timestamp) + 24;
    char *message = malloc(message_size);
    if (!message) {
        perror("malloc");
        exit(1);
    }
    snprintf(message, message_size, "Sync from ClawHub: %s", timestamp);
    char *commit_argv[] = {"git", "commit", "-m", message, "-q", NULL};
    run_git_command(directory, commit_argv);

    free(message);
    free(directory);
}

static void json_string(FILE *file, const char *value)
{
    fputc('"', file);
    for (const unsigned char *p = (const unsigned char *)value; *p; p++) {
        switch (*p) {
        case '"':
            fputs("\\\"", file);
            break;
        case '\\':
            fputs("\\\\", file);
            break;
        case '\b':
            fputs("\\b", file);
            break;
        case '\f':
            fputs("\\f", file);
            break;
        case '\n':
            fputs("\\n", file);
            break;
        case '\r':
            fputs("\\r", file);
            break;
        case '\t':
            fputs("\\t", file);
            break;
        default:
            if (*p < 0x20)
                fprintf(file, "\\u%04x", *p);
            else
                fputc(*p, file);
        }
    }
    fputc('"', file);
}

static void json_string_list(FILE *file, const StringList *list)
{
    fputc('[', file);
    for (size_t i = 0; i < list->count; i++) {
        if (i)
            fputs(", ", file);
        json_string(file, list->items[i]);
    }
    fputc(']', file);
}

static void save_state(void)
{
    ensure_parent_directory(STATE_FILE);
    FILE *file = fopen(STATE_FILE, "w");
    if (!file)
        return;

    char timestamp[64];
    format_iso_timestamp(timestamp, sizeof(timestamp));

    fputs("{\n  \"last_run\": ", file);
    json_string(file, timestamp);
    fputs(",\n  \"results\": {\n    \"synced_to_git\": ", file);
    json_string_list(file, &synced_to_git);
    fputs(",\n    \"synced_to_clawhub\": ", file);
    json_string_list(file, &synced_to_clawhub);
    fputs(",\n    \"up_to_date\": ", file);
    json_string_list(file, &synced);
    fputs(",\n    \"errors\": ", file);
    json_string_list(file, &errors);
    fputs("\n  },\n  \"changes_detected\": {\n", file);
    fprintf(file, "    \"new_in_clawhub\": %zu,\n", new_in_clawhub.count);
    fprintf(file, "    \"new_in_git\": %zu,\n", new_in_git.count);
    fprintf(file, "    \"clawhub_newer\": %zu,\n", clawhub_newer.count);
    fprintf(file, "    \"git_newer\": %zu,\n", git_newer.count);
    fprintf(file, "    \"synced\": %zu\n", synced.count);
    fputs("  }\n}\n", file);
    fclose(file);
}

static void process_new_in_clawhub(void)
{
    for (size_t i = 0; i < new_in_clawhub.count; i++) {
        const char *skill = new_in_clawhub.items[i];
        char *path = join_path(CLAWHUB_DIR, skill);
        char *output = NULL;

        if (run_python_call("validate_skill", path, &output)) {
            write_to_log("INFO", "→ Synchronisiere %s zu Git...", skill);
            free(output);
            output = NULL;

            if (run_python_call("sync_to_git", skill, &output)) {
                git_initial_commit(skill);
                list_append(&synced_to_git, skill);
                write_to_log("INFO", "  ✓ %s synchronisiert", skill);
            }
            free(output);
        } else {
            list_append(&errors, "%s (invalid)");
            free(errors.items[errors.count - 1]);
            errors.items[errors.count - 1] = malloc(strlen(skill) + 11);
            if (errors.items[errors.count - 1])
                sprintf(errors.items[errors.count - 1], "%s (invalid)", skill);
            free(output);
        }
        free(path);
    }
}

static void process_new_in_git(void)
{
    for (size_t i = 0; i < new_in_git.count; i++) {
        const char *skill = new_in_git.items[i];
        char *path = join_path(GIT_DIR, skill);
        char *output = NULL;

        if (run_python_call("validate_skill", path, &output)) {
            write_to_log("INFO", "→ Synchronisiere %s zu ClawHub...", skill);
            free(output);
            output = NULL;

            if (run_python_call("sync_to_clawhub", skill, &output)) {
                list_append(&synced_to_clawhub, skill);
                write_to_log("INFO", "  ✓ %s synchronisiert", skill);
            }
            free(output);
        } else {
            size_t size = strlen(skill) + 11;
            char *message = malloc(size);
            if (message) {
                snprintf(message, size, "%s (invalid)", skill);
                list_append(&errors, message);
                free(message);
            }
            free(output);
        }
        free(path);
    }
}

static void process_changes(ChangeList *changes, const char *direction)
{
    for (size_t i = 0; i < changes->count; i++) {
        const char *skill = changes->items[i].name;
        double diff = changes->items[i].diff;

        if (strcmp(direction, "git") == 0) {
            write_to_log("INFO", "→ Update %s (ClawHub +%.0fs neuer)...", skill, diff);
            char *output = NULL;
            if (run_python_call("sync_to_git", skill, &output)) {
                free(output);
                git_sync_commit(skill);
                list_append(&synced_to_git, skill);
                write_to_log("INFO", "  ✓ %s aktualisiert", skill);
            } else {
                free(output);
                write_to_log("ERROR", "  ✗ ERROR: %s - Synchronisation fehlgeschlagen", skill);
                list_append(&errors, skill);
            }
        } else {
            write_to_log("INFO", "→ Update %s (Git +%.0fs neuer)...", skill, diff);
            char *output = NULL;
            if (run_python_call("sync_to_clawhub", skill, &output)) {
                free(output);
                list_append(&synced_to_clawhub, skill);
                write_to_log("INFO", "  ✓ %s aktualisiert", skill);
            } else {
                free(output);
                write_to_log("ERROR", "  ✗ ERROR: %s - Synchronisation fehlgeschlagen", skill);
                list_append(&errors, skill);
            }
        }
    }
}

int main(void)
{
    write_to_log("INFO", "======================================================================");
    write_to_log("INFO", "CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF");

    char timestamp[64];
    format_iso_timestamp(timestamp, sizeof(timestamp));
    write_to_log("INFO", "Zeitstempel: %s", timestamp);
    write_to_log("INFO", "======================================================================");

    StringList clawhub_skills = get_skill_directories(CLAWHUB_DIR);
    StringList git_skills = get_skill_directories(GIT_DIR);

    write_to_log("INFO", "\n[DRY-RUN] Analysiere Änderungen...");

    for (size_t i = 0; i < clawhub_skills.count; i++) {
        if (!list_contains(&git_skills, clawhub_skills.items[i]))
            list_append(&new_in_clawhub, clawhub_skills.items[i]);
    }
    for (size_t i = 0; i < git_skills.count; i++) {
        if (!list_contains(&clawhub_skills, git_skills.items[i]))
            list_append(&new_in_git, git_skills.items[i]);
    }

    for (size_t i = 0; i < clawhub_skills.count; i++) {
        const char *skill = clawhub_skills.items[i];
        if (!list_contains(&git_skills, skill))
            continue;

        char *clawhub_path = join_path(CLAWHUB_DIR, skill);
        char *git_path = join_path(GIT_DIR, skill);
        double diff = file_mtime(clawhub_path) - file_mtime(git_path);
        free(clawhub_path);
        free(git_path);

        if (diff > 60)
            change_append(&clawhub_newer, skill, diff);
        else if (diff < -60)
            change_append(&git_newer, skill, -diff);
        else
            list_append(&synced, skill);
    }

    size_t total_changes = new_in_clawhub.count + new_in_git.count +
                           clawhub_newer.count + git_newer.count;

    write_to_log("INFO", "Neu in ClawHub: %zu", new_in_clawhub.count);
    write_to_log("INFO", "Neu in Git: %zu", new_in_git.count);
    write_to_log("INFO", "ClawHub neuer: %zu", clawhub_newer.count);
    write_to_log("INFO", "Git neuer: %zu", git_newer.count);
    write_to_log("INFO", "Synchron: %zu", synced.count);

    if (total_changes == 0) {
        write_to_log("INFO", "\n✅ Keine Änderungen erkannt. Sync nicht nötig.");
        write_to_log("INFO", "======================================================================");
        return 0;
    }

    write_to_log("INFO", "\n🔄 %zu Änderungen erkannt - starte Synchronisation...", total_changes);

    process_new_in_clawhub();
    process_new_in_git();
    process_changes(&clawhub_newer, "git");
    process_changes(&git_newer, "clawhub");

    write_to_log("INFO", "\n======================================================================");
    write_to_log("INFO", "SYNCHRONISATION ABGESCHLOSSEN");
    write_to_log("INFO", "======================================================================");
    write_to_log("INFO", "Zu Git synchronisiert:     %zu", synced_to_git.count);
    write_to_log("INFO", "Zu ClawHub synchronisiert: %zu", synced_to_clawhub.count);
    write_to_log("INFO", "Bereits aktuell:           %zu", synced.count);
    write_to_log("INFO", "Fehler:                    %zu", errors.count);

    if (errors.count > 0) {
        char message[8192] = "  Fehlerhafte: ";
        size_t used = strlen(message);
        for (size_t i = 0; i < errors.count && used < sizeof(message); i++) {
            int written = snprintf(message + used, sizeof(message) - used, "%s%s",
                                   i ? ", " : "", errors.items[i]);
            if (written < 0)
                break;
            used += (size_t)written;
        }
        write_to_log("INFO", "%s", message);
    }

    write_to_log("INFO", "======================================================================");
    save_state();
    write_to_log("INFO", "State gespeichert: %s", STATE_FILE);

    return 0;
}
