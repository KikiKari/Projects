// abstraction-provenance: {"artifact_sha256": "e871c68455b7b7aecfb412cdb74c5bd4cb505ff2b888c59c0d1e181352b70060", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "c"}
// pplx-status.sh — portiert nach c
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>

#define MAX_PATH 1024
#define MAX_LINE 2048

int file_exists(const char *path) {
    struct stat buffer;
    return (stat(path, &buffer) == 0);
}

void print_file_content(const char *path) {
    FILE *file = fopen(path, "r");
    if (!file) {
        perror("Error opening file");
        return;
    }

    int ch;
    while ((ch = fgetc(file)) != EOF) {
        putchar(ch);
    }

    fclose(file);
}

void print_recent_auth_lines(const char *log_path) {
    FILE *file = fopen(log_path, "r");
    if (!file) {
        // Ignore error silently like the original script
        return;
    }

    // Store last 6 matching lines
    char lines[6][MAX_LINE];
    int line_count = 0;
    int current_line_index = 0;
    char line[MAX_LINE];

    // Read through the file line by line
    while (fgets(line, sizeof(line), file)) {
        // Check if line contains any of our keywords (case insensitive)
        if (strstr(line, "Authenticated as user") ||
            strstr(line, "Account tier") ||
            strstr(line, "Injected") || 
            strstr(line, "cookies") ||
            strstr(line, "Reinit requested") ||
            strstr(line, "not-logged-in")) {
            
            // Store the line
            strncpy(lines[current_line_index], line, MAX_LINE - 1);
            lines[current_line_index][MAX_LINE - 1] = '\0';
            
            if (line_count < 6) {
                line_count++;
            }
            current_line_index = (current_line_index + 1) % 6;
        }
    }

    fclose(file);

    printf("--- recent auth lines ---\n");

    // Print the lines in order
    if (line_count > 0) {
        for (int i = 0; i < line_count; i++) {
            int index = (current_line_index + i) % 6;
            printf("%s", lines[index]);
        }
    }
}

int main() {
    // Get configuration directory
    char *cfg_env = getenv("PERPLEXITY_CONFIG_DIR");
    char cfg[MAX_PATH];
    
    if (cfg_env && strlen(cfg_env) > 0) {
        strncpy(cfg, cfg_env, MAX_PATH - 1);
        cfg[MAX_PATH - 1] = '\0';
    } else {
        char *home = getenv("HOME");
        if (!home) {
            fprintf(stderr, "HOME environment variable not set\n");
            return 1;
        }
        snprintf(cfg, MAX_PATH, "%s/.perplexity-mcp", home);
    }

    // Get profile
    char *profile_env = getenv("PERPLEXITY_PROFILE");
    const char *profile = profile_env && strlen(profile_env) > 0 ? profile_env : "codespace";

    // Build status file path
    char stat_path[MAX_PATH];
    snprintf(stat_path, MAX_PATH, "%s/profiles/%s/daemon-status.json", cfg, profile);

    // Check if status file exists and print it
    if (file_exists(stat_path)) {
        print_file_content(stat_path);
    } else {
        printf("no daemon-status.json at %s\n", stat_path);
    }

    // Build log file path and print recent auth lines
    char log_path[MAX_PATH];
    snprintf(log_path, MAX_PATH, "%s/daemon.log", cfg);
    print_recent_auth_lines(log_path);

    return 0;
}
