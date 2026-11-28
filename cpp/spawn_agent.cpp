// abstraction-provenance: {"artifact_sha256": "404c6cf0547ce31d5a55bfe60ca9ad1eaa2d7fa692ba1e953d9f152f414658c0", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "cpp"}
// spawn_agent.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <fstream>
#include <sstream>
#include <filesystem>
#include <stdexcept>
#include <map>
#include <set>
#include <algorithm>
#include <cstdlib>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Globale Konstante für Modelle
std::vector<std::string> MODELS;

class SubAgentSpawner {
public:
    static std::map<std::string, std::string> getSpawnConfig(
        const std::string& task,
        const std::string& label = "",
        const std::string& model = "",
        const std::string& thinking = "",
        int timeout = 0,
        bool thread = false,
        const std::string& mode = "run"
    ) {
        std::map<std::string, std::string> config;
        config["task"] = task;
        
        if (!label.empty()) {
            config["label"] = label;
        }
        
        // Prüfe ob Modell gültig ist
        if (!model.empty()) {
            if (std::find(MODELS.begin(), MODELS.end(), model) != MODELS.end()) {
                config["model"] = model;
            }
        }
        
        if (!thinking.empty()) {
            config["thinking"] = thinking;
        }
        
        if (timeout > 0) {
            config["runTimeoutSeconds"] = std::to_string(timeout);
        }
        
        if (thread) {
            config["thread"] = "true";
            if (mode == "run") {
                config["mode"] = "session"; // thread benötigt session mode
            } else {
                config["mode"] = mode;
            }
        } else {
            config["mode"] = mode;
        }
        
        return config;
    }
    
    static void printSpawnCommand(const std::map<std::string, std::string>& config) {
        std::cout << "\n🛠️  Tool-Aufruf:\n";
        std::cout << "==================================================\n";
        std::cout << "sessions_spawn(\n";
        for (const auto& pair : config) {
            std::cout << "    " << pair.first << "=\"";
            // Entferne Anführungszeichen falls vorhanden
            std::string value = pair.second;
            size_t pos;
            while ((pos = value.find("\"")) != std::string::npos) {
                value.replace(pos, 1, "\\\"");
            }
            std::cout << value << "\"\n";
        }
        std::cout << ")\n";
        std::cout << "==================================================\n";
    }
    
    static void printSlashCommand(const std::map<std::string, std::string>& config) {
        std::string task = "";
        std::string label = "agent";
        std::string model = "";
        
        auto it = config.find("task");
        if (it != config.end()) task = it->second;
        
        it = config.find("label");
        if (it != config.end()) label = it->second;
        
        it = config.find("model");
        if (it != config.end()) model = it->second;
        
        std::string cmd = "/subagents spawn " + label + " \"" + task + "\"";
        if (!model.empty()) {
            cmd += " --model " + model;
        }
        
        it = config.find("thinking");
        if (it != config.end() && !it->second.empty()) {
            cmd += " --thinking " + it->second;
        }
        
        std::cout << "\n💬 Slash Command:\n";
        std::cout << "==================================================\n";
        std::cout << cmd << "\n";
        std::cout << "==================================================\n";
    }
};

std::vector<std::string> loadModels() {
    const char* configEnv = std::getenv("OPENCLAW_CONFIG");
    std::string configPath = configEnv ? configEnv : "/home/openclaw/.openclaw/openclaw.json";
    
    try {
        std::ifstream file(configPath);
        if (!file.is_open()) {
            throw std::runtime_error("Cannot open config file: " + configPath);
        }
        
        json config;
        file >> config;
        
        auto modelConfig = config.at("agents").at("defaults").at("model");
        std::vector<std::string> candidates;
        
        // Füge primary hinzu
        candidates.push_back(modelConfig.at("primary"));
        
        // Füge fallbacks hinzu
        for (const auto& fallback : modelConfig.at("fallbacks")) {
            candidates.push_back(fallback);
        }
        
        std::set<std::string> uniqueModels;
        std::vector<std::string> models;
        
        for (const auto& model : candidates) {
            if (!model.empty() && model.find("anthropic/") != 0) {
                if (uniqueModels.find(model) == uniqueModels.end()) {
                    uniqueModels.insert(model);
                    models.push_back(model);
                }
            }
        }
        
        if (models.empty()) {
            throw std::runtime_error("Keine allgemein verfügbaren Modelle in " + configPath);
        }
        
        return models;
    } catch (const std::exception& e) {
        throw std::runtime_error("Modellkonfiguration kann nicht geladen werden: " + configPath + ": " + e.what());
    }
}

void printUsage(const std::string& programName) {
    std::cout << "Sub-Agent Spawn Helper\n\n";
    std::cout << "Usage: " << programName << " -t TASK [OPTIONS]\n\n";
    std::cout << "Options:\n";
    std::cout << "  -h, --help              Zeige diese Hilfe\n";
    std::cout << "  --task TASK, -t TASK    Aufgabenbeschreibung\n";
    std::cout << "  --label LABEL, -l LABEL\n";
    std::cout << "                          Optionaler Label\n";
    std::cout << "  --model MODEL, -m MODEL\n";
    std::cout << "                          KI-Modell\n";
    std::cout << "  --thinking {low,medium,high}\n";
    std::cout << "                          Thinking Level\n";
    std::cout << "  --timeout TIMEOUT       Timeout in Sekunden (default: 900)\n";
    std::cout << "  --thread                Thread-Binding aktivieren\n";
    std::cout << "  --mode {run,session}     Run mode (default: run)\n";
    std::cout << "  --output {tool,slash,json}, -o {tool,slash,json}\n";
    std::cout << "                          Output format (default: tool)\n\n";
    std::cout << "Beispiele:\n";
    std::cout << "  " << programName << " -t \"Analyze logs\" \n";
    std::cout << "  " << programName << " -t \"Code review\" -m openai/gpt-5.6-sol --timeout 1800\n";
    std::cout << "  " << programName << " -t \"Batch process\" -l \"batch-worker\" --thread\n";
}

