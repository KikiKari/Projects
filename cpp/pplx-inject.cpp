// abstraction-provenance: {"artifact_sha256": "3e3bb5cbe598d32b0e1905261ef2b3e58a9f1a45d727a9edd27e1e12f39d6356", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "cpp"}
// pplx-inject.mjs — portiert nach cpp
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Mock classes to simulate JavaScript imports
class Vault {
public:
    void set(const std::string& profile, const std::string& key, const std::string& value) {
        // In real implementation, this would interact with the vault system
        std::cout << "Setting " << key << " for profile " << profile << std::endl;
    }
};

struct ProfilePaths {
    std::string dir;
    std::string modelsCache;
    std::string reinit;
};

void recordLoginSuccess(const std::string& profile, const json& data) {
    // Simulate recording login success
    std::cout << "Recording login success for profile " << profile << std::endl;
}

std::string exec(const std::string& cmd) {
    std::unique_ptr<FILE, decltype(&pclose)> pipe(popen(cmd.c_str(), "r"), pclose);
    if (!pipe) {
        throw std::runtime_error("popen() failed!");
    }
    std::string result;
    char buffer[128];
    while (fgets(buffer, sizeof buffer, pipe.get()) != nullptr) {
        result += buffer;
    }
    return result;
}

ProfilePaths getProfilePaths(const std::string& profile) {
    ProfilePaths paths;
    std::string home = std::getenv("HOME") ? std::getenv("HOME") : "";
    paths.dir = home + "/.perplexity/" + profile;
    paths.modelsCache = paths.dir + "/models.json";
    paths.reinit = paths.dir + "/reinit";
    return paths;
}

