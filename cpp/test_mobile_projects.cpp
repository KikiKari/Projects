// abstraction-provenance: {"artifact_sha256": "b9d3222679639946da2bc170d49ba8d6df5c9c64ba9f832128a61deb9cc8eec9", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "cpp"}
// test_mobile_projects.py — portiert nach cpp
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <filesystem>
#include <stdexcept>
#include <algorithm>
#include <iterator>
#include <nlohmann/json.hpp>

namespace fs = std::filesystem;
using json = nlohmann::json;

// Helper function to read file content as string
std::string readFile(const fs::path& path) {
    std::ifstream file(path);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path.string());
    }
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

// Helper function to read file as binary
std::vector<char> readBinaryFile(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path.string());
    }
    return std::vector<char>(std::istreambuf_iterator<char>(file), {});
}

// Require function to check conditions
void require(bool condition, const std::string& message) {
    if (!condition) {
        throw std::runtime_error(message);
    }
}

int main() {
    try {
        // Define paths
        fs::path ROOT = fs::current_path().parent_path().parent_path();
        fs::path IOS = ROOT / "mobile" / "ios";
        fs::path ANDROID = ROOT / "mobile" / "android";
        fs::path SHARED = ROOT / "plugin-source" / "mobile-shared" / "webview-bridge.js";

        if (fs::exists(ANDROID)) {
            std::string manifest = readFile(ANDROID / "app" / "src" / "main" / "AndroidManifest.xml");
            std::string gradle = readFile(ANDROID / "app" / "build.gradle.kts");
            std::string android_webview = readFile(ANDROID / "app" / "src" / "main" / "java" / "app" / "tiktoklivecompanion" / "CompanionWebView.kt");
            
            require(gradle.find("minSdk = 21") != std::string::npos && gradle.find("versionName = \"0.8.2\"") != std::string::npos, "Android version contract");
            require(manifest.find("usesCleartextTraffic=\"false\"") != std::string::npos, "Android cleartext must be disabled");
            require(android_webview.find("addJavascriptInterface") == std::string::npos, "insecure Android JavaScript interface");
            require(android_webview.find("addWebMessageListener") != std::string::npos && android_webview.find("ALLOWED_ORIGIN") != std::string::npos, "origin-restricted Android bridge");
            
            // Check for .aar files
            bool hasAarFiles = false;
            for (const auto& entry : fs::directory_iterator(ANDROID / "app" / "libs")) {
                if (entry.path().extension() == ".aar") {
                    hasAarFiles = true;
                    break;
                }
            }
            require(!hasAarFiles, "ShazamKit AAR must not be committed");
            
            auto sharedBytes = readBinaryFile(SHARED);
            auto androidBridgeBytes = readBinaryFile(ANDROID / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js");
            require(sharedBytes == androidBridgeBytes, "Android bridge copy drift");
        }

        if (fs::exists(IOS)) {
            std::string ios_webview = readFile(IOS / "TikTokLiveCompanion" / "CompanionWebView.swift");
            std::string pbx = readFile(IOS / "TikTokLiveCompanion.xcodeproj" / "project.pbxproj");
            
            require(ios_webview.find("forMainFrameOnly: false") != std::string::npos && 
                   ios_webview.find("securityOrigin.host == \"www.tiktok.com\"") != std::string::npos, 
                   "origin-restricted iOS subframe bridge");
                   
            require(pbx.find("MARKETING_VERSION = 0.8.2") != std::string::npos && 
                   pbx.find("IPHONEOS_DEPLOYMENT_TARGET = 15.0") != std::string::npos, 
                   "iOS version contract");
                   
            require(pbx.find("StreamNameNormalizer.swift in Sources") != std::string::npos &&
                   pbx.find("StreamNameNormalizerTests.swift in Sources") != std::string::npos &&
                   pbx.find("MobileUIStructureTests.swift in Sources") != std::string::npos,
                   "iOS source and XCTest membership");
                   
            auto sharedBytes = readBinaryFile(SHARED);
            auto iosBridgeBytes = readBinaryFile(IOS / "Resources" / "webview-bridge.js");
            require(sharedBytes == iosBridgeBytes, "iOS bridge copy drift");
            
            // Read Info.plist as JSON (assuming it's converted to JSON format)
            std::string infoContent = readFile(IOS / "TikTokLiveCompanion" / "Info.plist");
            // Note: In real implementation, you would need a proper plist parser
            // This is a simplified check assuming JSON format
            require(infoContent.find("\"CFBundleShortVersionString\": \"0.8.2\"") != std::string::npos, "iOS plist version");
        }

        // Check for .p8 files
        bool hasP8Files = false;
        for (const auto& entry : fs::recursive_directory_iterator(ROOT)) {
            if (entry.path().extension() == ".p8") {
                hasP8Files = true;
                break;
            }
        }
        require(!hasP8Files, "Apple private key must not be committed");

        // Check schema
        std::string schemaContent = readFile(ROOT / "plugin-source" / "mobile-shared" / "recognition-result.schema.json");
        json schema = json::parse(schemaContent);
        auto enumValues = schema["properties"]["source"]["enum"];
        require(enumValues.size() == 2 && 
               std::find(enumValues.begin(), enumValues.end(), "microphone") != enumValues.end() &&
               std::find(enumValues.begin(), enumValues.end(), "webview") != enumValues.end(),
               "recognition source schema");

        std::cout << "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions" << std::endl;
        
    } catch (const std::exception& e) {
        std::cerr << "FAIL: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
