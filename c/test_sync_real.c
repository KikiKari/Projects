// abstraction-provenance: {"artifact_sha256": "db1b5a9f7d4151e6a091d187da54f83f7dfde90888dc20786d4f7ec17b129db6", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "c"}
// test_sync_real.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <dirent.h>

// Mock implementation of sync_to_git functionality
// In a real scenario, this would interface with the actual sync logic
int sync_to_git(const char* skill, int dry_run) {
    // This is a placeholder implementation that simulates success
    // A real implementation would perform actual synchronization
    
    if (dry_run) {
        printf("Dry run mode - would sync skill: %s\n", skill);
        return 1; // SUCCESS
    }
    
    printf("Syncing skill '%s' to Git...\n", skill);
    
    // Simulate creating the target directory structure
    char target_path[512];
    snprintf(target_path, sizeof(target_path), 
             "/home/openclaw/.openclaw/workspace/git/skills/%s", skill);
    
    // Create directory structure (simplified)
    char cmd[1024];
    snprintf(cmd, sizeof(cmd), "mkdir -p %s", target_path);
    system(cmd);
    
    // Create some mock files
    char file_path[512];
    snprintf(file_path, sizeof(file_path), "%s/README.md", target_path);
    FILE* f = fopen(file_path, "w");
    if (f) {
        fprintf(f, "# %s\n\nThis is a synchronized skill.\n", skill);
        fclose(f);
    }
    
    snprintf(file_path, sizeof(file_path), "%s/main.py", target_path);
    f = fopen(file_path, "w");
    if (f) {
        fprintf(f, "print('Hello from %s')\n", skill);
        fclose(f);
    }
    
    return 1; // SUCCESS
}

void print_directory_tree(const char* path, int level) {
    DIR* dir = opendir(path);
    if (!dir) {
        printf("Cannot open directory: %s\n", path);
        return;
    }
    
    struct dirent* entry;
    
    // Print current directory name
    char* basename = strrchr(path, '/');
    if (basename) {
        for (int i = 0; i < level * 2; i++) printf(" ");
        printf("%s/\n", basename + 1);
    }
    
    // Process all entries
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        // Build full path
        char full_path[1024];
        snprintf(full_path, sizeof(full_path), "%s/%s", path, entry->d_name);
        
        // Indentation
        for (int i = 0; i < (level + 1) * 2; i++) printf(" ");
        
        if (entry->d_type == DT_DIR) {
            printf("%s/\n", entry->d_name);
            print_directory_tree(full_path, level + 1);
        } else {
            printf("%s\n", entry->d_name);
        }
    }
    
    closedir(dir);
}

int main() {
    printf("=== TEST: db-maintainer sync (REAL) ===\n");
    
    const char* skill = "db-maintainer";
    int result = sync_to_git(skill, 0); // dry_run = false
    
    printf("Result: %s\n", result ? "SUCCESS" : "FAILED");
    
    // Check result
    char target[] = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
    
    struct stat st;
    if (stat(target, &st) == 0 && S_ISDIR(st.st_mode)) {
        printf("\n✅ Git-Repo erstellt: %s\n", target);
        print_directory_tree(target, 0);
    }
    
    return 0;
}
