// abstraction-provenance: {"artifact_sha256": "5596a0c77b541b7db7fa978798568f630d3654f0e0c459734aebe595f1d376ae", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "cpp"}
// test_mobile_projects.py — portiert nach cpp
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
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

void require(bool condition, const std::string& message) {
    if (!condition) {
        throw std::runtime_error(message);
    }
}

std::string readFile(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path.string());
    }
    std::ostringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

std::vector<char> readBytes(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + path.string());
    }
    return std::vector<char>(std::istreambuf_iterator<char>(file), {});
}

bool contains(const std::string& haystack, const std::string& needle) {
    return haystack.find(needle) != std::string::npos;
}

bool all_of(const std::string& haystack, const std::vector<std::string>& needles) {
    return std::all_of(needles.begin(), needles.end(),
                       [&haystack](const std::string& needle) {
                           return haystack.find(needle) != std::string::npos;
                       });
}

int main() {
    try {
        fs::path root = fs::current_path();
        while (root.has_parent_path() && !fs::exists(root / ".git")) {
            root = root.parent_path();
        }

        fs::path ios = root / "mobile" / "ios";
        fs::path android = root / "mobile" / "android";
        fs::path shared = root / "plugin-source" / "mobile-shared" / "webview-bridge.js";

        if (fs::exists(android)) {
            auto manifest = readFile(android / "app" / "src" / "main" / "AndroidManifest.xml");
            auto gradle = readFile(android / "app" / "build.gradle.kts");
            auto android_webview = readFile(android / "app" / "src" / "main" / "java" / "app" / "tiktoklivecompanion" / "CompanionWebView.kt");

            require(contains(gradle, "minSdk = 21") && contains(gradle, "versionName = \"0.8.2\""), "Android version contract");
            require(contains(manifest, "usesCleartextTraffic=\"false\""), "Android cleartext must be disabled");
            require(!contains(android_webview, "addJavascriptInterface"), "insecure Android JavaScript interface");
            require(contains(android_webview, "addWebMessageListener") && contains(android_webview, "ALLOWED_ORIGIN"), "origin-restricted Android bridge");

            // Check for .aar files
            std::vector<fs::path> aar_files;
            for (const auto& entry : fs::recursive_directory_iterator(android / "app" / "libs")) {
                if (entry.path().extension() == ".aar") {
                    aar_files.push_back(entry.path());
                }
            }
            require(aar_files.empty(), "ShazamKit AAR must not be committed");

            auto shared_bytes = readBytes(shared);
            auto android_bridge_bytes = readBytes(android / "app" / "src" / "main" / "res" / "raw" / "webview-bridge.js");
            require(shared_bytes == android_bridge_bytes, "Android bridge copy drift");
        }

        if (fs::exists(ios)) {
            auto ios_webview = readFile(ios / "TikTokLiveCompanion" / "CompanionWebView.swift");
            auto pbx = readFile(ios / "TikTokLiveCompanion.xcodeproj" / "project.pbxproj");

            require(contains(ios_webview, "forMainFrameOnly: false") &&
                    contains(ios_webview, "securityOrigin.host == \"www.tiktok.com\""),
                    "origin-restricted iOS subframe bridge");

            require(contains(pbx, "MARKETING_VERSION = 0.8.2") &&
                    contains(pbx, "IPHONEOS_DEPLOYMENT_TARGET = 15.0"),
                    "iOS version contract");

            std::vector<std::string> required_names = {
                "StreamNameNormalizer.swift in Sources",
                "StreamNameNormalizerTests.swift in Sources",
                "MobileUIStructureTests.swift in Sources"
            };
            require(all_of(pbx, required_names), "iOS source and XCTest membership");

            auto shared_bytes = readBytes(shared);
            auto ios_bridge_bytes = readBytes(ios / "Resources" / "webview-bridge.js");
            require(shared_bytes == ios_bridge_bytes, "iOS bridge copy drift");

            // Read Info.plist
            std::ifstream plist_file(ios / "TikTokLiveCompanion" / "Info.plist", std::ios::binary);
            if (!plist_file.is_open()) {
                throw std::runtime_error("Could not open Info.plist");
            }
            // Note: C++ doesn't have built-in plist parsing, so we'll check the raw content
            std::ostringstream plist_buffer;
            plist_buffer << plist_file.rdbuf();
            std::string plist_content = plist_buffer.str();
            
            // Simple check for version string - in real implementation you'd want proper plist parsing
            require(plist_content.find("<key>CFBundleShortVersionString</key>") != std::string::npos &&
                    plist_content.find("<string>0.8.2</string>") != std::string::npos,
                    "iOS plist version");
        }

        // Check for .p8 files
        std::vector<fs::path> p8_files;
        for (const auto& entry : fs::recursive_directory_iterator(root)) {
            if (entry.path().extension() == ".p8") {
                p8_files.push_back(entry.path());
            }
        }
        require(p8_files.empty(), "Apple private key must not be committed");

        // Check schema
        auto schema_content = readFile(root / "plugin-source" / "mobile-shared" / "recognition-result.schema.json");
        auto schema = json::parse(schema_content);
        auto enum_values = schema["properties"]["source"]["enum"];
        require(enum_values.size() == 2 &&
                std::find(enum_values.begin(), enum_values.end(), "microphone") != enum_values.end() &&
                std::find(enum_values.begin(), enum_values.end(), "webview") != enum_values.end(),
                "recognition source schema");

        std::cout << "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions" << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "FAIL: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
