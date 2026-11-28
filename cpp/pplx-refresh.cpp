// abstraction-provenance: {"artifact_sha256": "5ea95eca7023aad1d18c7c8d622210a8155ee55ceb41c748c74be450f1ea6ea0", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "cpp"}
// pplx-refresh.sh — portiert nach cpp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>
#include <unistd.h>
#include <sys/stat.h>
#include <chrono>
#include <thread>
#include <sstream>
#include <iomanip>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Refresh the codespace Perplexity session from a locally-exported cookie.
//
// Usage:
//   ./pplx-refresh [cookie-file]
//
// cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
// __Secure-next-auth.session-token value (raw), or the whole Cookie header,
// or a JSON cookie export, into that file first.
//
// Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
//        -> trigger reinit -> verify authenticated.

std::string getEnvOrDefault(const std::string& var, const std::string& def) {
    const char* val = std::getenv(var.c_str());
    return val ? val : def;
}

bool fileExists(const std::string& path) {
    struct stat buffer;
    return (stat(path.c_str(), &buffer) == 0);
}

std::string execCommand(const std::string& cmd) {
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

std::string trim(const std::string& str) {
    size_t first = str.find_first_not_of(' ');
    if (first == std::string::npos) return "";
    size_t last = str.find_last_not_of(' ');
    return str.substr(first, (last - first + 1));
}

int main(int argc, char* argv[]) {
    try {
        // Set up paths and variables
        std::string here = fs::current_path().string();
        std::string cfg = getEnvOrDefault("PERPLEXITY_CONFIG_DIR", std::getenv("HOME") + std::string("/.perplexity-mcp"));
        std::string profile = getEnvOrDefault("PERPLEXITY_PROFILE", "codespace");
        std::string cookie_file = (argc > 1) ? argv[1] : (std::string(std::getenv("HOME")) + "/pplx-cookies.txt");

        if (!fileExists(cookie_file) || fs::file_size(cookie_file) == 0) {
            std::cerr << "✗ Cookie file empty/missing: " << cookie_file << std::endl;
            std::cerr << "  Export __Secure-next-auth.session-token from your local browser" << std::endl;
            std::cerr << "  (DevTools → Application → Cookies → www.perplexity.ai) into that file." << std::endl;
            return 1;
        }

        // 1. ensure the extension daemon has a usable browser (idempotent)
        std::string setup_script = here + "/pplx-setup.sh";
        if (fileExists(setup_script)) {
            int ret = system((setup_script).c_str());
            if (ret != 0) {
                std::cerr << "✗ Failed to run setup script" << std::endl;
                return 1;
            }
        }

        // 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
        std::string lock = cfg + "/daemon.lock";
        if (!fileExists(lock)) {
            std::cerr << "✗ no daemon.lock at " << lock << " — is the extension running?" << std::endl;
            return 1;
        }

        std::ifstream lockFile(lock);
        json lockData;
        lockFile >> lockData;
        int pid = lockData["pid"];

        // Check if process exists
        std::string psCmd = "ps -p " + std::to_string(pid) + " -o pid= 2>/dev/null";
        std::string psResult = execCommand(psCmd);
        if (trim(psResult) != std::to_string(pid)) {
            std::cerr << "✗ daemon pid " << pid << " not running" << std::endl;
            return 1;
        }

        // Read passphrase from environment
        std::string environPath = "/proc/" + std::to_string(pid) + "/environ";
        std::ifstream environFile(environPath, std::ios::binary);
        if (!environFile.is_open()) {
            std::cerr << "✗ Cannot access daemon environment" << std::endl;
            return 1;
        }

        std::stringstream ss;
        ss << environFile.rdbuf();
        std::string environContent = ss.str();

        std::string pass;
        size_t pos = 0;
        while ((pos = environContent.find("PERPLEXITY_VAULT_PASSPHRASE=", pos)) != std::string::npos) {
            size_t start = pos + 28; // Length of "PERPLEXITY_VAULT_PASSPHRASE="
            size_t end = environContent.find('\0', start);
            if (end != std::string::npos) {
                pass = environContent.substr(start, end - start);
                break;
            }
            pos++;
        }

        if (pass.empty()) {
            std::cerr << "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env" << std::endl;
            return 1;
        }

        // 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
        std::string homeDir = std::getenv("HOME");
        std::string npxPath = homeDir + "/.npm/_npx";
        std::string dist;

        if (fs::exists(npxPath)) {
            for (const auto& entry : fs::recursive_directory_iterator(npxPath)) {
                if (entry.path().string().find("perplexity-user-mcp/dist") != std::string::npos && fs::is_directory(entry.path())) {
                    dist = entry.path().string();
                    break;
                }
            }
        }

        if (dist.empty()) {
            system("npx -y perplexity-user-mcp --version >/dev/null 2>&1 || true");
            
            if (fs::exists(npxPath)) {
                for (const auto& entry : fs::recursive_directory_iterator(npxPath)) {
                    if (entry.path().string().find("perplexity-user-mcp/dist") != std::string::npos && fs::is_directory(entry.path())) {
                        dist = entry.path().string();
                        break;
                    }
                }
            }
        }

        // 4. inject
        std::string injectScript = here + "/pplx-inject.mjs";
        std::string cmd = "PERPLEXITY_VAULT_PASSPHRASE=\"" + pass + "\" ";
        cmd += "PERPLEXITY_CONFIG_DIR=\"" + cfg + "\" ";
        cmd += "PERPLEXITY_PROFILE=\"" + profile + "\" ";
        cmd += "PPLX_DIST=\"" + dist + "\" ";
        cmd += "node \"" + injectScript + "\" \"" + cookie_file + "\"";

        int ret = system(cmd.c_str());
        if (ret != 0) {
            std::cerr << "✗ Injection failed" << std::endl;
            return 1;
        }

        // 5. trigger daemon reinit
        std::string reinitFile = cfg + "/profiles/" + profile + "/.reinit";
        std::ofstream reinit(reinitFile);
        auto now = std::chrono::duration_cast<std::chrono::seconds>(
            std::chrono::system_clock::now().time_since_epoch()).count();
        reinit << now << std::endl;
        reinit.close();

        std::cout << "→ reinit triggered, waiting for daemon..." << std::endl;

        // 6. verify
        std::string statFile = cfg + "/profiles/" + profile + "/daemon-status.json";
        for (int i = 1; i <= 20; i++) {
            std::this_thread::sleep_for(std::chrono::milliseconds(1500));
            
            if (fileExists(statFile)) {
                std::ifstream statStream(statFile);
                if (statStream.is_open()) {
                    json statData;
                    statStream >> statData;
                    
                    bool auth = false;
                    std::string tier = "unknown";
                    
                    if (statData.contains("authenticated")) {
                        auth = statData["authenticated"].get<bool>();
                    }
                    
                    if (statData.contains("tier")) {
                        tier = statData["tier"].get<std::string>();
                    }
                    
                    if (auth) {
                        std::cout << "✅ authenticated — tier: " << tier << std::endl;
                        return 0;
                    }
                }
            }
        }

        std::cerr << "⚠️  not authenticated yet. Check: tail -20 " << cfg << "/daemon.log" << std::endl;
        return 1;
        
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
}
