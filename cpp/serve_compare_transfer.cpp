// abstraction-provenance: {"artifact_sha256": "90b802a3729cb901691e91b4954de869a7dd7c9fdbf3d54e118f5f0ebf26cfbd", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "cpp"}
// serve_compare_transfer.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <vector>
#include <string>
#include <filesystem>
#include <algorithm>
#include <cstdlib>
#include <unistd.h>
#include <sys/wait.h>

namespace fs = std::filesystem;

const std::string COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
const std::string TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
const std::string HOST_IP = "152.53.145.65";
const std::string PORT = "80";

std::vector<fs::path> getFiles(const std::string& selfPath) {
    std::vector<fs::path> files;
    
    // Sammle alle Dateien im Verzeichnis (ohne Unterverzeichnisse)
    for (const auto& entry : fs::directory_iterator(COMPARE_DIR)) {
        if (entry.is_regular_file() && entry.path() != selfPath) {
            files.push_back(entry.path());
        }
    }
    
    // Sortiere alphabetisch
    std::sort(files.begin(), files.end());
    
    return files;
}

int main() {
    // Bestimme den Pfad dieses Programms
    char result[PATH_MAX];
    ssize_t count = readlink("/proc/self/exe", result, PATH_MAX);
    std::string selfPath = std::string(result, (count > 0) ? count : 0);
    
    // Hole Dateien
    std::vector<fs::path> files = getFiles(selfPath);
    
    if (files.empty()) {
        std::cout << "Keine Dateien in " << COMPARE_DIR << " gefunden." << std::endl;
        return 1;
    }
    
    std::cout << std::endl;
    std::cout << "Bereitgestellte Dateien aus " << COMPARE_DIR << ":" << std::endl;
    for (const auto& src : files) {
        std::cout << "- " << src.filename() << std::endl;
    }
    
    std::cout << std::endl;
    std::cout << "Copy/Paste auf anderem Gateway (Download nach " << TRANSFER_DIR << "):" << std::endl;
    for (const auto& src : files) {
        std::string file = src.filename();
        std::cout << "curl -fL --retry 3 --connect-timeout 10 -o " 
                  << TRANSFER_DIR << "/" << file 
                  << " http://" << HOST_IP << ":" << PORT << "/" << file << std::endl;
    }
    
    std::cout << std::endl;
    std::cout << "Server auf Port " << PORT << " aktiv. Beenden mit STRG+C." << std::endl;
    std::cout << std::endl;
    
    // Wechsle ins Verzeichnis und starte den HTTP-Server
    if (chdir(COMPARE_DIR.c_str()) != 0) {
        std::cerr << "Konnte nicht ins Verzeichnis " << COMPARE_DIR << " wechseln." << std::endl;
        return 1;
    }
    
    // Starte Python HTTP Server
    execl("/usr/bin/python3", "python3", "-m", "http.server", PORT.c_str(), "--bind", "0.0.0.0", nullptr);
    
    // Falls execl fehlschlägt
    std::cerr << "Konnte Python HTTP Server nicht starten." << std::endl;
    return 1;
}
