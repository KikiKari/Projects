// abstraction-provenance: {"artifact_sha256": "10e5682bea47fc18e3c7389f8d9c8f555c2478e052bda6277b97e57370583154", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "cpp"}
// sync-local.ps1 — portiert nach cpp
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <chrono>
#include <thread>
#include <filesystem>
#include <cstdlib>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <array>
#include <algorithm>
#include <regex>

namespace fs = std::filesystem;

// Konfiguration
struct Config {
    std::string branch = "claude/onboarding-persistent-sandbox-vjfmcx";
    int intervalSeconds = 20;
    std::string composeFile = "docker-compose.dev.yml";
    bool once = false;
};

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
    auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(now.time_since_epoch()) % 1000;
    
    std::cout << "[" << std::put_time(std::localtime(&time_t), "%H:%M:%S");
    std::cout << "." << std::setfill('0') << std::setw(3) << ms.count() << "] " << msg << std::endl;
}

int system_cmd(const std::string& cmd) {
    return std::system(cmd.c_str());
}

std::string trim(const std::string& str) {
    size_t first = str.find_first_not_of(' ');
    if (first == std::string::npos) return "";
    size_t last = str.find_last_not_of(' ');
    return str.substr(first, (last - first + 1));
}

std::vector<std::string> split(const std::string& str, char delimiter) {
    std::vector<std::string> tokens;
    std::string token;
    std::istringstream tokenStream(str);
    while (std::getline(tokenStream, token, delimiter)) {
        tokens.push_back(token);
    }
    return tokens;
}

void invoke_compose(const std::vector<std::string>& compose_args, const std::string& compose_file) {
    std::string cmd = "docker compose -f " + compose_file;
    for (const auto& arg : compose_args) {
        cmd += " " + arg;
    }
    
    int exit_code = system_cmd(cmd);
    if (exit_code != 0) {
        log("WARNUNG: docker compose " + cmd.substr(17) + " fehlgeschlagen (Exit " + std::to_string(exit_code) + ")");
    }
}

bool file_exists(const std::string& name) {
    std::ifstream f(name.c_str());
    return f.good();
}

// Hauptlogik
int main(int argc, char* argv[]) {
    Config config;
    
    // Parameter parsen (vereinfacht)
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "-Branch" && i + 1 < argc) {
            config.branch = argv[++i];
        } else if (arg == "-IntervalSeconds" && i + 1 < argc) {
            config.intervalSeconds = std::stoi(argv[++i]);
        } else if (arg == "-ComposeFile" && i + 1 < argc) {
            config.composeFile = argv[++i];
        } else if (arg == "-Once") {
            config.once = true;
        }
    }
    
    try {
        // Arbeitsverzeichnis setzen
        fs::path script_path(argv[0]);
        fs::path repo_root = script_path.parent_path().parent_path();
        fs::current_path(repo_root);
        
        // Log-Funktion
        auto log_msg = [](const std::string& msg) {
            auto now = std::chrono::system_clock::now();
            auto time_t = std::chrono::system_clock::to_time_t(now);
            std::cout << "[" << std::put_time(std::localtime(&time_t), "%H:%M:%S") << "] " << msg << std::endl;
        };
        
        // Sicherstellen, dass der Ziel-Branch ausgecheckt ist
        std::string current = trim(exec("git rev-parse --abbrev-ref HEAD"));
        if (current != config.branch) {
            log("Wechsle von '" + current + "' auf '" + config.branch + "' …");
            system_cmd("git fetch origin " + config.branch);
            int switch_result = system_cmd("git switch " + config.branch + " 2>/dev/null");
            if (switch_result != 0) {
                system_cmd("git switch -c " + config.branch + " --track origin/" + config.branch);
            }
            // Prüfung auf Fehler würde hier noch fehlen
        }
        
        log("Sync aktiv: origin/" + config.branch + " -> " + fs::current_path().string() + 
            " (Intervall " + std::to_string(config.intervalSeconds) + "s, Compose: " + config.composeFile + ")");
        
        while (true) {
            int fetch_result = system_cmd("git fetch origin " + config.branch + " --quiet");
            if (fetch_result != 0) {
                log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " + std::to_string(config.intervalSeconds) + "s");
            } else {
                std::string local = trim(exec("git rev-parse HEAD"));
                std::string remote = trim(exec("git rev-parse origin/" + config.branch));
                
                if (local != remote) {
                    int ancestor_result = system_cmd("git merge-base --is-ancestor " + local + " " + remote);
                    if (ancestor_result != 0) {
                        log("ACHTUNG: Lokaler Stand ist von origin/" + config.branch + " abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.");
                    } else {
                        std::string diff_output = exec("git diff --name-only " + local + ".." + remote);
                        system_cmd("git merge --ff-only " + remote + " --quiet");
                        
                        std::string local_short = local.substr(0, 7);
                        std::string remote_short = remote.substr(0, 7);
                        
                        // Zeilen zählen
                        int line_count = 0;
                        std::istringstream iss(diff_output);
                        std::string line;
                        while (std::getline(iss, line)) {
                            if (!line.empty()) line_count++;
                        }
                        
                        log("Aktualisiert " + local_short + " -> " + remote_short + " (" + std::to_string(line_count) + " Datei(en))");
                        
                        // Geänderte Dateien analysieren
                        std::vector<std::string> changed_files;
                        std::istringstream iss2(diff_output);
                        while (std::getline(iss2, line)) {
                            if (!line.empty()) changed_files.push_back(line);
                        }
                        
                        bool frontend_deps = false;
                        bool backend_image = false;
                        bool compose_changed = false;
                        
                        for (const auto& file : changed_files) {
                            if (file == "package.json" || file == "package-lock.json") {
                                frontend_deps = true;
                            }
                            if (file == config.composeFile) {
                                compose_changed = true;
                            }
                            if (file.rfind("backend/", 0) == 0) {
                                std::regex backend_pattern(R"(^backend/(Dockerfile|requirements.*\.txt)$)");
                                if (std::regex_match(file, backend_pattern)) {
                                    backend_image = true;
                                }
                            }
                        }
                        
                        if (compose_changed) {
                            log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                            invoke_compose({"up", "-d"}, config.composeFile);
                        }
                        if (backend_image) {
                            log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                            invoke_compose({"up", "-d", "--build", "backend"}, config.composeFile);
                        }
                        if (frontend_deps) {
                            log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                            invoke_compose({"restart", "frontend"}, config.composeFile);
                        }
                        if (!(compose_changed || backend_image || frontend_deps)) {
                            log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                        }
                    }
                }
            }
            
            if (config.once) break;
            
            std::this_thread::sleep_for(std::chrono::seconds(config.intervalSeconds));
        }
    } catch (const std::exception& e) {
        std::cerr << "Fehler: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
