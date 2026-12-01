// abstraction-provenance: {"artifact_sha256": "5ef6696aa138ffb6972e97b1875872910dee6327cb0305da4d9f54f3a5e3d945", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "cpp"}
// test_mobile_bridge.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <cassert>
#include <filesystem>

namespace fs = std::filesystem;

int main() {
    // Get the current path and resolve paths
    fs::path current_path = fs::current_path();
    fs::path root = current_path.parent_path();
    fs::path bridgePath = root / "mobile-shared" / "webview-bridge.js";
    
    // Read the source file
    std::ifstream file(bridgePath);
    std::string source((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
    file.close();
    
    // Perform assertions - checking if substrings exist in source
    assert(source.find("location.hostname !== \"www.tiktok.com\"") != std::string::npos);
    assert(source.find("root.top === root") != std::string::npos);
    assert(source.find("if (!isTop) return") != std::string::npos);
    assert(source.find("MAX_MESSAGE_BYTES = 64 * 1024") != std::string::npos);
    assert(source.find("MAX_AUDIO_SECONDS = 12") != std::string::npos);
    assert(source.find("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") != std::string::npos);
    assert(source.find("ALLOWED_COMMANDS") != std::string::npos);
    assert(source.find("\"set-auto-reconnect\"") != std::string::npos);
    assert(source.find("\"set-limiter\"") != std::string::npos);
    assert(source.find("\"scan-recommendations\"") != std::string::npos);
    assert(source.find("\"cancel-recommendation-scan\"") != std::string::npos);
    assert(source.find("MAX_MEDIA_URLS = 12") != std::string::npos);
    assert(source.find("const mediaUrls = new Map()") != std::string::npos);
    assert(source.find("emit(\"media-url\"") != std::string::npos);
    assert(source.find("addEventListener(\"message\"") != std::string::npos);
    assert(source.find(".send =") == std::string::npos);
    assert(source.find("document.cookie") == std::string::npos);
    assert(source.find("localStorage") == std::string::npos);
    assert(source.find("FORCE_RETURN_KEY = \"tlc-force-return\"") != std::string::npos);
    assert(source.find("sessionStorage.getItem(FORCE_RETURN_KEY)") != std::string::npos);
    assert(source.find("sessionStorage.clear") == std::string::npos);
    assert(source.find("innerHTML") == std::string::npos);
    
    // Check copies
    std::vector<fs::path> copies = {
        root.parent_path() / "mobile" / "ios" / "Resources" / "webview-bridge.js",
        root.parent_path() / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js"
    };
    
    for (const auto& copy : copies) {
        std::ifstream copyFile(copy);
        std::string copySource((std::istreambuf_iterator<char>(copyFile)), std::istreambuf_iterator<char>());
        copyFile.close();
        
        assert(copySource == source && "Bridge copy drifted: " + copy.string());
    }
    
    std::cout << "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards" << std::endl;
    
    return 0;
}
