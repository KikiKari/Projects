// abstraction-provenance: {"artifact_sha256": "aa82bd1b4317e18a90e5e9cad0d0751b63768132a8ed4f46c95fa62875c31823", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "cpp"}
// test_mobile_bridge.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <iterator>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs = std::filesystem;

static std::string readFile(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) {
        throw std::runtime_error("Unable to read file: " + path.string());
    }
    return std::string(std::istreambuf_iterator<char>(file),
                       std::istreambuf_iterator<char>());
}

static bool contains(const std::string& text, const std::string& needle) {
    return text.find(needle) != std::string::npos;
}

static void assertOk(bool condition, const std::string& expression) {
    if (!condition) {
        throw std::runtime_error("Assertion failed: " + expression);
    }
}

int main() {
    try {
        const fs::path sourceFile =
            fs::absolute(fs::path(__FILE__)).lexically_normal();
        const fs::path root =
            (sourceFile.parent_path() / "..").lexically_normal();
        const fs::path bridgePath =
            root / "mobile-shared" / "webview-bridge.js";
        const std::string source = readFile(bridgePath);

        assertOk(contains(source, "location.hostname !== \"www.tiktok.com\""),
                 "source.includes('location.hostname !== \"www.tiktok.com\"')");
        assertOk(contains(source, "root.top === root"),
                 "source.includes(\"root.top === root\")");
        assertOk(contains(source, "if (!isTop) return"),
                 "source.includes(\"if (!isTop) return\")");
        assertOk(contains(source, "MAX_MESSAGE_BYTES = 64 * 1024"),
                 "source.includes(\"MAX_MESSAGE_BYTES = 64 * 1024\")");
        assertOk(contains(source, "MAX_AUDIO_SECONDS = 12"),
                 "source.includes(\"MAX_AUDIO_SECONDS = 12\")");
        assertOk(contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"),
                 "source.includes(\"QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400\")");
        assertOk(contains(source, "ALLOWED_COMMANDS"),
                 "source.includes(\"ALLOWED_COMMANDS\")");
        assertOk(contains(source, "\"set-auto-reconnect\""),
                 "source.includes('\"set-auto-reconnect\"')");
        assertOk(contains(source, "\"set-limiter\""),
                 "source.includes('\"set-limiter\"')");
        assertOk(contains(source, "\"scan-recommendations\""),
                 "source.includes('\"scan-recommendations\"')");
        assertOk(contains(source, "\"cancel-recommendation-scan\""),
                 "source.includes('\"cancel-recommendation-scan\"')");
        assertOk(contains(source, "MAX_MEDIA_URLS = 12"),
                 "source.includes(\"MAX_MEDIA_URLS = 12\")");
        assertOk(contains(source, "const mediaUrls = new Map()"),
                 "source.includes(\"const mediaUrls = new Map()\")");
        assertOk(contains(source, "emit(\"media-url\""),
                 "source.includes('emit(\"media-url\"')");
        assertOk(contains(source, "addEventListener(\"message\""),
                 "source.includes('addEventListener(\"message\"')");
        assertOk(!contains(source, ".send ="),
                 "!source.includes(\".send =\")");
        assertOk(!contains(source, "document.cookie"),
                 "!source.includes(\"document.cookie\")");
        assertOk(!contains(source, "localStorage"),
                 "!source.includes(\"localStorage\")");
        assertOk(contains(source, "FORCE_RETURN_KEY = \"tlc-force-return\""),
                 "source.includes('FORCE_RETURN_KEY = \"tlc-force-return\"')");
        assertOk(contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"),
                 "source.includes(\"sessionStorage.getItem(FORCE_RETURN_KEY)\")");
        assertOk(!contains(source, "sessionStorage.clear"),
                 "!source.includes(\"sessionStorage.clear\")");
        assertOk(!contains(source, "innerHTML"),
                 "!source.includes(\"innerHTML\")");

        const char* iosRootEnv = std::getenv("TLC_IOS_ROOT");
        const char* androidRootEnv = std::getenv("TLC_ANDROID_ROOT");

        const fs::path parentRoot = root.parent_path();
        const fs::path iosRoot =
            iosRootEnv != nullptr && *iosRootEnv != '\0'
                ? fs::path(iosRootEnv)
                : parentRoot;
        const fs::path androidRoot =
            androidRootEnv != nullptr && *androidRootEnv != '\0'
                ? fs::path(androidRootEnv)
                : parentRoot;

        const std::vector<fs::path> copies = {
            iosRoot / "mobile" / "ios" / "Resources" / "webview-bridge.js",
            androidRoot / "mobile" / "android" / "app" / "src" / "main" /
                "res" / "raw" / "webview_bridge.js"
        };

        for (const fs::path& copy : copies) {
            if (readFile(copy) != source) {
                throw std::runtime_error("Bridge copy drifted: " + copy.string());
            }
        }

        std::cout << "PASS: mobile bridge origin, main-frame, size, command, "
                     "audio-duration and storage guards\n";
        return 0;
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
