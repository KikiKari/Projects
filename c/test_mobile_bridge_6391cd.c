// abstraction-provenance: {"artifact_sha256": "fa7bf1b9f5126962beb2957b579ac79eaa1712782ef607a01d51eda65062dfcf", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "c"}
// test_mobile_bridge.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#define _XOPEN_SOURCE 700

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <limits.h>

static char *join_path(const char *a, const char *b)
{
    size_t a_len = strlen(a);
    size_t b_len = strlen(b);
    int needs_slash = a_len > 0 && a[a_len - 1] != '/';
    char *result = malloc(a_len + (size_t)needs_slash + b_len + 1);

    if (result == NULL) {
        return NULL;
    }

    memcpy(result, a, a_len);
    if (needs_slash) {
        result[a_len++] = '/';
    }
    memcpy(result + a_len, b, b_len + 1);
    return result;
}

static char *parent_directory(const char *path)
{
    char *result = strdup(path);
    size_t len;

    if (result == NULL) {
        return NULL;
    }

    len = strlen(result);
    while (len > 1 && result[len - 1] == '/') {
        result[--len] = '\0';
    }

    char *slash = strrchr(result, '/');
    if (slash == NULL) {
        strcpy(result, ".");
    } else if (slash == result) {
        result[1] = '\0';
    } else {
        *slash = '\0';
    }

    return result;
}

static char *absolute_path(const char *path)
{
    char *resolved = realpath(path, NULL);
    if (resolved != NULL) {
        return resolved;
    }

    if (path[0] == '/') {
        return strdup(path);
    }

    char cwd[PATH_MAX];
    if (getcwd(cwd, sizeof(cwd)) == NULL) {
        return strdup(path);
    }

    return join_path(cwd, path);
}

static char *find_executable(const char *argv0)
{
    if (strchr(argv0, '/') != NULL) {
        return absolute_path(argv0);
    }

    const char *path_env = getenv("PATH");
    if (path_env != NULL) {
        const char *segment = path_env;

        for (;;) {
            const char *end = strchr(segment, ':');
            size_t segment_len = end == NULL ? strlen(segment) : (size_t)(end - segment);
            char *directory;

            if (segment_len == 0) {
                directory = strdup(".");
            } else {
                directory = malloc(segment_len + 1);
                if (directory != NULL) {
                    memcpy(directory, segment, segment_len);
                    directory[segment_len] = '\0';
                }
            }

            if (directory == NULL) {
                return NULL;
            }

            char *candidate = join_path(directory, argv0);
            free(directory);
            if (candidate == NULL) {
                return NULL;
            }

            if (access(candidate, X_OK) == 0) {
                char *resolved = absolute_path(candidate);
                free(candidate);
                if (resolved != NULL) {
                    return resolved;
                }
            } else {
                free(candidate);
            }

            if (end == NULL) {
                break;
            }
            segment = end + 1;
        }
    }

    return absolute_path(argv0);
}

static char *read_file(const char *path, size_t *length)
{
    FILE *file = fopen(path, "rb");
    if (file == NULL) {
        fprintf(stderr, "Could not read file: %s\n", path);
        return NULL;
    }

    if (fseek(file, 0, SEEK_END) != 0) {
        fprintf(stderr, "Could not read file: %s\n", path);
        fclose(file);
        return NULL;
    }

    long file_size = ftell(file);
    if (file_size < 0 || fseek(file, 0, SEEK_SET) != 0) {
        fprintf(stderr, "Could not read file: %s\n", path);
        fclose(file);
        return NULL;
    }

    char *content = malloc((size_t)file_size + 1);
    if (content == NULL) {
        fclose(file);
        return NULL;
    }

    size_t bytes_read = fread(content, 1, (size_t)file_size, file);
    if (bytes_read != (size_t)file_size || ferror(file)) {
        fprintf(stderr, "Could not read file: %s\n", path);
        free(content);
        fclose(file);
        return NULL;
    }

    content[bytes_read] = '\0';
    fclose(file);
    *length = bytes_read;
    return content;
}

