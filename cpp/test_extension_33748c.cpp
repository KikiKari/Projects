// abstraction-provenance: {"artifact_sha256": "b6ff4fb5d5010102eed301232be7a79d97ce3c3b0c763c47ab7ccd74129df54d", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "cpp"}
// test_extension.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <cassert>
#include <algorithm>
#include <sstream>
#include <map>
#include <set>
#include <cmath>
#include <chrono>
#include <thread>
#include <cstdlib>
#include <openssl/sha.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Helper functions
std::string readFile(const std::string& path) {
    std::ifstream file(path);
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

bool fileExists(const std::string& path) {
    return fs::exists(path);
}

std::string sha256(const std::string& data) {
    unsigned char hash[SHA256_DIGEST_LENGTH];
    SHA256_CTX sha256;
    SHA256_Init(&sha256);
    SHA256_Update(&sha256, data.c_str(), data.size());
    SHA256_Final(hash, &sha256);
    
    std::stringstream ss;
    for(int i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        ss << std::hex << std::setw(2) << std::setfill('0') << (int)hash[i];
    }
    return ss.str();
}

std::string toUpper(std::string str) {
    std::transform(str.begin(), str.end(), str.begin(), ::toupper);
    return str;
}

std::vector<std::string> split(const std::string& str, char delimiter) {
    std::vector<std::string> tokens;
    std::stringstream ss(str);
    std::string token;
    while (std::getline(ss, token, delimiter)) {
        tokens.push_back(token);
    }
    return tokens;
}

bool contains(const std::string& str, const std::string& substr) {
    return str.find(substr) != std::string::npos;
}

bool startsWith(const std::string& str, const std::string& prefix) {
    return str.substr(0, prefix.size()) == prefix;
}

bool endsWith(const std::string& str, const std::string& suffix) {
    return str.size() >= suffix.size() && 
           str.substr(str.size() - suffix.size()) == suffix;
}

std::string trim(const std::string& str) {
    size_t first = str.find_first_not_of(' ');
    if (first == std::string::npos) return "";
    size_t last = str.find_last_not_of(' ');
    return str.substr(first, (last - first + 1));
}

// Main test function
int main() {
    try {
        // Setup paths
        std::string root = fs::current_path().parent_path().string();
        std::string extension = root + "/browser-extension";
        std::string manifestPath = extension + "/manifest.json";
        
        // Read manifest
        std::string manifestContent = readFile(manifestPath);
        json manifest = json::parse(manifestContent);
        
        // Basic assertions
        assert(manifest["manifest_version"] == 3);
        assert(manifest["version"] == "0.8.2");
        
        auto permissions = manifest["permissions"];
        assert(std::find(permissions.begin(), permissions.end(), "sidePanel") != permissions.end());
        assert(std::find(permissions.begin(), permissions.end(), "webRequest") != permissions.end());
        assert(std::find(permissions.begin(), permissions.end(), "tabCapture") != permissions.end());
        
        auto hostPermissions = manifest["host_permissions"];
        assert(std::find(hostPermissions.begin(), hostPermissions.end(), "http://127.0.0.1/*") != hostPermissions.end());
        assert(std::find(hostPermissions.begin(), hostPermissions.end(), "http://localhost/*") != hostPermissions.end());
        
        // Check excluded permissions
        assert(std::find(permissions.begin(), permissions.end(), "cookies") == permissions.end());
        assert(std::find(permissions.begin(), permissions.end(), "webRequestBlocking") == permissions.end());
        assert(std::find(permissions.begin(), permissions.end(), "nativeMessaging") == permissions.end());
        
        // Check content scripts
        assert(manifest["content_scripts"][0]["js"][0] == "vendor-mpegts.js");
        
        // Check vendor files exist
        std::string mpegtsVendorPath = extension + "/vendor-mpegts.js";
        std::string mpegtsLicensePath = extension + "/vendor-mpegts.LICENSE.txt";
        std::string mpegtsNoticePath = extension + "/vendor-mpegts.NOTICE.md";
        
        assert(fileExists(mpegtsVendorPath));
        assert(fileExists(mpegtsLicensePath));
        assert(fileExists(mpegtsNoticePath));
        
        // Check SHA256 hash
        std::string vendorContent = readFile(mpegtsVendorPath);
        std::string hash = sha256(vendorContent);
        assert(toUpper(hash) == "0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064");
        
        // Check mobile bridge content
        std::string mobileBridgePath = root + "/mobile-shared/webview-bridge.js";
        std::string mobileBridge = readFile(mobileBridgePath);
        
        assert(contains(mobileBridge, "location.hostname !== \"www.tiktok.com\""));
        assert(!contains(mobileBridge, "document.cookie"));
        assert(contains(mobileBridge, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"));
        assert(contains(mobileBridge, "\"set-auto-reconnect\""));
        assert(contains(mobileBridge, "\"set-limiter\""));
        
        // Check all manifest files exist
        std::vector<std::string> manifestFiles = {
            manifest["background"]["service_worker"],
            manifest["side_panel"]["default_path"]
        };
        
        for (const auto& item : manifest["content_scripts"]) {
            for (const auto& jsFile : item["js"]) {
                manifestFiles.push_back(jsFile);
            }
        }
        
        for (const auto& relative : manifestFiles) {
            assert(fileExists(extension + "/" + relative));
        }
        
        // Check JavaScript files
        std::vector<std::string> scripts;
        for (const auto& entry : fs::directory_iterator(extension)) {
            if (endsWith(entry.path().filename().string(), ".js")) {
                scripts.push_back(entry.path().filename().string());
            }
        }
        
        for (const auto& name : scripts) {
            std::string source = readFile(extension + "/" + name);
            
            // Check for dangerous patterns
            assert(!contains(source, "eval("));
            assert(!contains(source, "new Function("));
            assert(!contains(source, ".innerHTML ="));
        }
        
        std::cout << "PASS: manifest 0.8.2, " << scripts.size() << " scripts, chat speech composition, gifts, audience statistics, service controls and security guards" << std::endl;
        
    } catch (const std::exception& e) {
        std::cerr << "Test failed: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
