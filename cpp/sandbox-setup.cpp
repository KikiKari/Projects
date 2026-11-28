// abstraction-provenance: {"artifact_sha256": "ca7e59cfd4e23d8b5b9db0b6af911a89606a45f6c292d9c64d196dc98cbaed5d", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "cpp"}
// sandbox-setup.sh — portiert nach cpp
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>

namespace fs = std::filesystem;

bool SKIP_HEAVY = false;
bool APT_UPDATED = false;

void log(const std::string& message) {
    std::cout << "[sandbox-setup] " << message << std::endl;
}

std::string exec_command(const std::string& cmd, bool quiet = false) {
    std::array<char, 128> buffer;
    std::string result;
    std::unique_ptr<FILE, decltype(&pclose)> pipe(popen(cmd.c_str(), "r"), pclose);
    if (!pipe) {
        throw std::runtime_error("popen() failed!");
    }
    while (fgets(buffer.data(), buffer.size(), pipe.get()) != nullptr) {
        result += buffer.data();
        if (quiet) break;
    }
    return result;
}

bool command_exists(const std::string& cmd) {
    return system(("which " + cmd + " > /dev/null 2>&1").c_str()) == 0;
}

int apt_update() {
    if (!APT_UPDATED) {
        setenv("DEBIAN_FRONTEND", "noninteractive", 1);
        int result = system("apt-get update -qq > /dev/null 2>&1");
        if (result == 0) {
            APT_UPDATED = true;
        }
        return result;
    }
    return 0;
}

void apt_install(const std::string& pkg, const std::string& bin) {
    if (command_exists(bin)) {
        try {
            std::string version_cmd = bin + " --version 2>&1 | head -1";
            std::string version_output = exec_command(version_cmd, true);
            log(pkg + " bereits vorhanden (" + version_output + ")");
        } catch (...) {
            log(pkg + " bereits vorhanden");
        }
        return;
    }
    
    log("Installiere " + pkg + " …");
    if (apt_update() != 0) {
        log("WARNUNG: apt-get update fehlgeschlagen");
    }
    
    setenv("DEBIAN_FRONTEND", "noninteractive", 1);
    std::string cmd = "apt-get install -y -qq " + pkg + " > /dev/null 2>&1";
    int result = system(cmd.c_str());
    
    if (result != 0) {
        log("WARNUNG: " + pkg + " konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt");
    }
}

void install_chrome() {
    if (command_exists("google-chrome-stable")) {
        try {
            std::string version = exec_command("google-chrome-stable --version 2>/dev/null", true);
            log("Chrome bereits vorhanden: " + version);
        } catch (...) {
            log("Chrome bereits vorhanden");
        }
        return;
    }
    
    log("Installiere Google Chrome Stable …");
    std::string tmp_deb = "/tmp/chrome.deb";
    std::string download_cmd = "curl -fsSL -o " + tmp_deb + " https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb";
    
    int download_result = system(download_cmd.c_str());
    if (download_result == 0) {
        setenv("DEBIAN_FRONTEND", "noninteractive", 1);
        std::string install_cmd = "apt-get install -y -qq " + tmp_deb + " > /dev/null 2>&1";
        int install_result = system(install_cmd.c_str());
        
        if (install_result == 0) {
            try {
                std::string version = exec_command("google-chrome-stable --version 2>/dev/null", true);
                log("Chrome installiert: " + version);
            } catch (...) {
                log("Chrome installiert");
            }
        } else {
            log("WARNUNG: Chrome-Installation fehlgeschlagen");
        }
    } else {
        log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
    }
    
    std::remove(tmp_deb.c_str());
}

void setup_git_push() {
    if (system("git rev-parse --is-inside-work-tree > /dev/null 2>&1") == 0) {
        std::string pwd = exec_command("pwd", true);
        pwd.erase(std::remove(pwd.begin(), pwd.end(), '\n'), pwd.end());
        
        system(("git config credential.\"https://x-access-token@github.com\".helper \"!" + pwd + "/.claude/git-credential-pat.sh\"").c_str());
        system("git remote set-url --push origin \"https://x-access-token@github.com/KikiKari/Onboarding.git\"");
        log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
    }
}