std::string chunkFor(const std::string& symbol, const std::vector<std::string>& entries, const std::string& dist) {
    // Simplified implementation - in reality would parse JS files
    return dist + "/chunk-not-found.mjs"; // Placeholder
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "usage: pplx-inject <cookies-file>" << std::endl;
        return 1;
    }

    const char* profile_env = std::getenv("PERPLEXITY_PROFILE");
    std::string PROFILE = profile_env ? profile_env : "codespace";
    
    const char* email_env = std::getenv("PPLX_EMAIL");
    std::string EMAIL = email_env ? email_env : "KarimKiki@gmx.de";

    std::string file = argv[1];

    // Locate the perplexity-user-mcp dist
    std::string DIST;
    const char* dist_env = std::getenv("PPLX_DIST");
    if (dist_env) {
        DIST = dist_env;
    }

    if (DIST.empty() || !fs::exists(DIST)) {
        try {
            std::string find_result = exec("find \"$HOME/.npm/_npx\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1");
            if (!find_result.empty()) {
                DIST = find_result.substr(0, find_result.find_last_not_of(" \n\r\t") + 1);
            }
        } catch (...) {
            // Ignore errors
        }
    }

    if (DIST.empty() || !fs::exists(DIST)) {
        std::cerr << "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)" << std::endl;
        return 1;
    }

    // Parse the cookie input
    std::ifstream t(file);
    std::string text((std::istreambuf_iterator<char>(t)), std::istreambuf_iterator<char>());
    text.erase(0, text.find_first_not_of(" \n\r\t"));
    text.erase(text.find_last_not_of(" \n\r\t") + 1);

    json raw;
    if (text[0] == '[' || text[0] == '{') {
        raw = json::parse(text);
        if (!raw.is_array() && raw.contains("cookies") && raw["cookies"].is_array()) {
            raw = raw["cookies"];
        }
        if (!raw.is_array()) {
            std::cerr << "expected a JSON array of cookies" << std::endl;
            return 1;
        }
    } else if (text.rfind("eyJ", 0) == 0 && text.find("=") == std::string::npos && text.find(";") == std::string::npos) {
        json cookie_entry;
        cookie_entry["name"] = "__Secure-next-auth.session-token";
        cookie_entry["value"] = text;
        raw.push_back(cookie_entry);
    } else {
        size_t start = 0;
        size_t pos = 0;
        while ((pos = text.find("; ", start)) != std::string::npos) {
            std::string kv = text.substr(start, pos - start);
            size_t eq_pos = kv.find("=");
            if (eq_pos != std::string::npos) {
                json cookie_entry;
                cookie_entry["name"] = kv.substr(0, eq_pos);
                cookie_entry["value"] = kv.substr(eq_pos + 1);
                raw.push_back(cookie_entry);
            }
            start = pos + 2;
        }
        // Handle last cookie
        std::string kv = text.substr(start);
        size_t eq_pos = kv.find("=");
        if (eq_pos != std::string::npos) {
            json cookie_entry;
            cookie_entry["name"] = kv.substr(0, eq_pos);
            cookie_entry["value"] = kv.substr(eq_pos + 1);
            raw.push_back(cookie_entry);
        }
    }

    std::vector<json> cookies;
    for (auto& c : raw) {
        if (c.contains("name") && c.contains("value")) {
            std::string domain = ".perplexity.ai";
            if (c.contains("domain")) {
                std::string domain_str = c["domain"];
                if (domain_str.find("perplexity") != std::string::npos) {
                    domain = domain_str;
                }
            }
            
            int expires = -1;
            if (c.contains("expires")) {
                expires = c["expires"];
            } else if (c.contains("expirationDate")) {
                expires = c["expirationDate"];
            }
            
            json cookie_entry;
            cookie_entry["name"] = c["name"];
            cookie_entry["value"] = c["value"];
            cookie_entry["domain"] = domain;
            cookie_entry["path"] = c.contains("path") ? c["path"] : "/";
            cookie_entry["expires"] = expires;
            cookie_entry["httpOnly"] = c.contains("httpOnly") ? c["httpOnly"] : false;
            cookie_entry["secure"] = c.contains("secure") ? c["secure"] : true;
            
            std::string sameSite = "Lax";
            if (c.contains("sameSite")) {
                std::string s = c["sameSite"];
                if (s == "no_restriction" || s == "none") {
                    sameSite = "None";
                } else if (s == "strict") {
                    sameSite = "Strict";
                }
            }
            cookie_entry["sameSite"] = sameSite;
            
            cookies.push_back(cookie_entry);
        }
    }

    std::cout << "Parsed " << cookies.size() << " perplexity.ai cookies: ";
    bool first = true;
    for (const auto& c : cookies) {
        if (!first) std::cout << ", ";
        std::cout << c["name"];
        first = false;
    }
    std::cout << std::endl;

    bool has_session_token = false;
    for (const auto& c : cookies) {
        if (c["name"] == "__Secure-next-auth.session-token") {
            has_session_token = true;
            break;
        }
    }
    
    if (!has_session_token) {
        std::cout << "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate." << std::endl;
    }

    ProfilePaths paths = getProfilePaths(PROFILE);
    if (!fs::exists(paths.dir)) {
        fs::create_directories(paths.dir);
    }

    Vault vault;
    json cookies_json(cookies);
    vault.set(PROFILE, "cookies", cookies_json.dump());
    vault.set(PROFILE, "email", EMAIL);
    
    if (!fs::exists(paths.modelsCache)) {
        json empty_models{{"models", json::object()}};
        std::ofstream models_file(paths.modelsCache);
        models_file << empty_models.dump(2);
    }
    
    json login_data{{"tier", "pro"}, {"loginMode", "manual"}, {"lastLogin", "dummy"}};
    recordLoginSuccess(PROFILE, login_data);
    
    std::ofstream reinit_file(paths.reinit);
    reinit_file << std::to_string(std::time(nullptr));
    
    std::cout << "OK: injected " << cookies.size() << " cookie(s) into vault profile '" << PROFILE << "'." << std::endl;

    return 0;
}
