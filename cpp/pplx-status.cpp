// abstraction-provenance: {"artifact_sha256": "c3e28fe88c422baaf60e9b66ab38128eed02902a11737e927527a6428b463be2", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "cpp"}
// pplx-status.sh — portiert nach cpp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <cstdlib>
#include <cstring>
#include <unistd.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <sstream>
#include <vector>

// Helper function to check if file exists
bool file_exists(const std::string& path) {
    struct stat buffer;
    return (stat(path.c_str(), &buffer) == 0);
}

// Helper function to execute a command and capture output
std::string exec_command(const std::string& cmd) {
    FILE* pipe = popen(cmd.c_str(), "r");
    if (!pipe) return "";
    
    char buffer[128];
    std::string result;
    while (fgets(buffer, sizeof(buffer), pipe) != nullptr) {
        result += buffer;
    }
    pclose(pipe);
    return result;
}

// Helper function to read last N lines from a file
std::vector<std::string> tail_file(const std::string& filename, int num_lines) {
    std::vector<std::string> lines;
    
    // Use tail command for simplicity
    std::string cmd = "tail -" + std::to_string(num_lines) + " " + filename + " 2>/dev/null";
    std::string output = exec_command(cmd);
    
    // Split output into lines
    std::istringstream iss(output);
    std::string line;
    while (std::getline(iss, line)) {
        if (!line.empty()) {
            lines.push_back(line);
        }
    }
    
    return lines;
}

int main() {
    // Quick status of the codespace Perplexity daemon session.
    
    // Get environment variables or defaults
    const char* cfg_env = std::getenv("PERPLEXITY_CONFIG_DIR");
    std::string CFG = cfg_env ? cfg_env : (std::string(getenv("HOME")) + "/.perplexity-mcp");
    
    const char* profile_env = std::getenv("PERPLEXITY_PROFILE");
    std::string PROFILE = profile_env ? profile_env : "codespace";
    
    std::string STAT = CFG + "/profiles/" + PROFILE + "/daemon-status.json";
    
    if (file_exists(STAT)) {
        // Use jq or python to pretty print JSON if available
        if (system("which jq >/dev/null 2>&1") == 0) {
            std::string cmd = "jq . " + STAT;
            system(cmd.c_str());
        } else if (system("which python3 >/dev/null 2>&1") == 0) {
            std::string cmd = "python3 -m json.tool " + STAT;
            system(cmd.c_str());
        } else {
            // Fallback: just print the file content
            std::ifstream file(STAT);
            std::string line;
            while (std::getline(file, line)) {
                std::cout << line << std::endl;
            }
        }
    } else {
        std::cout << "no daemon-status.json at " << STAT << std::endl;
    }
    
    std::cout << "--- recent auth lines ---" << std::endl;
    
    std::string log_file = CFG + "/daemon.log";
    
    // Check if log file exists
    if (file_exists(log_file)) {
        // Use grep to find matching lines
        std::string cmd = "grep -iE 'Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in' " + 
                          log_file + " 2>/dev/null";
        
        std::string grep_output = exec_command(cmd);
        
        if (!grep_output.empty()) {
            // Split into lines
            std::vector<std::string> matches;
            std::istringstream iss(grep_output);
            std::string line;
            while (std::getline(iss, line)) {
                if (!line.empty()) {
                    matches.push_back(line);
                }
            }
            
            // Print last 6 lines
            int start = (matches.size() > 6) ? matches.size() - 6 : 0;
            for (size_t i = start; i < matches.size(); ++i) {
                std::cout << matches[i] << std::endl;
            }
        }
    }
    
    return 0;
}
