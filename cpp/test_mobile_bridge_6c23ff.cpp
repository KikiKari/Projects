// abstraction-provenance: {"artifact_sha256": "f58a2a2253cfe638fe466a7d46d46ef90492eca9e75e2f8d1aac9fa9eae7d5fc", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "cpp"}
// test_mobile_bridge.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>
#include <cstdlib>
#include <stdexcept>

namespace fs = std::filesystem;

static std::string readFile(const fs::path& p) {
    std::ifstream in(p, std::ios::binary);
    if (!in) {
        throw std::runtime_error("Cannot read file: " + p.string());
    }
    std::ostringstream ss;
    ss << in.rdbuf();
    return ss.str();
}

static void require(bool cond, const std::string& msg) {
    if (!cond) {
        std::cerr << "Assertion failed: " << msg << std::endl;
        std::exit(1);
    }
}

static bool contains(const std::string& haystack, const std::string& needle) {
    return haystack.find(needle) != std::string::npos;
}

int main() {
    fs::path testDir = fs::absolute(fs::path(__FILE__)).parent_path();
    fs::path root = testDir.parent_path();
    fs::path bridgePath = root / "mobile-shared" / "webview-bridge.js";
    std::string source = readFile(bridgePath);

    // Syntax validation via vm.Script is not available in C++; the file is read and checked below.

    require(contains(source, "location.hostname !== \"www.tiktok.com\""), "missing hostname guard");
    require(contains(source, "root.top === root"), "missing top frame check");
    require(contains(source, "if (!isTop) return"), "missing isTop return");
    require(contains(source, "MAX_MESSAGE_BYTES = 64 * 1024"), "missing MAX_MESSAGE_BYTES");
    require(contains(source, "MAX_AUDIO_SECONDS = 12"), "missing MAX_AUDIO_SECONDS");
    require(contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"), "missing cooldown");
    require(contains(source, "ALLOWED_COMMANDS"), "missing ALLOWED_COMMANDS");
    require(contains(source, "\"set-auto-reconnect\""), "missing set-auto-reconnect");
    require(contains(source, "\"set-limiter\""), "missing set-limiter");
    require(contains(source, "\"scan-recommendations\""), "missing scan-recommendations");
    require(contains(source, "\"cancel-recommendation-scan\""), "missing cancel-recommendation-scan");
    require(contains(source, "MAX_MEDIA_URLS = 12"), "missing MAX_MEDIA_URLS");
    require(contains(source, "const mediaUrls = new Map()"), "missing mediaUrls map");
    require(contains(source, "emit(\"media-url\""), "missing media-url emit");
    require(contains(source, "addEventListener(\"message\""), "missing message listener");
    require(!contains(source, ".send ="), "unexpected .send assignment");
    require(!contains(source, "document.cookie"), "unexpected document.cookie");
    require(!contains(source, "localStorage"), "unexpected localStorage");
    require(contains(source, "FORCE_RETURN_KEY = \"tlc-force-return\""), "missing FORCE_RETURN_KEY");
    require(contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"), "missing sessionStorage getItem");
    require(!contains(source, "sessionStorage.clear"), "unexpected sessionStorage.clear");
    require(!contains(source, "innerHTML"), "unexpected innerHTML");

    std::vector<fs::path> copies;
    copies.push_back(root / ".." / "mobile" / "ios" / "Resources" / "webview-bridge.js");
    const char* androidRoot = std::getenv("TLC_ANDROID_ROOT");
    if (androidRoot && *androidRoot) {
        copies.push_back(fs::path(androidRoot) / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js");
    }

    for (const auto& copy : copies) {
        std::string copySource = readFile(copy);
        require(copySource == source, "Bridge copy drifted: " + copy.string());
    }

    std::cout << "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards" << std::endl;
    return 0;
}
