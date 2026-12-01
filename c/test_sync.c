// abstraction-provenance: {"artifact_sha256": "0dbeb50ef798b3c5ad379baeabe516548658cb8e8e84a7854b288fdec733aaba", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "c"}
// test_sync.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
// auch in: OpenClaw@gateway2:scripts/test_sync.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

// Funktionen deklarieren (müssen in separaten C-Dateien implementiert werden)
extern int sync_to_git(const char* skill, int dry_run);
extern void log_message(const char* message);
extern const char* get_log_content();

int main() {
    // Test: db-maintainer ClawHub → Git (DRY-RUN)
    printf("=== TEST: db-maintainer sync (DRY-RUN) ===\n");
    
    const char* skill = "db-maintainer";
    int result = sync_to_git(skill, 1); // 1 für dry_run=true
    
    printf("Result: %s\n", result ? "SUCCESS" : "FAILED");
    
    printf("\n=== LOG-Inhalt ===\n");
    
    // Log-Datei ausgeben
    FILE* f = fopen("/home/openclaw/.openclaw/workspace/logs/sync.log", "r");
    if (f) {
        char buffer[1024];
        while (fgets(buffer, sizeof(buffer), f)) {
            printf("%s", buffer);
        }
        fclose(f);
    } else {
        printf("Fehler beim Öffnen der Log-Datei\n");
    }
    
    return 0;
}
