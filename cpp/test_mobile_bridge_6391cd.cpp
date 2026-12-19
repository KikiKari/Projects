// abstraction-provenance: {"artifact_sha256": "5c2b7bcdb8e88f0bbbc13c3d38837f8750b14be723c81a3795c61323022f4397", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "cpp"}
// test_mobile_bridge.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>

namespace fs = std::filesystem;

static fs::path getExecutableDir(const char* argv0) {
    fs::path p(argv0);
    if (p.is_relative()) {
        p = fs::current_path() / p;
    }
    p = fs::weakly_canonical(p);
    return p.parent_path();
}

static std::string readFile(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) {
        std::cerr << "Error: cannot open file: " << path << std::endl;
        std::exit(EXIT_FAILURE);
    }
    std::ostringstream ss;
    ss << file.rdbuf();
    return ss.str();
}

static void checkIncludes(const std::string& source, const std::string& substr) {
    if (source.find(substr) == std::string::npos) {
        std::cerr << "Assertion failed: source includes \"" << substr << "\"" << std::endl;
        std::exit(EXIT_FAILURE);
    }
}

static void checkNotIncludes(const std::string& source, const std::string& substr) {
    if (source.find(substr) != std::string::npos) {
        std::cerr << "Assertion failed: source does not include \"" << substr << "\"" << std::endl;
        std::exit(EXIT_FAILURE);
    }
}

static void checkEqual(const std::string& a, const std::string& b, const std::string& message) {
    if (a != b) {
        std::cerr << message << std::endl;
        std::exit(EXIT_FAILURE);
    }
}

int main(int argc, char* argv[]) {
    fs::path execDir = getExecutableDir(argv[0]);
    fs::path root = fs::weakly_canonical(execDir / "..");
    fs::path bridgePath = root / "mobile-shared" / "webview-bridge.js";
    std::string source = readFile(bridgePath);

    checkIncludes(source, R"(location.hostname !== "www.tiktok.com")");
    checkIncludes(source, "root.top === root");
    checkIncludes(source, "if (!isTop) return");
    checkIncludes(source, "MAX_MESSAGE_BYTES = 64 * 1024");
    checkIncludes(source, "MAX_AUDIO_SECONDS = 12");
    checkIncludes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400");
    checkIncludes(source, "ALLOWED_COMMANDS");
    checkIncludes(source, "\"set-auto-reconnect\"");
    checkIncludes(source, "\"set-limiter\"");
    checkIncludes(source, "\"scan-recommendations\"");
    checkIncludes(source, "\"cancel-recommendation-scan\"");
    checkIncludes(source, "MAX_MEDIA_URLS = 12");
    checkIncludes(source, "const mediaUrls = new Map()");
    checkIncludes(source, "emit(\"media-url\"");
    checkIncludes(source, "addEventListener(\"message\"");
    checkIncludes(source, "FORCE_RETURN_KEY = \"tlc-force-return\"");
    checkIncludes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)");

    checkNotIncludes(source, ".send =");
    checkNotIncludes(source, "document.cookie");
    checkNotIncludes(source, "localStorage");
    checkNotIncludes(source, "sessionStorage.clear");
    checkNotIncludes(source, "innerHTML");

    std::vector<fs::path> copies;
    const char* iosRoot = std::getenv("TLC_IOS_ROOT");
    if (iosRoot && *iosRoot) {
        copies.push_back(fs::path(iosRoot) / "mobile" / "ios" / "Resources" / "webview-bridge.js");
    }
    copies.push_back(root / ".." / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js");

    for (const auto& copy : copies) {
        std::string copySource = readFile(copy);
        checkEqual(copySource, source, "Bridge copy drifted: " + copy.string());
    }

    std::cout << "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards" << std::endl;
    return 0;
}
