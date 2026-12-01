// abstraction-provenance: {"artifact_sha256": "c07445c1c62fdabb7b8912b08c5c1b4af380d8913f5e79d7ced92a9f86d4a634", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "c"}
// test_mobile_bridge.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>

// Simple file reading function
char* read_file(const char* filepath) {
    FILE* file = fopen(filepath, "rb");
    if (!file) {
        perror("Failed to open file");
        exit(EXIT_FAILURE);
    }

    // Get file size
    fseek(file, 0, SEEK_END);
    long file_size = ftell(file);
    rewind(file);

    // Allocate memory and read file
    char* content = malloc(file_size + 1);
    if (!content) {
        perror("Memory allocation failed");
        fclose(file);
        exit(EXIT_FAILURE);
    }

    fread(content, 1, file_size, file);
    content[file_size] = '\0';
    fclose(file);

    return content;
}

// Simple substring search
int contains(const char* haystack, const char* needle) {
    return strstr(haystack, needle) != NULL;
}

// Simple string equality check
int str_equals(const char* str1, const char* str2) {
    return strcmp(str1, str2) == 0;
}

int main() {
    const char* root = ".."; // Adjusted for C execution context
    char bridge_path[512];
    snprintf(bridge_path, sizeof(bridge_path), "%s/mobile-shared/webview-bridge.js", root);

    char* source = read_file(bridge_path);

    // Assertions - checking that certain strings are present or absent
    assert(contains(source, "location.hostname !== \"www.tiktok.com\""));
    assert(contains(source, "root.top === root"));
    assert(contains(source, "if (!isTop) return"));
    assert(contains(source, "MAX_MESSAGE_BYTES = 64 * 1024"));
    assert(contains(source, "MAX_AUDIO_SECONDS = 12"));
    assert(contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"));
    assert(contains(source, "ALLOWED_COMMANDS"));
    assert(contains(source, "\"set-auto-reconnect\""));
    assert(contains(source, "\"set-limiter\""));
    assert(contains(source, "\"scan-recommendations\""));
    assert(contains(source, "\"cancel-recommendation-scan\""));
    assert(contains(source, "MAX_MEDIA_URLS = 12"));
    assert(contains(source, "const mediaUrls = new Map()"));
    assert(contains(source, "emit(\"media-url\""));
    assert(contains(source, "addEventListener(\"message\""));
    assert(!contains(source, ".send ="));
    assert(!contains(source, "document.cookie"));
    assert(!contains(source, "localStorage"));
    assert(contains(source, "FORCE_RETURN_KEY = \"tlc-force-return\""));
    assert(contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"));
    assert(!contains(source, "sessionStorage.clear"));
    assert(!contains(source, "innerHTML"));

    // Check copies
    char copy_paths[2][512] = {
        "",
        ""
    };
    snprintf(copy_paths[0], sizeof(copy_paths[0]), "%s/../mobile/ios/Resources/webview-bridge.js", root);
    snprintf(copy_paths[1], sizeof(copy_paths[1]), "%s/../mobile/android/app/src/main/res/raw/webview_bridge.js", root);

    for (int i = 0; i < 2; i++) {
        char* copy_content = read_file(copy_paths[i]);
        assert(str_equals(source, copy_content)); // Simplified comparison
        free(copy_content);
    }

    printf("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n");

    free(source);
    return 0;
}
