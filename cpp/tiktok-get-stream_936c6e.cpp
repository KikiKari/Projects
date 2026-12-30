// abstraction-provenance: {"artifact_sha256": "c34ea768af7306f92d9becbf28c802fffce500025b84c8290c7ae30872436dd1", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "cpp"}
// tiktok-get-stream.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <cstdlib>
#include <cstdio>
#include <memory>
#include <array>
#include <sstream>
#include <regex>
#include <chrono>
#include <iomanip>

std::string normalizeUsername(const std::string& input) {
    std::string username = input;
    if (username.empty()) {
        throw std::runtime_error("Username required");
    }
    if (username[0] == '@') {
        username = username.substr(1);
    }
    std::regex valid_regex(R"(^[a-zA-Z0-9._]+$)");
    if (!std::regex_match(username, valid_regex)) {
        throw std::runtime_error("Invalid username format");
    }
    return username;
}

std::string getCurrentTimestamp() {
    auto now = std::chrono::system_clock::now();
    auto time_t = std::chrono::system_clock::to_time_t(now);
    auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
        now.time_since_epoch()) % 1000;
    std::stringstream ss;
    ss << std::put_time(std::gmtime(&time_t), "%Y-%m-%dT%H:%M:%S");
    ss << '.' << std::setfill('0') << std::setw(3) << ms.count() << 'Z';
    return ss.str();
}

std::string qualityKeyFromUrl(const std::string& url) {
    std::smatch match;
    std::regex quality_regex(R"((\d+)p)");
    if (std::regex_search(url, match, quality_regex)) {
        return match[1].str() + "p";
    }
    return "unknown";
}

bool isSuccessfulStreamResponse(int status, const std::string& url) {
    return status >= 200 && status < 300 && url.find(".flv") != std::string::npos;
}

std::string executeCommand(const std::string& cmd) {
    std::array<char, 128> buffer;
    std::string result;
    std::unique_ptr<FILE, decltype(&pclose)> pipe(popen(cmd.c_str(), "r"), pclose);
    if (!pipe) {
        throw std::runtime_error("popen() failed");
    }
    while (fgets(buffer.data(), buffer.size(), pipe.get()) != nullptr) {
        result += buffer.data();
    }
    return result;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <username> [--json]" << std::endl;
        return 64;
    }

    std::string username;
    bool jsonOutput = false;
    try {
        username = normalizeUsername(argv[1]);
        for (int i = 2; i < argc; ++i) {
            if (std::string(argv[i]) == "--json") {
                jsonOutput = true;
            }
        }
    } catch (const std::exception& e) {
        std::cerr << "Usage: " << argv[0] << " <username>" << std::endl;
        std::cerr << e.what() << std::endl;
        return 64;
    }

    std::string scriptPath = "tiktok-get-stream.js";
    std::string cmd = "node " + scriptPath + " " + username;
    if (jsonOutput) {
        cmd += " --json";
    }

    try {
        std::string output = executeCommand(cmd);
        if (!output.empty()) {
            std::cout << output;
        }
        return 0;
    } catch (const std::exception& e) {
        std::string errorJson = R"({"error":true,"status":"technical_error","method":"playwright_network_basic","message":")" 
            + std::string(e.what()) + R"(","timestamp":")" + getCurrentTimestamp() + R"("})";
        std::cerr << errorJson << std::endl;
        return 2;
    }
}
