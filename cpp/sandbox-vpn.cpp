// abstraction-provenance: {"artifact_sha256": "c46e4f2411c8b3a82763f3eee8469831870d04e73aac51f3d8a63c0c38399a25", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "cpp"}
// sandbox-vpn.sh — portiert nach cpp
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <cstdlib>
#include <cstdio>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <filesystem>

namespace fs = std::filesystem;

void log(const std::string& message) {
    std::cout << "[sandbox-vpn] " << message << std::endl;
}

std::string readAuthKey() {
    if (!fs::exists(".env")) {
        return "";
    }
    
    std::ifstream envFile(".env");
    std::string line;
    std::string key;
    
    while (std::getline(envFile, line)) {
        if (line.find("TAILSCALE_AUTH_KEY=\"") != std::string::npos) {
            size_t start = line.find("\"") + 1;
            size_t end = line.rfind("\"");
            if (start != std::string::npos && end != std::string::npos && end > start) {
                key = line.substr(start, end - start);
                break;
            }
        }
    }
    
    return key;
}

bool commandExists(const std::string& cmd) {
    std::string command = "command -v " + cmd + " >/dev/null 2>&1";
    return std::system((command).c_str()) == 0;
}

bool installTailscale() {
    log("installiere Tailscale …");
    std::string installCmd = "curl -fsSL https://tailscale.com/install.sh | sh >/dev/null 2>&1";
    int result = std::system(installCmd.c_str());
    if (result != 0) {
        log("WARNUNG: Tailscale-Install fehlgeschlagen");
        return false;
    }
    return true;
}

bool isTailscaleRunning() {
    return std::system("tailscale status >/dev/null 2>&1") == 0;
}

bool containsClaudeSandbox() {
    std::string cmd = "tailscale status 2>/dev/null | grep -q claude-sandbox";
    return std::system(cmd.c_str()) == 0;
}

std::string getTailscaleIP() {
    FILE* pipe = popen("tailscale ip -4 2>/dev/null | head -1", "r");
    if (!pipe) return "?";
    
    char buffer[128];
    std::string result;
    if (fgets(buffer, sizeof buffer, pipe) != nullptr) {
        result = buffer;
        // Entferne Newline
        if (!result.empty() && result.back() == '\n') {
            result.pop_back();
        }
    }
    pclose(pipe);
    return result.empty() ? "?" : result;
}

int main() {
    // Change to parent directory
    fs::current_path(fs::path(".."));
    
    // Auth-Key aus .env lesen
    std::string key = readAuthKey();
    if (key.empty()) {
        log("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN");
        return 0;
    }
    
    // Tailscale installieren, falls nicht vorhanden
    if (!commandExists("tailscale")) {
        if (!installTailscale()) {
            return 0;
        }
    }
    
    // tailscaled im userspace-Modus starten
    if (!isTailscaleRunning()) {
        log("starte tailscaled (userspace, SOCKS5 localhost:1055) …");
        
        // Erstelle Verzeichnis
        fs::create_directories("/var/lib/tailscale");
        
        // Starte tailscaled im Hintergrund
        pid_t pid = fork();
        if (pid == 0) {
            // Kind-Prozess
            freopen("/tmp/tailscaled.log", "w", stdout);
            freopen("/tmp/tailscaled.log", "w", stderr);
            
            const char* args[] = {
                "tailscaled",
                "--tun=userspace-networking",
                "--socks5-server=localhost:1055",
                "--outbound-http-proxy-listen=localhost:1056",
                "--statedir=/var/lib/tailscale",
                nullptr
            };
            
            execvp("tailscaled", const_cast<char**>(args));
            exit(1);
        } else if (pid > 0) {
            // Eltern-Prozess
            sleep(4);
        } else {
            log("Fehler beim Starten von tailscaled");
            return 1;
        }
    }
    
    // Ins Tailnet, mit Tailscale-SSH aktiviert
    if (!containsClaudeSandbox()) {
        log("tailscale up (hostname=claude-sandbox, --ssh) …");
        std::string cmd = "tailscale up --authkey=\"" + key + "\" --hostname=claude-sandbox --ssh --accept-routes >/dev/null 2>&1";
        int result = std::system(cmd.c_str());
        if (result != 0) {
            log("WARNUNG: tailscale up fehlgeschlagen");
        }
    } else {
        std::system("tailscale set --ssh >/dev/null 2>&1");
    }
    
    if (isTailscaleRunning()) {
        std::string ip = getTailscaleIP();
        log("im Tailnet: claude-sandbox " + ip + " · SSH aktiv · SOCKS5 localhost:1055");
    }
    
    return 0;
}
