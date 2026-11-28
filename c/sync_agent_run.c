// abstraction-provenance: {"artifact_sha256": "0a2e25ee92ca65b2dc3d6edcfa4a0426f0c0292992e1a414fc34efaba9e73353", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "c"}
// sync_agent_run.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include <libgen.h>

#define CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
#define GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
#define STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"

typedef struct {
    char** items;
    int count;
    int capacity;
} StringArray;

void init_string_array(StringArray* arr) {
    arr->items = malloc(10 * sizeof(char*));
    arr->count = 0;
    arr->capacity = 10;
}

void add_string(StringArray* arr, const char* str) {
    if (arr->count >= arr->capacity) {
        arr->capacity *= 2;
        arr->items = realloc(arr->items, arr->capacity * sizeof(char*));
    }
    arr->items[arr->count] = malloc(strlen(str) + 1);
    strcpy(arr->items[arr->count], str);
    arr->count++;
}

void free_string_array(StringArray* arr) {
    for (int i = 0; i < arr->count; i++) {
        free(arr->items[i]);
    }
    free(arr->items);
    arr->items = NULL;
    arr->count = 0;
    arr->capacity = 0;
}

int is_directory(const char* path) {
    struct stat statbuf;
    if (stat(path, &statbuf) != 0) {
        return 0;
    }
    return S_ISDIR(statbuf.st_mode);
}

int starts_with_dot(const char* name) {
    return name[0] == '.';
}

double get_max_mtime_recursive(const char* path) {
    DIR* dir = opendir(path);
    if (!dir) {
        return 0;
    }

    double max_time = 0;
    struct dirent* entry;
    
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        if (strstr(entry->d_name, ".git") != NULL) {
            continue;
        }
        
        char full_path[1024];
        snprintf(full_path, sizeof(full_path), "%s/%s", path, entry->d_name);
        
        if (entry->d_type == DT_DIR) {
            double subdir_time = get_max_mtime_recursive(full_path);
            if (subdir_time > max_time) {
                max_time = subdir_time;
            }
        } else {
            struct stat statbuf;
            if (stat(full_path, &statbuf) == 0) {
                if (statbuf.st_mtime > max_time) {
                    max_time = statbuf.st_mtime;
                }
            }
        }
    }
    
    closedir(dir);
    return max_time;
}

void log_message(const char* message) {
    printf("%s\n", message);
}

void log_formatted(const char* format, ...) {
    va_list args;
    va_start(args, format);
    vprintf(format, args);
    va_end(args);
    printf("\n");
}

int validate_skill(const char* skill_path) {
    // Placeholder implementation - should be replaced with actual validation logic
    char manifest_path[1024];
    snprintf(manifest_path, sizeof(manifest_path), "%s/manifest.json", skill_path);
    
    FILE* file = fopen(manifest_path, "r");
    if (file) {
        fclose(file);
        return 1;
    }
    return 0;
}

int sync_to_git(const char* skill, int dry_run) {
    // Placeholder implementation - should be replaced with actual sync logic
    if (!dry_run) {
        char src_path[1024];
        char dest_path[1024];
        snprintf(src_path, sizeof(src_path), "%s/%s", CLAWHUB_DIR, skill);
        snprintf(dest_path, sizeof(dest_path), "%s/%s", GIT_DIR, skill);
        
        char cmd[2048];
        snprintf(cmd, sizeof(cmd), "cp -r '%s' '%s' 2>/dev/null", src_path, dest_path);
        system(cmd);
    }
    return 1;
}

int sync_to_clawhub(const char* skill, int dry_run) {
    // Placeholder implementation - should be replaced with actual sync logic
    if (!dry_run) {
        char src_path[1024];
        char dest_path[1024];
        snprintf(src_path, sizeof(src_path), "%s/%s", GIT_DIR, skill);
        snprintf(dest_path, sizeof(dest_path), "%s/%s", CLAWHUB_DIR, skill);
        
        char cmd[2048];
        snprintf(cmd, sizeof(cmd), "cp -r '%s' '%s' 2>/dev/null", src_path, dest_path);
        system(cmd);
    }
    return 1;
}

void get_directories(const char* path, StringArray* dirs) {
    DIR* dir = opendir(path);
    if (!dir) {
        return;
    }
    
    struct dirent* entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        if (entry->d_type == DT_DIR && !starts_with_dot(entry->d_name)) {
            char full_path[1024];
            snprintf(full_path, sizeof(full_path), "%s/%s", path, entry->d_name);
            add_string(dirs, entry->d_name);
        }
    }
    
    closedir(dir);
}

