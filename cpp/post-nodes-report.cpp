// abstraction-provenance: {"artifact_sha256": "d1595a237befa44f9621b5690366d09143b1e92c46b76bdec16a4c16889c6ec5", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "cpp"}
// post-nodes-report.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <chrono>
#include <sstream>
#include <filesystem>
#include <cstdlib>

namespace fs = std::filesystem;

// Pfade
const std::string DASHBOARD_PATH = fs::current_path().parent_path().string() + "/dashboards/nodes-overview.md";
const std::string REPORT_LOG = fs::current_path().parent_path().string() + "/logs/nodes-report.log";

// Farbcodes
struct Color {
    static const std::string green;
    static const std::string yellow;
    static const std::string red;
    static const std::string reset;
};

const std::string Color::green = "\033[32m";
const std::string Color::yellow = "\033[33m";
const std::string Color::red = "\033[31m";
const std::string Color::reset = "\033[0m";

std::string readFile(const std::string& filepath) {
    std::ifstream file(filepath);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + filepath);
    }
    
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

void writeFile(const std::string& filepath, const std::string& content) {
    std::ofstream file(filepath, std::ios::app);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file for writing: " + filepath);
    }
    file << content;
}

std::string escapeSingleQuotes(const std::string& str) {
    std::string result;
    for (char c : str) {
        if (c == '\'') {
            result += "'\"'\"'";
        } else {
            result += c;
        }
    }
    return result;
}

std::string getCurrentTimestamp() {
    auto now = std::chrono::system_clock::now();
    auto time_t = std::chrono::system_clock::to_time_t(now);
    
    std::stringstream ss;
    ss << std::put_time(std::gmtime(&time_t), "%Y-%m-%dT%H:%M:%SZ");
    return ss.str();
}

int systemExecute(const std::string& command) {
    return std::system(command.c_str());
}

void postReport() {
    std::string content;
    try {
        content = readFile(DASHBOARD_PATH);
    } catch (const std::exception& err) {
        std::cerr << Color::red << "❌ Fehler beim Lesen der Dashboard-Datei:" << Color::reset << " " << err.what() << std::endl;
        return;
    }

    // Nachricht über OpenClaw message senden
    std::string escapedContent = escapeSingleQuotes(content);
    std::string messageCmd = "openclaw message send --target=main --message '" + escapedContent + "'";

    int result = systemExecute(messageCmd);
    if (result == 0) {
        std::cout << Color::green << "✅ Report erfolgreich im 'main'-Channel gepostet." << Color::reset << std::endl;
        
        try {
            writeFile(REPORT_LOG, "[" + getCurrentTimestamp() + "] Report posted.\n");
        } catch (const std::exception& err) {
            std::cerr << Color::red << "❌ Fehler beim Schreiben ins Log:" << Color::reset << " " << err.what() << std::endl;
        }
    } else {
        std::string errorMsg = "Failed to execute command";
        std::cerr << Color::red << "❌ Fehler beim Senden der Nachricht:" << Color::reset << " " << errorMsg << std::endl;
        
        try {
            writeFile(REPORT_LOG, "[" + getCurrentTimestamp() + "] Failed to post: " + errorMsg + "\n");
        } catch (const std::exception& err) {
            std::cerr << Color::red << "❌ Fehler beim Schreiben ins Log:" << Color::reset << " " << err.what() << std::endl;
        }
    }
}

int main() {
    std::cout << Color::yellow << "📤 Sende Nodes-Übersicht in 'main'..." << Color::reset << std::endl;
    postReport();
    return 0;
}
