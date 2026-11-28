// abstraction-provenance: {"artifact_sha256": "3436c55b0892977ed2fdf2f835678fc42321ec417759a773f73bd22a08f40198", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "cpp"}
// sync-local.sh — portiert nach cpp
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <filesystem>
#include <chrono>
#include <thread>
#include <cstdlib>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <array>
#include <sstream>
#include <iomanip>
#include <ctime>

namespace fs = std::filesystem;

// Globale Konfiguration
std::string BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx";
int INTERVAL = 20;
std::string COMPOSE_FILE = "docker-compose.dev.yml";
bool ONCE = false;

// Hilfsfunktionen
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

void log(const std::string& msg) {
    auto now = std::chrono::system_clock::now();
    auto time_t = std::chrono::system_clock::to_time_t(now);
    auto tm = *std::localtime(&time_t);
    std::ostringstream oss;
    oss << "[" << std::put_time(&tm, "%H:%M:%S") << "] " << msg;
    std::cout << oss.str() << std::endl;
}

void compose(const std::vector<std::string>& args) {
    std::string cmd = "docker compose -f " + COMPOSE_FILE;
    for (const auto& arg : args) {
        cmd += " " + arg;
    }
    int result = std::system((cmd + " >/dev/null 2>&1").c_str());
    if (result != 0) {
        log("WARNUNG: docker compose " + cmd + " fehlgeschlagen");
    }
}

bool file_in_list(const std::string& filename, const std::string& list) {
    std::istringstream iss(list);
    std::string line;
    while (std::getline(iss, line)) {
        if (line == filename) {
            return true;
        }
    }
    return false;
}

bool regex_match(const std::string& text, const std::string& pattern) {
    // Einfacher Ersatz für reguläre Ausdrücke
    if (pattern == "backend/(Dockerfile|requirements.*\\.txt)") {
        return text == "backend/Dockerfile" || 
               text.substr(0, 24) == "backend/requirements" &&
               text.substr(text.length() - 4) == ".txt";
    } else if (pattern == "(package\\.json|package-lock\\.json)") {
        return text == "package.json" || text == "package-lock.json";
    }
    return false;
}

int main(int argc, char* argv[]) {
    // Argumente parsen
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--branch" && i + 1 < argc) {
            BRANCH = argv[++i];
        } else if (arg == "--interval" && i + 1 < argc) {
            INTERVAL = std::stoi(argv[++i]);
        } else if (arg == "--once") {
            ONCE = true;
        } else {
            std::cerr << "Unbekannte Option: " << arg << std::endl;
            return 1;
        }
    }

    // In das Projektverzeichnis wechseln
    fs::path script_path(argv[0]);
    fs::path project_dir = fs::absolute(script_path).parent_path().parent_path();
    fs::current_path(project_dir);

    // Aktuellen Branch prüfen und ggf. wechseln
    std::string current_branch;
    try {
        current_branch = exec("git rev-parse --abbrev-ref HEAD");
        current_branch.erase(current_branch.find_last_not_of(" \n\r\t")+1);
    } catch (...) {
        log("Fehler beim Abrufen des aktuellen Branches");
        return 1;
    }

    if (current_branch != BRANCH) {
        log("Wechsle von '" + current_branch + "' auf '" + BRANCH + "' …");
        std::system(("git fetch origin " + BRANCH + " >/dev/null 2>&1").c_str());
        int switch_result = std::system(("git switch " + BRANCH + " 2>/dev/null").c_str());
        if (switch_result != 0) {
            std::system(("git switch -c " + BRANCH + " --track origin/" + BRANCH + " >/dev/null 2>&1").c_str());
        }
    }

    log("Sync aktiv: origin/" + BRANCH + " -> " + fs::current_path().string() + 
        " (Intervall " + std::to_string(INTERVAL) + "s, Compose: " + COMPOSE_FILE + ")");

    // Hauptschleife
    while (true) {
        int fetch_result = std::system(("git fetch origin " + BRANCH + " --quiet 2>/dev/null").c_str());
        if (fetch_result != 0) {
            log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " + std::to_string(INTERVAL) + "s");
        } else {
            std::string local_rev, remote_rev;
            try {
                local_rev = exec("git rev-parse HEAD");
                local_rev.erase(local_rev.find_last_not_of(" \n\r\t")+1);
                remote_rev = exec("git rev-parse origin/" + BRANCH);
                remote_rev.erase(remote_rev.find_last_not_of(" \n\r\t")+1);
            } catch (...) {
                log("Fehler beim Abrufen der Revisionsnummern");
                continue;
            }

            if (local_rev != remote_rev) {
                int ancestor_result = std::system(("git merge-base --is-ancestor " + 
                    local_rev + " " + remote_rev + " 2>/dev/null").c_str());
                
                if (ancestor_result != 0) {
                    log("ACHTUNG: Lokaler Stand von origin/" + BRANCH + 
                        " abgewichen — kein automatischer Merge, bitte manuell auflösen.");
                } else {
                    std::string changed_files;
                    try {
                        changed_files = exec("git diff --name-only " + local_rev + ".." + remote_rev);
                    } catch (...) {
                        log("Fehler beim Abrufen der geänderten Dateien");
                        continue;
                    }

                    // Zeilen zählen
                    int line_count = 0;
                    std::istringstream iss(changed_files);
                    std::string line;
                    while (std::getline(iss, line)) {
                        line_count++;
                    }

                    std::system(("git merge --ff-only " + remote_rev + " --quiet 2>/dev/null").c_str());
                    log("Aktualisiert " + local_rev.substr(0, 7) + " -> " + 
                        remote_rev.substr(0, 7) + " (" + std::to_string(line_count) + " Datei(en))");

                    bool needs_none = true;

                    // Prüfe Änderungen
                    std::istringstream check_iss(changed_files);
                    std::string check_line;
                    bool compose_changed = false;
                    bool backend_changed = false;
                    bool frontend_changed = false;

                    while (std::getline(check_iss, check_line)) {
                        if (check_line == COMPOSE_FILE) {
                            compose_changed = true;
                        }
                        if (regex_match(check_line, "backend/(Dockerfile|requirements.*\\.txt)")) {
                            backend_changed = true;
                        }
                        if (regex_match(check_line, "(package\\.json|package-lock\\.json)")) {
                            frontend_changed = true;
                        }
                    }

                    if (compose_changed) {
                        log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                        compose({"up", "-d"});
                        needs_none = false;
                    }
                    if (backend_changed) {
                        log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                        compose({"up", "-d", "--build", "backend"});
                        needs_none = false;
                    }
                    if (frontend_changed) {
                        log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                        compose({"restart", "frontend"});
                        needs_none = false;
                    }
                    if (needs_none) {
                        log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                    }
                }
            }
        }
        if (ONCE) break;
        std::this_thread::sleep_for(std::chrono::seconds(INTERVAL));
    }

    return 0;
}