int string_array_contains(StringArray* arr, const char* str) {
    for (int i = 0; i < arr->count; i++) {
        if (strcmp(arr->items[i], str) == 0) {
            return 1;
        }
    }
    return 0;
}

void sort_strings(StringArray* arr) {
    for (int i = 0; i < arr->count - 1; i++) {
        for (int j = 0; j < arr->count - i - 1; j++) {
            if (strcmp(arr->items[j], arr->items[j+1]) > 0) {
                char* temp = arr->items[j];
                arr->items[j] = arr->items[j+1];
                arr->items[j+1] = temp;
            }
        }
    }
}

int main() {
    time_t now = time(NULL);
    char timestamp[100];
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%dT%H:%M:%S", localtime(&now));
    
    log_message("======================================================================");
    log_message("CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF");
    log_formatted("Zeitstempel: %s", timestamp);
    log_message("======================================================================");

    StringArray clawhub_skills;
    StringArray git_skills;
    init_string_array(&clawhub_skills);
    init_string_array(&git_skills);
    
    get_directories(CLAWHUB_DIR, &clawhub_skills);
    get_directories(GIT_DIR, &git_skills);
    
    StringArray synced_to_git;
    StringArray synced_to_clawhub;
    StringArray up_to_date;
    StringArray errors;
    
    init_string_array(&synced_to_git);
    init_string_array(&synced_to_clawhub);
    init_string_array(&up_to_date);
    init_string_array(&errors);

    // PHASE 1: NEU in ClawHub → zu Git syncen
    log_message("\n[PHASE 1] ClawHub → Git Synchronisation");
    log_message("----------------------------------------");

    for (int i = 0; i < clawhub_skills.count; i++) {
        const char* skill = clawhub_skills.items[i];
        if (!string_array_contains(&git_skills, skill)) {
            char skill_path[1024];
            snprintf(skill_path, sizeof(skill_path), "%s/%s", CLAWHUB_DIR, skill);
            
            if (validate_skill(skill_path)) {
                log_formatted("→ Synchronisiere %s zu Git...", skill);
                if (sync_to_git(skill, 0)) {
                    char git_path[1024];
                    snprintf(git_path, sizeof(git_path), "%s/%s", GIT_DIR, skill);
                    
                    chdir(git_path);
                    system("git init -q 2>/dev/null");
                    system("git add . -f 2>/dev/null");
                    
                    char commit_msg[256];
                    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", localtime(&now));
                    snprintf(commit_msg, sizeof(commit_msg), "git commit -m \"Initial: %s\" -q 2>/dev/null", skill);
                    system(commit_msg);
                    
                    add_string(&synced_to_git, skill);
                    log_formatted("  ✓ %s synchronisiert & Git initialisiert", skill);
                } else {
                    char error_msg[256];
                    snprintf(error_msg, sizeof(error_msg), "%s (sync failed)", skill);
                    add_string(&errors, error_msg);
                }
            } else {
                char error_msg[256];
                snprintf(error_msg, sizeof(error_msg), "%s (invalid)", skill);
                add_string(&errors, error_msg);
            }
        }
    }

    // PHASE 2: Prüfe existierende Skills auf Änderungen
    log_message("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
    log_message("----------------------------------------");

    for (int i = 0; i < clawhub_skills.count; i++) {
        const char* skill = clawhub_skills.items[i];
        if (string_array_contains(&git_skills, skill)) {
            char clawhub_path[1024];
            char git_path[1024];
            snprintf(clawhub_path, sizeof(clawhub_path), "%s/%s", CLAWHUB_DIR, skill);
            snprintf(git_path, sizeof(git_path), "%s/%s", GIT_DIR, skill);
            
            double c_mtime = get_max_mtime_recursive(clawhub_path);
            double g_mtime = get_max_mtime_recursive(git_path);
            double diff = c_mtime - g_mtime;

            if (fabs(diff) > 60) {
                if (diff > 0) {
                    log_formatted("→ %s: ClawHub neuer (+%.0fs) → sync zu Git", skill, diff);
                    if (sync_to_git(skill, 0)) {
                        chdir(git_path);
                        system("git add . -f 2>/dev/null");
                        
                        char commit_msg[256];
                        strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", localtime(&now));
                        snprintf(commit_msg, sizeof(commit_msg), "git commit -m \"Sync from ClawHub: %s\" -q 2>/dev/null", timestamp);
                        system(commit_msg);
                        
                        add_string(&synced_to_git, skill);
                    } else {
                        char error_msg[256];
                        snprintf(error_msg, sizeof(error_msg), "%s (update failed)", skill);
                        add_string(&errors, error_msg);
                    }
                } else {
                    log_formatted("→ %s: Git neuer (+%.0fs) → sync zu ClawHub", skill, fabs(diff));
                    if (sync_to_clawhub(skill, 0)) {
                        add_string(&synced_to_clawhub, skill);
                    } else {
                        char error_msg[256];
                        snprintf(error_msg, sizeof(error_msg), "%s (update failed)", skill);
                        add_string(&errors, error_msg);
                    }
                }
            } else {
                add_string(&up_to_date, skill);
            }
        }
    }

    // ZUSAMMENFASSUNG
    log_message("\n======================================================================");
    log_message("SYNCHRONISATION ABGESCHLOSSEN");
    log_message("======================================================================");
    log_formatted("Zu Git synchronisiert:     %d", synced_to_git.count);
    if (synced_to_git.count > 0) {
        printf("  ");
        for (int i = 0; i < synced_to_git.count; i++) {
            printf("%s", synced_to_git.items[i]);
            if (i < synced_to_git.count - 1) {
                printf(", ");
            }
        }
        printf("\n");
    }
    
    log_formatted("Zu ClawHub synchronisiert: %d", synced_to_clawhub.count);
    if (synced_to_clawhub.count > 0) {
        printf("  ");
        for (int i = 0; i < synced_to_clawhub.count; i++) {
            printf("%s", synced_to_clawhub.items[i]);
            if (i < synced_to_clawhub.count - 1) {
                printf(", ");
            }
        }
        printf("\n");
    }
    
    log_formatted("Bereits aktuell:           %d", up_to_date.count);
    log_formatted("Fehler:                    %d", errors.count);
    if (errors.count > 0) {
        printf("  ");
        for (int i = 0; i < errors.count; i++) {
            printf("%s", errors.items[i]);
            if (i < errors.count - 1) {
                printf(", ");
            }
        }
        printf("\n");
    }
    log_message("======================================================================");

    // Speichere State
    char state_dir[1024];
    strcpy(state_dir, STATE_FILE);
    dirname(state_dir);
    char mkdir_cmd[1024];
    snprintf(mkdir_cmd, sizeof(mkdir_cmd), "mkdir -p '%s' 2>/dev/null", state_dir);
    system(mkdir_cmd);
    
    FILE* state_file = fopen(STATE_FILE, "w");
    if (state_file) {
        fprintf(state_file, "{\n");
        fprintf(state_file, "  \"last_run\": \"%s\",\n", timestamp);
        fprintf(state_file, "  \"results\": {\n");
        fprintf(state_file, "    \"synced_to_git\": [");
        for (int i = 0; i < synced_to_git.count; i++) {
            fprintf(state_file, "\"%s\"", synced_to_git.items[i]);
            if (i < synced_to_git.count - 1) {
                fprintf(state_file, ", ");
            }
        }
        fprintf(state_file, "],\n");
        
        fprintf(state_file, "    \"synced_to_clawhub\": [");
        for (int i = 0; i < synced_to_clawhub.count; i++) {
            fprintf(state_file, "\"%s\"", synced_to_clawhub.items[i]);
            if (i < synced_to_clawhub.count - 1) {
                fprintf(state_file, ", ");
            }
        }
        fprintf(state_file, "],\n");
        
        fprintf(state_file, "    \"up_to_date\": [");
        for (int i = 0; i < up_to_date.count; i++) {
            fprintf(state_file, "\"%s\"", up_to_date.items[i]);
            if (i < up_to_date.count - 1) {
                fprintf(state_file, ", ");
            }
        }
        fprintf(state_file, "],\n");
        
        fprintf(state_file, "    \"errors\": [");
        for (int i = 0; i < errors.count; i++) {
            fprintf(state_file, "\"%s\"", errors.items[i]);
            if (i < errors.count - 1) {
                fprintf(state_file, ", ");
            }
        }
        fprintf(state_file, "]\n");
        fprintf(state_file, "  }\n");
        fprintf(state_file, "}\n");
        fclose(state_file);
        log_formatted("State gespeichert: %s", STATE_FILE);
    }

    free_string_array(&clawhub_skills);
    free_string_array(&git_skills);
    free_string_array(&synced_to_git);
    free_string_array(&synced_to_clawhub);
    free_string_array(&up_to_date);
    free_string_array(&errors);

    return 0;
}
