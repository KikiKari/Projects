// abstraction-provenance: {"artifact_sha256": "d5fc29172a5aec52970cca61e8128476602cb814b0d1781d26bd720b4a38698f", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "cpp"}
// pplx-setup.sh — portiert nach cpp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>
#include <stdexcept>
#include <memory>
#include <algorithm>
#include <sstream>

namespace fs = std::filesystem;

// Helper function to execute shell command and capture output
std::string exec(const std::string& cmd) {
    std::array<char, 128> buffer;
    std::string result;
    std::unique_ptr<FILE, decltype(&pclose)> pipe(popen(cmd.c_str(), "r"), pclose);
    if (!pipe) {
        throw std::runtime_error("popen() failed!");
    }
    while (fgets(buffer.data(), buffer.size(), pipe.get()) != nullptr) {
        result += buffer.data();
    }
    return result;
}

// Helper function to check if file exists and is executable
bool is_executable(const std::string& path) {
    return fs::exists(path) && fs::is_regular_file(path) && ::access(path.c_str(), X_OK) == 0;
}

// Helper function to trim whitespace
std::string trim(const std::string& str) {
    size_t first = str.find_first_not_of(' ');
    if (first == std::string::npos) return "";
    size_t last = str.find_last_not_of(' ');
    return str.substr(first, (last - first + 1));
}

int main() {
    try {
        // Get HOME directory
        const char* home_dir = std::getenv("HOME");
        if (!home_dir) {
            std::cerr << "Error: HOME environment variable not set\n";
            return 1;
        }

        // Find the latest patchright extension directory
        std::string extension_pattern = std::string(home_dir) + "/.vscode-remote/extensions/nskha.perplexity-vscode-*";
        
        std::string command = "ls -d " + extension_pattern + "/dist/node_modules/patchright 2>/dev/null | sort -V | tail -1";
        std::string extpr_output = exec(command);
        std::string EXTPR = trim(extpr_output);
        
        if (EXTPR.empty()) {
            std::cout << "[setup] extension patchright not found — is the Perplexity extension installed?\n";
            return 0;
        }

        // Get the expected chromium path
        std::string node_cmd = "node -e \"const {chromium}=require('" + EXTPR + "');console.log(chromium.executablePath())\" 2>/dev/null";
        std::string exp_output = exec(node_cmd);
        std::string EXP = trim(exp_output);

        // Check if chromium already exists and is executable
        if (!EXP.empty() && is_executable(EXP)) {
            std::cout << "[setup] daemon browser already present: " + EXP + "\n";
            return 0;
        }

        std::cout << "[setup] installing matching chromium for the extension daemon (expected: " 
                  << (EXP.empty() ? "unknown" : EXP) << ")...\n";
        
        // Install chromium using patchright cli
        std::string install_cmd = "node \"" + EXTPR + "/cli.js\" install chromium";
        int result = std::system(install_cmd.c_str());
        
        if (result != 0) {
            std::cerr << "Error: Failed to install chromium\n";
            return 1;
        }
        
        std::cout << "[setup] done.\n";
        
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
