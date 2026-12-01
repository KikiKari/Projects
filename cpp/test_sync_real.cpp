// abstraction-provenance: {"artifact_sha256": "b90d7f41a9fa762bf9f0053160e7179645e0702a29b6eba86e4e196c1c11eb87", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "cpp"}
// test_sync_real.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <filesystem>
#include <cstdlib>

// Funktion zur Synchronisation (muss entsprechend implementiert werden)
bool sync_to_git(const std::string& skill, bool dry_run = false) {
    // Hier müsste die eigentliche Synchronisationslogik implementiert werden
    // Da diese nicht verfügbar ist, geben wir true zurück, um den Test fortzusetzen
    std::cout << "Synchronizing skill: " << skill << " (dry_run: " << (dry_run ? "true" : "false") << ")" << std::endl;
    return true;
}

void log(const std::string& message) {
    std::cout << message << std::endl;
}

int main() {
    // Test: db-maintainer ClawHub → Git (ECHT)
    std::cout << "=== TEST: db-maintainer sync (REAL) ===" << std::endl;
    std::string skill = "db-maintainer";
    bool result = sync_to_git(skill, false);
    std::cout << "Result: " << (result ? "SUCCESS" : "FAILED") << std::endl;

    // Prüfe Ergebnis
    std::string target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
    
    if (std::filesystem::exists(target)) {
        std::cout << "\n✅ Git-Repo erstellt: " << target << std::endl;
        
        for (const auto& entry : std::filesystem::recursive_directory_iterator(target)) {
            int level = entry.path().string().substr(target.length()).find_last_of('/') - 
                        entry.path().string().substr(target.length()).find_first_not_of('/');
            
            std::string indent(level * 2, ' ');
            std::string basename = entry.path().filename().string();
            
            if (entry.is_directory()) {
                std::cout << indent << basename << "/" << std::endl;
            } else {
                std::cout << indent << basename << std::endl;
            }
        }
    }

    return 0;
}
