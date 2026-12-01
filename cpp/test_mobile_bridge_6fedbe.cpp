// abstraction-provenance: {"artifact_sha256": "182469e9c13e0978157892836a4064f380cdcd6eaa5d128d842fe6ab51faa359", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "cpp"}
// test_mobile_bridge.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <cassert>
#include <filesystem>

namespace fs = std::filesystem;

int main() {
    // Get the current path and navigate to the root
    fs::path current_path = fs::current_path();
    fs::path root = current_path.parent_path();
    fs::path bridgePath = root / "mobile-shared" / "webview-bridge.js";

    // Read the source file
    std::ifstream file(bridgePath);
    std::stringstream buffer;
    buffer << file.rdbuf();
    std::string source = buffer.str();

    // Run a basic syntax check by creating a script context (simplified)
    // In C++ we don't have vm.Script, so we just read and check content
    
    // Perform assertions on content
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
        std::stringstream copyBuffer;
        copyBuffer << copyFile.rdbuf();
        std::string copySource = copyBuffer.str();
        
        if (copySource != source) {
            std::cerr << "Bridge copy drifted: " << copy << std::endl;
            return 1;
        }
    }

    std::cout << "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards" << std::endl;

    return 0;
}