void setup_docker_daemon() {
    if (command_exists("dockerd") && system("docker info > /dev/null 2>&1") != 0) {
        log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
        
        fs::create_directories("/etc/docker");
        if (!fs::exists("/etc/docker/daemon.json")) {
            std::ofstream daemon_file("/etc/docker/daemon.json");
            daemon_file << "{\"registry-mirrors\":[\"https://mirror.gcr.io\"]}";
            daemon_file.close();
        }
        
        if (fork() == 0) {
            execlp("dockerd", "dockerd", ">/tmp/dockerd.log", "2>&1", (char *)NULL);
        }
        
        for (int i = 0; i < 15; ++i) {
            if (system("docker info > /dev/null 2>&1") == 0) {
                break;
            }
            sleep(1);
        }
        
        if (system("docker info > /dev/null 2>&1") == 0) {
            log("Docker-Daemon laeuft");
        } else {
            log("WARNUNG: Docker-Daemon nicht gestartet");
        }
    }
}

int main(int argc, char* argv[]) {
    if (argc > 1 && std::string(argv[1]) == "--skip-heavy") {
        SKIP_HEAVY = true;
    }
    
    try {
        fs::path script_path(argv[0]);
        fs::path parent_dir = script_path.parent_path().parent_path();
        fs::current_path(parent_dir);
    } catch (...) {
        log("FEHLER: Konnte Arbeitsverzeichnis nicht wechseln");
        return 1;
    }
    
    log("Node-Dependencies (npm install) …");
    if (system("npm install --no-audit --no-fund > /dev/null 2>&1") != 0) {
        log("FEHLER: npm install fehlgeschlagen");
        return 1;
    }
    
    log("Python-Dependencies (backend/requirements-dev.txt) …");
    if (system("pip3 install --quiet -r backend/requirements-dev.txt > /dev/null 2>&1") != 0) {
        log("FEHLER: pip install fehlgeschlagen");
        return 1;
    }
    
    apt_install("ffmpeg", "ffmpeg");
    apt_install("imagemagick", "convert");
    
    if (!SKIP_HEAVY) {
        apt_install("gimp", "gimp");
        apt_install("blender", "blender");
    }
    
    apt_install("xvfb", "Xvfb");
    apt_install("x11-utils", "xdpyinfo");
    apt_install("libnss3-tools", "certutil");
    
    install_chrome();
    
    if (command_exists("certutil") && fs::exists("/root/.ccr/ca-bundle.crt")) {
        fs::create_directories(std::getenv("HOME") + std::string("/.pki/nssdb"));
        system("certutil -d sql:\"$HOME/.pki/nssdb\" -N --empty-password 2>/dev/null || true");
        
        if (system("certutil -d sql:\"$HOME/.pki/nssdb\" -L 2>/dev/null | grep -q ccr-proxy-ca") != 0) {
            if (system("certutil -d sql:\"$HOME/.pki/nssdb\" -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null") == 0) {
                log("Proxy-CA in Chrome-NSS-Store importiert");
            }
        }
    }
    
    if (fs::exists("node_modules") && !fs::exists("node_modules/playwright")) {
        if (command_exists("npm")) {
            if (system("npm install --no-audit --no-fund --no-save playwright > /dev/null 2>&1") == 0) {
                log("Playwright (Node) installiert");
            } else {
                log("WARNUNG: Playwright-npm-Install fehlgeschlagen");
            }
        }
    }
    
    setup_git_push();
    setup_docker_daemon();
    
    log("Fertig. Versionen:");
    try {
        std::string node_version = exec_command("node --version", true);
        std::cout << "[sandbox-setup]   node " << node_version;
        std::string python_version = exec_command("python3 --version", true);
        std::cout << "[sandbox-setup]   " << python_version;
        
        if (command_exists("ffmpeg")) {
            std::string ffmpeg_version = exec_command("ffmpeg -version 2>/dev/null | head -1", true);
            std::cout << "[sandbox-setup]   " << ffmpeg_version;
        }
        if (command_exists("convert")) {
            std::string convert_version = exec_command("convert -version 2>/dev/null | head -1", true);
            std::cout << "[sandbox-setup]   " << convert_version;
        }
        if (command_exists("gimp") && !SKIP_HEAVY) {
            std::string gimp_version = exec_command("gimp --version 2>/dev/null | head -1", true);
            std::cout << "[sandbox-setup]   " << gimp_version;
        }
        if (command_exists("blender") && !SKIP_HEAVY) {
            std::string blender_version = exec_command("blender --version 2>/dev/null | head -1", true);
            std::cout << "[sandbox-setup]   " << blender_version;
        }
    } catch (...) {
        // Ignore version output errors
    }
    
    return 0;
}
