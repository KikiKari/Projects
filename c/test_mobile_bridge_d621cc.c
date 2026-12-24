// abstraction-provenance: {"artifact_sha256": "88ae9cbe9173a1a75e0db9e76d3c3e2ddcdc1e3598a63cb8900ff79be6f9ca94", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "c"}
// test_mobile_bridge.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static void fail(const char *message)
{
    fprintf(stderr, "FAIL: %s\n", message);
    exit(EXIT_FAILURE);
}

static char *join_path(const char *first, const char *second)
{
    size_t first_length = strlen(first);
    size_t second_length = strlen(second);
    int needs_separator = first_length > 0 && first[first_length - 1] != '/';
    char *result = malloc(first_length + (size_t)needs_separator + second_length + 1);

    if (result == NULL) {
        fail("Out of memory");
    }

    memcpy(result, first, first_length);
    if (needs_separator) {
        result[first_length++] = '/';
    }
    memcpy(result + first_length, second, second_length + 1);
    return result;
}

static char *parent_directory(const char *path)
{
    char *copy = strdup(path);
    char *slash;

    if (copy == NULL) {
        fail("Out of memory");
    }

    slash = strrchr(copy, '/');
    if (slash == NULL) {
        free(copy);
        return strdup(".");
    }
    if (slash == copy) {
        slash[1] = '\0';
    } else {
        *slash = '\0';
    }
    return copy;
}

static char *find_script_directory(const char *argv0)
{
    char resolved[PATH_MAX];
    char *directory;

    if (realpath(__FILE__, resolved) != NULL) {
        return parent_directory(resolved);
    }

    if (realpath(argv0, resolved) != NULL) {
        return parent_directory(resolved);
    }

    {
        char cwd[PATH_MAX];
        const char *slash;

        if (getcwd(cwd, sizeof(cwd)) == NULL) {
            fail("Unable to determine current directory");
        }

        slash = strrchr(argv0, '/');
        if (slash == NULL) {
            return strdup(cwd);
        }

        directory = strndup(argv0, (size_t)(slash - argv0));
        if (directory == NULL) {
            fail("Out of memory");
        }

        if (directory[0] == '/') {
            return directory;
        }

        {
            char *absolute = join_path(cwd, directory);
            free(directory);
            return absolute;
        }
    }
}

static char *read_file(const char *path, size_t *length)
{
    FILE *file = fopen(path, "rb");
    long file_size;
    char *contents;

    if (file == NULL) {
        perror(path);
        exit(EXIT_FAILURE);
    }

    if (fseek(file, 0, SEEK_END) != 0 || (file_size = ftell(file)) < 0 ||
        fseek(file, 0, SEEK_SET) != 0) {
        perror(path);
        fclose(file);
        exit(EXIT_FAILURE);
    }

    contents = malloc((size_t)file_size + 1);
    if (contents == NULL) {
        fail("Out of memory");
    }

    if (fread(contents, 1, (size_t)file_size, file) != (size_t)file_size) {
        perror(path);
        free(contents);
        fclose(file);
        exit(EXIT_FAILURE);
    }

    contents[file_size] = '\0';
    fclose(file);
    *length = (size_t)file_size;
    return contents;
}

static void assert_contains(const char *source, const char *text)
{
    if (strstr(source, text) == NULL) {
        fprintf(stderr, "FAIL: Expected source to include: %s\n", text);
        exit(EXIT_FAILURE);
    }
}

static void assert_not_contains(const char *source, const char *text)
{
    if (strstr(source, text) != NULL) {
        fprintf(stderr, "FAIL: Expected source not to include: %s\n", text);
        exit(EXIT_FAILURE);
    }
}

static void check_javascript_syntax(const char *path)
{
    pid_t child = fork();

    if (child < 0) {
        perror("fork");
        exit(EXIT_FAILURE);
    }

    if (child == 0) {
        execlp("node", "node", "--check", path, (char *)NULL);
        perror("node");
        _exit(127);
    }

    {
        int status;
        if (waitpid(child, &status, 0) < 0) {
            perror("waitpid");
            exit(EXIT_FAILURE);
        }
        if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
            fail("JavaScript bridge source failed syntax validation");
        }
    }
}

int main(int argc, char **argv)
{
    char *script_directory;
    char *root;
    char *bridge_path;
    char *ios_root;
    char *android_root;
    char *ios_copy_path;
    char *android_copy_path;
    char *source;
    size_t source_length;
    char *copy;
    size_t copy_length;

    (void)argc;

    script_directory = find_script_directory(argv[0]);
    root = join_path(script_directory, "..");
    {
        char resolved_root[PATH_MAX];
        if (realpath(root, resolved_root) != NULL) {
            free(root);
            root = strdup(resolved_root);
        }
    }

    bridge_path = join_path(root, "mobile-shared/webview-bridge.js");
    source = read_file(bridge_path, &source_length);

    check_javascript_syntax(bridge_path);

    assert_contains(source, "location.hostname !== \"www.tiktok.com\"");
    assert_contains(source, "root.top === root");
    assert_contains(source, "if (!isTop) return");
    assert_contains(source, "MAX_MESSAGE_BYTES = 64 * 1024");
    assert_contains(source, "MAX_AUDIO_SECONDS = 12");
    assert_contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400");
    assert_contains(source, "ALLOWED_COMMANDS");
    assert_contains(source, "\"set-auto-reconnect\"");
    assert_contains(source, "\"set-limiter\"");
    assert_contains(source, "\"scan-recommendations\"");
    assert_contains(source, "\"cancel-recommendation-scan\"");
    assert_contains(source, "MAX_MEDIA_URLS = 12");
    assert_contains(source, "const mediaUrls = new Map()");
    assert_contains(source, "emit(\"media-url\"");
    assert_contains(source, "addEventListener(\"message\"");
    assert_not_contains(source, ".send =");
    assert_not_contains(source, "document.cookie");
    assert_not_contains(source, "localStorage");
    assert_contains(source, "FORCE_RETURN_KEY = \"tlc-force-return\"");
    assert_contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)");
    assert_not_contains(source, "sessionStorage.clear");
    assert_not_contains(source, "innerHTML");

    {
        const char *environment_root = getenv("TLC_IOS_ROOT");
        ios_root = environment_root != NULL
                       ? strdup(environment_root)
                       : join_path(root, "..");
    }
    {
        const char *environment_root = getenv("TLC_ANDROID_ROOT");
        android_root = environment_root != NULL
                           ? strdup(environment_root)
                           : join_path(root, "..");
    }

    ios_copy_path = join_path(ios_root, "mobile/ios/Resources/webview-bridge.js");
    android_copy_path = join_path(
        android_root,
        "mobile/android/app/src/main/res/raw/webview_bridge.js"
    );

    copy = read_file(ios_copy_path, &copy_length);
    if (copy_length != source_length || memcmp(copy, source, source_length) != 0) {
        fprintf(stderr, "FAIL: Bridge copy drifted: %s\n", ios_copy_path);
        exit(EXIT_FAILURE);
    }
    free(copy);

    copy = read_file(android_copy_path, &copy_length);
    if (copy_length != source_length || memcmp(copy, source, source_length) != 0) {
        fprintf(stderr, "FAIL: Bridge copy drifted: %s\n", android_copy_path);
        exit(EXIT_FAILURE);
    }
    free(copy);

    puts("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");

    free(script_directory);
    free(root);
    free(bridge_path);
    free(ios_root);
    free(android_root);
    free(ios_copy_path);
    free(android_copy_path);
    free(source);

    return EXIT_SUCCESS;
}
