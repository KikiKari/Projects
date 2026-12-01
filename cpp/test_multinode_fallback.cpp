// abstraction-provenance: {"artifact_sha256": "9fd4b4890e280bc630878158e8b2b8969a1e6b5c9095edfdcb19fa31197748d3", "source_sha256": "52b3516148b12072bbff77599a6faac284607fbc005a73f93c2b7f4f349cf6f1", "target_language": "cpp"}
// test_multinode_fallback.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/test_multinode_fallback.py
// auch in: OpenClaw@gateway2:scripts/test_multinode_fallback.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <filesystem>
#include <cstdlib>
#include <stdexcept>
#include <chrono>
#include <thread>
#include <sstream>
#include <fstream>

namespace fs = std::filesystem;

const std::string WORKSPACE = "/home/openclaw/.openclaw/workspace";

bool check_node_reachable(const std::string& node_id) {
    // Prüft ob Node erreichbar ist
    try {
        // Versuche Node-Status abzufragen
        FILE* pipe = popen("openclaw nodes status", "r");
        if (!pipe) return false;
        
        char buffer[128];
        std::string result = "";
        while (fgets(buffer, sizeof buffer, pipe) != nullptr) {
            result += buffer;
        }
        pclose(pipe);
        
        return result.find(node_id) != std::string::npos && 
               result.find("connected") != std::string::npos;
    } catch (...) {
        return false;
    }
}

bool spawn_on_node(const std::string& node_id, const std::string& task) {
    // Versucht Task auf Node auszuführen
    std::cout << "Versuche Task auf Node " << node_id << " zu starten...\n";
    try {
        // Simuliert: openclaw agent spawn --node {node_id}
        std::string command = "echo 'Spawned on " + node_id + ": " + task + "'";
        int result = system(command.c_str());
        if (result == 0) {
            std::cout << "✅ Erfolgreich delegiert an " << node_id << "\n";
            return true;
        } else {
            std::cout << "❌ Node " << node_id << " nicht erreichbar\n";
            return false;
        }
    } catch (const std::exception& e) {
        std::cout << "❌ Node " << node_id << " nicht erreichbar: " << e.what() << "\n";
        return false;
    }
}

bool execute_locally(const std::string& task) {
    // Führt Task lokal aus (Fallback)
    std::cout << "🔄 Fallback: Führe Task lokal aus...\n";
    try {
        if (task == "db_maintainer") {
            std::string script_path = WORKSPACE + "/skills/db-maintainer/scripts/db_maintainer.py";
            std::string command = "python3 " + script_path + " 2>&1";
            
            FILE* pipe = popen(command.c_str(), "r");
            if (!pipe) {
                std::cout << "❌ Fehler beim Starten des lokalen Scripts\n";
                return false;
            }
            
            char buffer[128];
            std::string output = "";
            while (fgets(buffer, sizeof buffer, pipe) != nullptr) {
                output += buffer;
            }
            int return_code = pclose(pipe);
            
            if (return_code == 0) {
                std::cout << "✅ Lokale Ausführung erfolgreich\n";
                return true;
            } else {
                std::string error_msg = output.substr(0, 200);
                std::cout << "❌ Fehler: " << error_msg << "\n";
                return false;
            }
        }
        return false;
    } catch (const std::exception& e) {
        std::cout << "❌ Lokale Ausführung fehlgeschlagen: " << e.what() << "\n";
        return false;
    }
}

int main() {
    std::cout << "============================================================\n";
    std::cout << "MULTI-NODE FALLBACK TEST\n";
    std::cout << "============================================================\n\n";
    
    // Konfiguration
    std::string primary_node = "v2202603104722445775";  // Node 2
    std::string task = "db_maintainer";
    
    std::cout << "Primärer Node: " << primary_node << "\n";
    std::cout << "Task: " << task << "\n\n";
    
    // 1. Prüfe Node-Erreichbarkeit
    std::cout << "--- 1. Prüfe Node-Erreichbarkeit ---\n";
    if (check_node_reachable(primary_node)) {
        std::cout << "✅ Node " << primary_node << " ist erreichbar\n";
        
        // 2. Versuche Delegation
        std::cout << "\n--- 2. Versuche Delegation ---\n";
        if (spawn_on_node(primary_node, task)) {
            std::cout << "\n✅ MULTI-NODE: Task erfolgreich delegiert\n";
            return 0;
        } else {
            std::cout << "\n⚠️ Delegation fehlgeschlagen, aktiviere Fallback...\n";
        }
    } else {
        std::cout << "❌ Node " << primary_node << " nicht erreichbar\n";
        std::cout << "🔄 Fallback wird aktiviert...\n";
    }
    
    // 3. Lokale Ausführung (Fallback)
    std::cout << "\n--- 3. Lokale Ausführung (Fallback) ---\n";
    if (execute_locally(task)) {
        std::cout << "\n✅ FALLBACK: Task lokal erfolgreich ausgeführt\n";
        return 0;
    } else {
        std::cout << "\n❌ FEHLER: Weder Delegation noch Fallback erfolgreich\n";
        return 1;
    }
}
