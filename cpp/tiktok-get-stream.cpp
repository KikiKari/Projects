// abstraction-provenance: {"artifact_sha256": "8d7add1ee7c72ba0b255bfd4557d813e46a2158ae4d1078281bf26ca675d9e4d", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "cpp"}
// tiktok-get-stream.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <algorithm>
#include <filesystem>
#include <cstdlib>
#include <ctime>
#include <iomanip>
#include <sstream>
#include <array>
#include <thread>
#include <chrono>
#include <future>
#include <regex>
#include <stdexcept>

// Minimalistic JSON implementation for output
namespace json {
    std::string escape(const std::string& s) {
        std::string result;
        for (char c : s) {
            switch (c) {
                case '"': result += "\\\""; break;
                case '\\': result += "\\\\"; break;
                case '\b': result += "\\b"; break;
                case '\f': result += "\\f"; break;
                case '\n': result += "\\n"; break;
                case '\r': result += "\\r"; break;
                case '\t': result += "\\t"; break;
                default:
                    if (static_cast<unsigned char>(c) < 0x20) {
                        std::ostringstream oss;
                        oss << "\\u" << std::hex << std::setw(4) << std::setfill('0') << static_cast<int>(c);
                        result += oss.str();
                    } else {
                        result += c;
                    }
            }
        }
        return result;
    }

    std::string stringify(const std::string& s) {
        return "\"" + escape(s) + "\"";
    }

    std::string stringify(int n) {
        return std::to_string(n);
    }

    std::string stringify(bool b) {
        return b ? "true" : "false";
    }

    std::string stringify(double d) {
        std::ostringstream oss;
        oss << std::fixed << std::setprecision(2) << d;
        return oss.str();
    }

    std::string stringify(const std::vector<std::string>& arr) {
        std::string res = "[";
        for (size_t i = 0; i < arr.size(); ++i) {
            if (i > 0) res += ", ";
            res += stringify(arr[i]);
        }
        res += "]";
        return res;
    }

    std::string stringify(const std::map<std::string, std::string>& obj) {
        std::string res = "{";
        bool first = true;
        for (const auto& [k, v] : obj) {
            if (!first) res += ", ";
            res += stringify(k) + ": " + stringify(v);
            first = false;
        }
        res += "}";
        return res;
    }

    std::string stringify(const std::map<std::string, int>& obj) {
        std::string res = "{";
        bool first = true;
        for (const auto& [k, v] : obj) {
            if (!first) res += ", ";
            res += stringify(k) + ": " + stringify(v);
            first = false;
        }
        res += "}";
        return res;
    }

    std::string stringify(const std::map<std::string, bool>& obj) {
        std::string res = "{";
        bool first = true;
        for (const auto& [k, v] : obj) {
            if (!first) res += ", ";
            res += stringify(k) + ": " + stringify(v);
            first = false;
        }
        res += "}";
        return res;
    }

    std::string stringify(const std::map<std::string, double>& obj) {
        std::string res = "{";
        bool first = true;
        for (const auto& [k, v] : obj) {
            if (!first) res += ", ";
            res += stringify(k) + ": " + stringify(v);
            first = false;
        }
        res += "}";
        return res;
    }

    std::string stringify(const std::vector<std::map<std::string, std::string>>& arr) {
        std::string res = "[";
        for (size_t i = 0; i < arr.size(); ++i) {
            if (i > 0) res += ", ";
            res += stringify(arr[i]);
        }
        res += "]";
        return res;
    }

    std::string stringify(const std::vector<std::map<std::string, std::string>>& arr,
                          const std::string& indent = "") {
        std::string res = "[\n";
        for (size_t i = 0; i < arr.size(); ++i) {
            res += indent + "  {\n";
            const auto& obj = arr[i];
            bool first = true;
            for (const auto& [k, v] : obj) {
                if (!first) res += ",\n";
                res += indent + "    \"" + k + "\": " + stringify(v);
                first = false;
            }
            res += "\n" + indent + "  }";
            if (i < arr.size() - 1) res += ",";
            res += "\n";
        }
        res += indent + "]";
        return res;
    }

    std::string stringify(const std::map<std::string, std::string>& obj, const std::string& indent) {
        std::string res = "{\n";
        bool first = true;
        for (const auto& [k, v] : obj) {
            if (!first) res += ",\n";
            res += indent + "  \"" + k + "\": " + stringify(v);
            first = false;
        }
        res += "\n" + indent + "}";
        return res;
    }
}

// Helper: get current ISO timestamp
std::string get_iso_timestamp() {
    auto now = std::time(nullptr);
    auto tm = *std::gmtime(&now);
    std::ostringstream oss;
    oss << std::put_time(&tm, "%Y-%m-%dT%H:%M:%SZ");
    return oss.str();
}

// Helper: execute command and capture stdout
std::pair<int, std::string> execute_command(const std::string& cmd) {
    std::array<char, 128> buffer;
    std::string result;
    FILE* pipe = popen(cmd.c_str(), "r");
    if (!pipe) {
        return { -1, "" };
    }
    while (fgets(buffer.data(), buffer.size(), pipe) != nullptr) {
        result += buffer.data();
    }
    int status = pclose(pipe);
    return { WIFEXITED(status) ? WEXITSTATUS(status) : -1, result };
}