int main(int argc, char* argv[]) {
    try {
        MODELS = loadModels();
    } catch (const std::exception& e) {
        std::cerr << "Fehler beim Laden der Modelle: " << e.what() << std::endl;
        return 1;
    }
    
    std::string task;
    std::string label;
    std::string model;
    std::string thinking;
    int timeout = 900;
    bool thread = false;
    std::string mode = "run";
    std::string output = "tool";
    
    // Argumente parsen
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        
        if (arg == "-h" || arg == "--help") {
            printUsage(argv[0]);
            return 0;
        } else if (arg == "--task" || arg == "-t") {
            if (i + 1 < argc) {
                task = argv[++i];
            } else {
                std::cerr << "Fehler: --task/-t benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--label" || arg == "-l") {
            if (i + 1 < argc) {
                label = argv[++i];
            } else {
                std::cerr << "Fehler: --label/-l benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--model" || arg == "-m") {
            if (i + 1 < argc) {
                model = argv[++i];
                // Prüfe ob Modell gültig ist
                if (std::find(MODELS.begin(), MODELS.end(), model) == MODELS.end()) {
                    std::cerr << "Ungültiges Modell: " << model << "\nVerfügbare Modelle:\n";
                    for (const auto& m : MODELS) {
                        std::cerr << "  " << m << "\n";
                    }
                    return 1;
                }
            } else {
                std::cerr << "Fehler: --model/-m benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--thinking") {
            if (i + 1 < argc) {
                thinking = argv[++i];
                if (thinking != "low" && thinking != "medium" && thinking != "high") {
                    std::cerr << "Fehler: --thinking muss eines von {low, medium, high} sein\n";
                    return 1;
                }
            } else {
                std::cerr << "Fehler: --thinking benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--timeout") {
            if (i + 1 < argc) {
                try {
                    timeout = std::stoi(argv[++i]);
                } catch (...) {
                    std::cerr << "Fehler: --timeout muss eine Zahl sein\n";
                    return 1;
                }
            } else {
                std::cerr << "Fehler: --timeout benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--thread") {
            thread = true;
        } else if (arg == "--mode") {
            if (i + 1 < argc) {
                mode = argv[++i];
                if (mode != "run" && mode != "session") {
                    std::cerr << "Fehler: --mode muss eines von {run, session} sein\n";
                    return 1;
                }
            } else {
                std::cerr << "Fehler: --mode benötigt einen Wert\n";
                return 1;
            }
        } else if (arg == "--output" || arg == "-o") {
            if (i + 1 < argc) {
                output = argv[++i];
                if (output != "tool" && output != "slash" && output != "json") {
                    std::cerr << "Fehler: --output/-o muss eines von {tool, slash, json} sein\n";
                    return 1;
                }
            } else {
                std::cerr << "Fehler: --output/-o benötigt einen Wert\n";
                return 1;
            }
        } else {
            std::cerr << "Unbekanntes Argument: " << arg << "\n";
            printUsage(argv[0]);
            return 1;
        }
    }
    
    if (task.empty()) {
        std::cerr << "Fehler: --task/-t ist erforderlich\n";
        printUsage(argv[0]);
        return 1;
    }
    
    auto config = SubAgentSpawner::getSpawnConfig(task, label, model, thinking, timeout, thread, mode);
    
    std::cout << "✅ Sub-Agent Konfiguration:\n";
    
    // Konvertiere map zu JSON-ähnlichem Format für Ausgabe
    std::cout << "{\n";
    bool first = true;
    for (const auto& pair : config) {
        if (!first) std::cout << ",\n";
        std::cout << "  \"" << pair.first << "\": \"" << pair.second << "\"";
        first = false;
    }
    std::cout << "\n}\n";
    
    if (output == "tool") {
        SubAgentSpawner::printSpawnCommand(config);
    } else if (output == "slash") {
        SubAgentSpawner::printSlashCommand(config);
    } else if (output == "json") {
        std::cout << "\n📄 JSON:\n";
        
        // Erstelle JSON-String
        json j;
        for (const auto& pair : config) {
            j[pair.first] = pair.second;
        }
        std::cout << j.dump(2) << "\n";
        
        // Speichere als Datei
        std::string fileName = "subagent_" + (label.empty() ? "spawn" : label) + ".json";
        fs::path outputPath = fs::temp_directory_path() / fileName;
        
        std::ofstream outFile(outputPath);
        if (outFile.is_open()) {
            outFile << j.dump(2);
            outFile.close();
            std::cout << "💾 Gespeichert: " << outputPath << "\n";
        } else {
            std::cerr << "Fehler beim Speichern der Datei: " << outputPath << "\n";
        }
    }
    
    return 0;
}
