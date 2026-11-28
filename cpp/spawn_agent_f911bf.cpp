// abstraction-provenance: {"artifact_sha256": "584206021028a70865f7f1400c12c88a5dfaa7670d965ce890b83fd9e5ea58ac", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "cpp"}
// spawn_agent.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <fstream>
#include <sstream>
#include <filesystem>
#include <stdexcept>
#include <nlohmann/json.hpp>

using json = nlohmann::json;
namespace fs = std::filesystem;

const fs::path WORKSPACE = "/home/openclaw/.openclaw/workspace";

// Simulierte ModelConfigError und configured_models
class ModelConfigError : public std::runtime_error {
public:
    explicit ModelConfigError(const std::string& msg) : std::runtime_error(msg) {}
};

std::set<std::string> configured_models() {
    // In einer echten Implementierung würden die Modelle aus der Konfiguration geladen
    return {"openrouter/anthropic/claude-haiku-4.5", "openai/gpt-4", "mistral/mistral-large"};
}

class SubAgentSpawner {
public:
    static json get_spawn_config(
        const std::string& task,
        const std::string& label = "",
        const std::string& model = "",
        const std::string& thinking = "",
        int timeout = 0,
        bool thread = false,
        const std::string& mode = "run"
    ) {
        json config;
        config["task"] = task;
        
        if (!label.empty()) {
            config["label"] = label;
        }
        
        auto models = configured_models();
        if (!model.empty() && models.find(model) != models.end()) {
            config["model"] = model;
        }
        
        if (!thinking.empty()) {
            config["thinking"] = thinking;
        }
        
        if (timeout > 0) {
            config["runTimeoutSeconds"] = timeout;
        }
        
        if (thread) {
            config["thread"] = true;
            if (mode == "run") {
                config["mode"] = "session"; // thread requires session mode
            }
        } else {
            config["mode"] = mode;
        }
        
        return config;
    }
    
    static void print_spawn_command(const json& config) {
        std::cout << "\n🛠️  Tool-Aufruf:" << std::endl;
        std::cout << "==================================================" << std::endl;
        std::cout << "sessions_spawn(" << std::endl;
        
        for (auto it = config.begin(); it != config.end(); ++it) {
            if (it.value().is_string()) {
                std::cout << "    " << it.key() << "=\"" << it.value().get<std::string>() << "\"" << std::endl;
            } else {
                std::cout << "    " << it.key() << "=" << it.value().dump() << std::endl;
            }
        }
        
        std::cout << ")" << std::endl;
        std::cout << "==================================================" << std::endl;
    }
    
    static void print_slash_command(const json& config) {
        std::string task = config.contains("task") ? config["task"].get<std::string>() : "";
        std::string label = config.contains("label") ? config["label"].get<std::string>() : "agent";
        std::string model = config.contains("model") ? config["model"].get<std::string>() : "";
        
        std::string cmd = "/subagents spawn " + label + " \"" + task + "\"";
        
        if (!model.empty()) {
            cmd += " --model " + model;
        }
        
        if (config.contains("thinking") && !config["thinking"].is_null()) {
            cmd += " --thinking " + config["thinking"].get<std::string>();
        }
        
        std::cout << "\n💬 Slash Command:" << std::endl;
        std::cout << "==================================================" << std::endl;
        std::cout << cmd << std::endl;
        std::cout << "==================================================" << std::endl;
    }
};

void show_help() {
    std::cout << R"(Sub-Agent Spawn Helper

Beispiele:
  spawn_agent -t "Analyze logs" 
  spawn_agent -t "Code review" -m openrouter/anthropic/claude-haiku-4.5 --timeout 1800
  spawn_agent -t "Batch process" -l "batch-worker" --thread

Optionen:
  -h, --help            Diese Hilfe anzeigen
  -t, --task TASK       Aufgabenbeschreibung
  -l, --label LABEL     Optionaler Label
  -m, --model MODEL     KI-Modell
  --thinking {low,medium,high}
                        Thinking Level
  --timeout TIMEOUT     Timeout in Sekunden (default: 900)
  --thread              Thread-Binding aktivieren
  --mode {run,session}  Run mode (default: run)
  -o, --output {tool,slash,json}
                        Output format (default: tool)
)" << std::endl;
}

int main(int argc, char* argv[]) {
    // Füge WORKSPACE zum Suchpfad hinzu (simuliert)
    // In C++ ist dies nicht direkt möglich wie in Python, daher überspringen wir es
    
    std::string task, label, model, thinking, output_format = "tool", mode = "run";
    int timeout = 900;
    bool thread = false;
    bool show_help_flag = false;
    
    // Einfacher Kommandozeilenparser
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        
        if (arg == "-h" || arg == "--help") {
            show_help_flag = true;
        } else if (arg == "-t" || arg == "--task") {
            if (++i < argc) task = argv[i];
        } else if (arg == "-l" || arg == "--label") {
            if (++i < argc) label = argv[i];
        } else if (arg == "-m" || arg == "--model") {
            if (++i < argc) model = argv[i];
        } else if (arg == "--thinking") {
            if (++i < argc) thinking = argv[i];
        } else if (arg == "--timeout") {
            if (++i < argc) timeout = std::stoi(argv[i]);
        } else if (arg == "--thread") {
            thread = true;
        } else if (arg == "--mode") {
            if (++i < argc) mode = argv[i];
        } else if (arg == "-o" || arg == "--output") {
            if (++i < argc) output_format = argv[i];
        }
    }
    
    if (show_help_flag) {
        show_help();
        return 0;
    }
    
    if (task.empty()) {
        std::cerr << "Fehler: --task ist erforderlich" << std::endl;
        show_help();
        return 1;
    }
    
    try {
        auto config = SubAgentSpawner::get_spawn_config(task, label, model, thinking, timeout, thread, mode);
        
        std::cout << "✅ Sub-Agent Konfiguration:" << std::endl;
        std::cout << config.dump(2) << std::endl;
        
        if (output_format == "tool") {
            SubAgentSpawner::print_spawn_command(config);
        } else if (output_format == "slash") {
            SubAgentSpawner::print_slash_command(config);
        } else if (output_format == "json") {
            std::cout << "\n📄 JSON:" << std::endl;
            std::cout << config.dump(2) << std::endl;
            
            // Speichere als Datei
            std::string filename = "/tmp/subagent_" + (label.empty() ? "spawn" : label) + ".json";
            std::ofstream file(filename);
            if (file.is_open()) {
                file << config.dump(2);
                file.close();
                std::cout << "💾 Gespeichert: " << filename << std::endl;
            } else {
                std::cerr << "Fehler beim Speichern der Datei: " << filename << std::endl;
            }
        }
    } catch (const ModelConfigError& e) {
        std::cerr << "Modellkonfiguration kann nicht geladen werden: " << e.what() << std::endl;
        return 1;
    } catch (const std::exception& e) {
        std::cerr << "Fehler: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
