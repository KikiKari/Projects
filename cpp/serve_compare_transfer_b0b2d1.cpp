// abstraction-provenance: {"artifact_sha256": "369dde28c1b3aeb1cd6664c064693457050a96d79e5f6ea807ae4de3386d4619", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "cpp"}
// serve_compare_transfer.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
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
const std::string HOST_IP = "89.58.15.220";
const std::string PORT = "80";

// Funktion zum Ausführen eines Kommandos und Rückgabe der Ausgabe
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

// Funktion zum Holen des eigenen Pfads
std::string getSelfPath() {
    char buf[1024];
    ssize_t len = readlink("/proc/self/exe", buf, sizeof(buf)-1);
    if (len != -1) {
        buf[len] = '\0';
        return std::string(buf);
    }
    return "";
}

int main() {
    // Hole den Pfad des aktuellen Programms
    std::string self_path = getSelfPath();

    // Sammle alle Dateien im Compare-Verzeichnis (außer dem Skript selbst)
    std::vector<std::string> files;
    for (const auto & entry : fs::directory_iterator(COMPARE_DIR)) {
        if (fs::is_regular_file(entry) && entry.path() != self_path) {
            files.push_back(entry.path());
        }
    }

    // Sortiere die Dateien
    std::sort(files.begin(), files.end());

    if (files.empty()) {
        std::cout << "Keine Dateien in " << COMPARE_DIR << " gefunden." << std::endl;
        return 1;
    }

    std::cout << std::endl;
    std::cout << "Bereitgestellte Dateien aus " << COMPARE_DIR << ":" << std::endl;
    for (const auto& src : files) {
        std::cout << "- " << fs::path(src).filename() << std::endl;
    }

    std::cout << std::endl;
    std::cout << "Copy/Paste auf anderem Gateway (Download nach " << TRANSFER_DIR << "):" << std::endl;
    for (const auto& src : files) {
        std::string file = fs::path(src).filename();
        std::cout << "curl -fL --retry 3 --connect-timeout 10 -o " 
                  << TRANSFER_DIR << "/" << file 
                  << " http://" << HOST_IP << ":" << PORT << "/" << file << std::endl;
    }

    std::cout << std::endl;
    std::cout << "Server auf Port " << PORT << " aktiv. Beenden mit STRG+C." << std::endl;
    std::cout << std::endl;

    // Wechsle ins Compare-Verzeichnis und starte den HTTP-Server
    if (chdir(COMPARE_DIR.c_str()) != 0) {
        std::cerr << "Konnte nicht ins Verzeichnis " << COMPARE_DIR << " wechseln." << std::endl;
        return 1;
    }

    // Starte den Python HTTP-Server
    execl("/usr/bin/python3", "python3", "-m", "http.server", PORT.c_str(), "--bind", "0.0.0.0", nullptr);

    // Falls execl fehlschlägt
    std::cerr << "Fehler beim Starten des HTTP-Servers." << std::endl;
    return 1;
}