// Helper: check system load
void reject_busy_node() {
    const char* limit_env = std::getenv("TIKTOK_MAX_LOAD_PER_CPU");
    if (!limit_env) return;

    double limit;
    try {
        limit = std::stod(limit_env);
    } catch (...) {
        return;
    }

    if (limit <= 0.0) return;

    // Get CPU count (fallback to 1 if not available)
    unsigned cpu_count = std::thread::hardware_concurrency();
    if (cpu_count == 0) cpu_count = 1;

    // Get load average (POSIX only; fallback to 0.0 if not available)
    double loadavg[3];
    if (getloadavg(loadavg, 3) != -1) {
        double normalized_load = loadavg[0] / cpu_count;
        if (normalized_load > limit) {
            std::cerr << "NODE_BUSY normalizedLoad=" << std::fixed << std::setprecision(2) << normalized_load
                      << " limit=" << limit << std::endl;
            std::exit(75);
        }
    }
}

// Simulate Playwright-based stream URL extraction (C++ cannot use Node.js/Playwright directly)
// This is a placeholder implementation that mimics the behavior using a mock approach.
// In a real-world scenario, you would need to integrate with a browser automation library like Playwright C++,
// or use a headless browser via HTTP (e.g., via a local service).
std::vector<std::map<std::string, std::string>> get_flv_urls(const std::string& username) {
    // Simulate network monitoring: in real code, this would use a headless browser
    // For now, return empty list to indicate no stream found (as per original logic)
    // This function should be replaced with actual browser automation logic.
    return {};
}

bool verify_live_status(const std::string& username) {
    // Construct path to tiktok-check-profile.js
    std::string checker_path = "./tiktok-check-profile.js";
    std::string cmd = "node " + checker_path + " " + username;
    auto [status, output] = execute_command(cmd);

    if (status == 0 && !output.empty()) {
        // Try to parse JSON
        if (output.find("\"isLive\":true") != std::string::npos ||
            output.find("\"isLive\": true") != std::string::npos) {
            return true;
        }
    }

    return false;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <username>" << std::endl;
        return 1;
    }

    std::string raw_username = argv[1];
    // Remove leading @ symbols
    size_t pos = 0;
    while (pos < raw_username.size() && raw_username[pos] == '@') {
        ++pos;
    }
    std::string username = raw_username.substr(pos);
    if (username.empty()) {
        std::cerr << "Username must not be empty" << std::endl;
        return 1;
    }

    reject_busy_node();

    if (!verify_live_status(username)) {
        std::map<std::string, std::string> err_obj;
        err_obj["username"] = username;
        err_obj["isLive"] = "false";
        err_obj["error"] = "User is not currently live.";
        err_obj["timestamp"] = get_iso_timestamp();
        std::cerr << json::stringify(err_obj) << std::endl;
        return 1;
    }

    // Simulate browser automation (placeholder)
    auto flv_urls = get_flv_urls(username);

    if (flv_urls.empty()) {
        std::map<std::string, std::string> err_obj;
        err_obj["username"] = username;
        err_obj["isLive"] = "false";
        err_obj["error"] = "No stream URLs found - user may not be live";
        err_obj["timestamp"] = get_iso_timestamp();
        std::cerr << json::stringify(err_obj) << std::endl;
        return 1;
    }

    // Deduplicate URLs
    std::map<std::string, std::map<std::string, std::string>> url_map;
    for (const auto& item : flv_urls) {
        const auto& url = item.at("url");
        url_map[url] = item;
    }

    std::vector<std::map<std::string, std::string>> unique_urls;
    for (const auto& [url, item] : url_map) {
        unique_urls.push_back(item);
    }

    // Sort by quality
    auto get_quality = [](const std::string& url) -> int {
        std::vector<std::pair<std::string, int>> suffix_ranks = {
            {"_origin.", 600}, {"_uhd_60.", 550}, {"_uhd.", 540},
            {"_hd_60.", 500}, {"_hd.", 450}, {"_sd.", 350}, {"_ld.", 250}
        };
        for (const auto& [suffix, rank] : suffix_ranks) {
            if (url.find(suffix) != std::string::npos) return rank;
        }
        std::regex re(R"((\d+)p)");
        std::smatch match;
        if (std::regex_search(url, match, re)) {
            try {
                return std::stoi(match[1].str());
            } catch (...) {}
        }
        return 0;
    };

    std::sort(unique_urls.begin(), unique_urls.end(),
              [&](const auto& a, const auto& b) {
                  return get_quality(a.at("url")) > get_quality(b.at("url"));
              });

    // Build output
    std::map<std::string, std::string> output;
    output["username"] = username;
    output["isLive"] = "true";
    output["streamCount"] = std::to_string(unique_urls.size());
    output["streams"] = json::stringify(unique_urls);
    output["vlcCommand"] = "vlc \"" + unique_urls[0].at("url") + "\"";
    output["timestamp"] = get_iso_timestamp();

    std::cout << json::stringify(output, "  ") << std::endl;

    return 0;
}