static int assert_contains(const char *source, const char *needle, int expected)
{
    int found = strstr(source, needle) != NULL;
    if (found != expected) {
        fprintf(stderr, "Assertion failed: source %s \"%s\"\n",
                expected ? "does not contain" : "contains", needle);
        return 0;
    }
    return 1;
}

static int compare_copy(const char *path, const char *source, size_t source_length)
{
    size_t copy_length;
    char *copy = read_file(path, &copy_length);
    if (copy == NULL) {
        return 0;
    }

    if (copy_length != source_length || memcmp(copy, source, source_length) != 0) {
        fprintf(stderr, "Bridge copy drifted: %s\n", path);
        free(copy);
        return 0;
    }

    free(copy);
    return 1;
}

int main(int argc, char **argv)
{
    (void)argc;

    char *executable = find_executable(argv[0]);
    if (executable == NULL) {
        fprintf(stderr, "Could not determine executable path\n");
        return 1;
    }

    char *test_directory = parent_directory(executable);
    free(executable);
    if (test_directory == NULL) {
        return 1;
    }

    char *root = parent_directory(test_directory);
    free(test_directory);
    if (root == NULL) {
        return 1;
    }

    char *bridge_directory = join_path(root, "mobile-shared");
    char *bridge_path = bridge_directory == NULL
        ? NULL
        : join_path(bridge_directory, "webview-bridge.js");
    free(bridge_directory);
    if (bridge_path == NULL) {
        free(root);
        return 1;
    }

    size_t source_length;
    char *source = read_file(bridge_path, &source_length);
    if (source == NULL) {
        free(bridge_path);
        free(root);
        return 1;
    }

    int ok = 1;
    ok &= assert_contains(source, "location.hostname !== \"www.tiktok.com\"", 1);
    ok &= assert_contains(source, "root.top === root", 1);
    ok &= assert_contains(source, "if (!isTop) return", 1);
    ok &= assert_contains(source, "MAX_MESSAGE_BYTES = 64 * 1024", 1);
    ok &= assert_contains(source, "MAX_AUDIO_SECONDS = 12", 1);
    ok &= assert_contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400", 1);
    ok &= assert_contains(source, "ALLOWED_COMMANDS", 1);
    ok &= assert_contains(source, "\"set-auto-reconnect\"", 1);
    ok &= assert_contains(source, "\"set-limiter\"", 1);
    ok &= assert_contains(source, "\"scan-recommendations\"", 1);
    ok &= assert_contains(source, "\"cancel-recommendation-scan\"", 1);
    ok &= assert_contains(source, "MAX_MEDIA_URLS = 12", 1);
    ok &= assert_contains(source, "const mediaUrls = new Map()", 1);
    ok &= assert_contains(source, "emit(\"media-url\"", 1);
    ok &= assert_contains(source, "addEventListener(\"message\"", 1);
    ok &= assert_contains(source, ".send =", 0);
    ok &= assert_contains(source, "document.cookie", 0);
    ok &= assert_contains(source, "localStorage", 0);
    ok &= assert_contains(source, "FORCE_RETURN_KEY = \"tlc-force-return\"", 1);
    ok &= assert_contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)", 1);
    ok &= assert_contains(source, "sessionStorage.clear", 0);
    ok &= assert_contains(source, "innerHTML", 0);

    const char *ios_root = getenv("TLC_IOS_ROOT");
    if (ios_root != NULL && ios_root[0] != '\0') {
        char *ios_copy = join_path(ios_root, "mobile/ios/Resources/webview-bridge.js");
        if (ios_copy == NULL) {
            ok = 0;
        } else {
            ok &= compare_copy(ios_copy, source, source_length);
            free(ios_copy);
        }
    }

    char *android_base = join_path(root, "../mobile/android/app/src/main/res/raw");
    char *android_copy = android_base == NULL
        ? NULL
        : join_path(android_base, "webview_bridge.js");
    free(android_base);

    if (android_copy == NULL) {
        ok = 0;
    } else {
        ok &= compare_copy(android_copy, source, source_length);
        free(android_copy);
    }

    free(source);
    free(bridge_path);
    free(root);

    if (!ok) {
        return 1;
    }

    puts("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");
    return 0;
}
