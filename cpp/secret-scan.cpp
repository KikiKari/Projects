// abstraction-provenance: {"artifact_sha256": "06550825c85ff7cd7840d12e71efe396052228f835978ec8988107a0d264050b", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "cpp"}
// secret-scan.mjs — portiert nach cpp
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <filesystem>
#include <regex>
#include <set>
#include <vector>
#include <string>
#include <algorithm>

namespace fs = std::filesystem;

// Verzeichnisse und Dateien, die übersprungen werden sollen
const std::set<std::string> skipped = {
    "node_modules",
    ".next",
    ".git",
    ".pytest_cache",
    "__pycache__",
    "media-production/raw",
    "media-production/private"
};

// Regex-Muster für geheime Schlüssel
const std::vector<std::regex> patterns = {
    std::regex(R"(sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,})"),
    std::regex(R"((?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,})"),
    std::regex(R"(ELEVENLABS_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,})"),
    std::regex(R"(WAVESPEED_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,})")
};

std::vector<std::string> findings;

// Prüft, ob ein Pfad übersprungen werden soll
bool shouldSkip(const std::string& relativePath) {
    // Prüfe auf .env-Dateien (außer .env.example)
    if (relativePath == ".env" || 
        (relativePath.substr(0, 5) == ".env." && relativePath != ".env.example")) {
        return true;
    }

    // Prüfe, ob der Pfad in der Skip-Liste ist
    for (const auto& skipItem : skipped) {
        if (relativePath == skipItem || 
            relativePath.substr(0, skipItem.length()) == skipItem + "/" ||
            relativePath.find("/" + skipItem + "/") != std::string::npos ||
            relativePath.substr(0, skipItem.length() + 1) == skipItem + "/") {
            return true;
        }
    }

    // Prüfe, ob ein Teilpfad in der Skip-Liste ist
    size_t pos = 0;
    while ((pos = relativePath.find("/", pos)) != std::string::npos) {
        std::string part = relativePath.substr(0, pos);
        if (skipped.find(part) != skipped.end()) {
            return true;
        }
        pos++;
    }
    
    // Letzter Teil
    if (skipped.find(relativePath) != skipped.end()) {
        return true;
    }

    return false;
}

// Rekursive Funktion zum Durchlaufen des Dateisystems
void walk(const fs::path& dirPath, const std::string& relative = "") {
    if (!fs::exists(dirPath) || !fs::is_directory(dirPath)) {
        return;
    }

    for (const auto& entry : fs::directory_iterator(dirPath)) {
        std::string entryName = entry.path().filename().string();
        std::string rel = relative.empty() ? entryName : relative + "/" + entryName;

        // Überspringe bestimmte Dateien/Verzeichnisse
        if (shouldSkip(rel)) {
            continue;
        }

        if (fs::is_directory(entry.path())) {
            walk(entry.path(), rel);
        } else if (fs::is_regular_file(entry.path()) && fs::file_size(entry.path()) < 2000000) {
            // Lese Dateiinhalt
            std::ifstream file(entry.path());
            if (file.is_open()) {
                std::string content((std::istreambuf_iterator<char>(file)),
                                     std::istreambuf_iterator<char>());
                
                // Prüfe auf Muster
                for (const auto& pattern : patterns) {
                    if (std::regex_search(content, pattern)) {
                        findings.push_back(rel);
                        break; // Ein Treffer pro Datei reicht
                    }
                }
            }
        }
    }
}

int main() {
    // Startverzeichnis (aktuelles Verzeichnis)
    fs::path root = fs::current_path();

    // Durchlaufe das Verzeichnis
    walk(root);

    // Entferne Duplikate
    std::sort(findings.begin(), findings.end());
    findings.erase(std::unique(findings.begin(), findings.end()), findings.end());

    if (!findings.empty()) {
        std::cerr << "Secret-Scan fehlgeschlagen: ";
        for (size_t i = 0; i < findings.size(); ++i) {
            if (i > 0) std::cerr << ", ";
            std::cerr << findings[i];
        }
        std::cerr << std::endl;
        return 1;
    }

    std::cout << "Secret-Scan bestanden." << std::endl;
    return 0;
}
