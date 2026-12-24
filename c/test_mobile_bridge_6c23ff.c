// abstraction-provenance: {"artifact_sha256": "8cef1b73434ae09a890de969eb20fa41e9d7a72186b2cbb54fc48cef3d7fb849", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "c"}
// test_mobile_bridge.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#define _XOPEN_SOURCE 700

#include <assert.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static char *join_path(const char *a, const char *b) {
    size_t a_len = strlen(a);
    size_t b_len = strlen(b);
    int needs_separator = a_len > 0 && a[a_len - 1] != '/';
    char *result = malloc(a_len + (size_t)needs_separator + b_len + 1);

    assert(result != NULL);
    memcpy(result, a, a_len);
    if (needs_separator) {
        result[a_len++] = '/';
    }
    memcpy(result + a_len, b, b_len + 1);
    return result;
}

static char *parent_directory(const char *path) {
    char *copy = strdup(path);
    char *slash;

    assert(copy != NULL);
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

static char *resolve_executable(const char *argv0) {
    char resolved[PATH_MAX];

    if (strchr(argv0, '/') != NULL) {
        if (realpath(argv0, resolved) != NULL) {
            return strdup(resolved);
        }
    } else {
        const char *path_env = getenv("PATH");
        if (path_env != NULL) {
            const char *segment = path_env;
            while (1) {
                const char *end = strchr(segment, ':');
                size_t length = end == NULL ? strlen(segment) : (size_t)(end - segment);
                char *directory;

                if (length == 0) {
                    directory = strdup(".");
                } else {
                    directory = malloc(length + 1);
                    assert(directory != NULL);
                    memcpy(directory, segment, length);
                    directory[length] = '\0';
                }
                assert(directory != NULL);

                char *candidate = join_path(directory, argv0);
                free(directory);
                if (realpath(candidate, resolved) != NULL) {
                    free(candidate);
                    return strdup(resolved);
                }
                free(candidate);

                if (end == NULL) {
                    break;
                }
                segment = end + 1;
            }
        }
    }

    if (getcwd(resolved, sizeof(resolved)) == NULL) {
        return NULL;
    }
    char *candidate = join_path(resolved, argv0);
    char *result = realpath(candidate, resolved) == NULL ? NULL : strdup(resolved);
    free(candidate);
    return result;
}

static char *read_file(const char *path, size_t *length) {
    FILE *file = fopen(path, "rb");
    long file_size;
    char *buffer;

    assert(file != NULL);
    assert(fseek(file, 0, SEEK_END) == 0);
    file_size = ftell(file);
    assert(file_size >= 0);
    assert(fseek(file, 0, SEEK_SET) == 0);

    buffer = malloc((size_t)file_size + 1);
    assert(buffer != NULL);
    assert(fread(buffer, 1, (size_t)file_size, file) == (size_t)file_size);
    buffer[file_size] = '\0';
    assert(fclose(file) == 0);

    *length = (size_t)file_size;
    return buffer;
}

static void assert_contains(const char *source, const char *text) {
    assert(strstr(source, text) != NULL);
}

static void assert_not_contains(const char *source, const char *text) {
    assert(strstr(source, text) == NULL);
}

static void assert_identical_files(const char *first, const char *second) {
    size_t first_length;
    size_t second_length;
    char *first_contents = read_file(first, &first_length);
    char *second_contents = read_file(second, &second_length);

    assert(first_length == second_length);
    assert(memcmp(first_contents, second_contents, first_length) == 0);

    free(first_contents);
    free(second_contents);
}

int main(int argc, char **argv) {
    char *executable;
    char *script_directory;
    char *root;
    char *bridge_path;
    char *ios_copy;
    char *temporary;
    char *android_copy;
    const char *android_root;
    size_t source_length;
    char *source;

    assert(argc > 0);
    executable = resolve_executable(argv[0]);
    assert(executable != NULL);

    script_directory = parent_directory(executable);
    temporary = join_path(script_directory, "..");
    {
        char resolved_root[PATH_MAX];
        assert(realpath(temporary, resolved_root) != NULL);
        root = strdup(resolved_root);
        assert(root != NULL);
    }

    bridge_path = join_path(root, "mobile-shared/webview-bridge.js");
    source = read_file(bridge_path, &source_length);
    (void)source_length;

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

    temporary = join_path(root, "..");
    ios_copy = join_path(temporary, "mobile/ios/Resources/webview-bridge.js");
    assert_identical_files(ios_copy, bridge_path);

    android_root = getenv("TLC_ANDROID_ROOT");
    if (android_root != NULL) {
        temporary = join_path(android_root, "mobile/android/app/src/main/res/raw/webview_bridge.js");
        android_copy = temporary;
        assert_identical_files(android_copy, bridge_path);
    }

    puts("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");

    free(source);
    free(bridge_path);
    free(ios_copy);
    free(root);
    free(script_directory);
    free(executable);
    return 0;
}
