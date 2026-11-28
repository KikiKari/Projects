// abstraction-provenance: {"artifact_sha256": "a4e371fc998436a294ce3450f6269c2ee4e50071e73ff3c38e999e383d465db6", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "c"}
// sync_agent.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <time.h>
#include <json-c/json.h>

#define CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
#define GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
#define STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"
#define MAX_PATH 1024
#define MAX_SKILLS 1000

// Forward declarations
void log_message(const char* message, const char* level);
json_object* load_state();
void save_state(json_object* state);
int get_all_skills(char skills[][MAX_PATH], int* count);
void init_git_repo(const char* skill_path, const char* skill_name);
const char* sync_skill_bidirectional(const char* skill_name);
int validate_skill(const char* path);
char* get_file_hash(const char* filepath);
int preview_changes(const char* source_dir, const char* target_dir, char changes[][MAX_PATH], int* change_count);
double newest_mtime(const char* skill_dir);

// External function declarations (would need to be implemented or linked)
extern int sync_to_git(const char* skill_name, int dry_run);
extern int sync_to_clawhub(const char* skill_name, int dry_run);
extern void iter_sync_files(const char* dir, char files[][MAX_PATH], int* count);

/**
 * Permanenter ClawHub ↔ Git Sync Agent
 * Multi-Node fähig, stündliche Ausführung
 */

void log_message(const char* message, const char* level) {
    time_t now;
    time(&now);
    char* time_str = ctime(&now);
    time_str[strlen(time_str)-1] = '\0'; // Remove newline
    
    if (level && strcmp(level, "ERROR") == 0) {
        fprintf(stderr, "[%s] ERROR: %s\n", time_str, message);
    } else {
        printf("[%s] %s\n", time_str, message);
    }
    fflush(stdout);
}

json_object* load_state() {
    FILE* file = fopen(STATE_FILE, "r");
    if (!file) {
        // Return empty state
        json_object* state = json_object_new_object();
        json_object* history = json_object_new_array();
        json_object* pending = json_object_new_array();
        json_object_object_add(state, "sync_history", history);
        json_object_object_add(state, "pending", pending);
        return state;
    }
    
    fseek(file, 0, SEEK_END);
    long filesize = ftell(file);
    fseek(file, 0, SEEK_SET);
    
    char* buffer = malloc(filesize + 1);
    fread(buffer, 1, filesize, file);
    buffer[filesize] = '\0';
    fclose(file);
    
    json_object* state = json_tokener_parse(buffer);
    free(buffer);
    
    if (!state) {
        state = json_object_new_object();
        json_object* history = json_object_new_array();
        json_object* pending = json_object_new_array();
        json_object_object_add(state, "sync_history", history);
        json_object_object_add(state, "pending", pending);
    }
    
    return state;
}

void save_state(json_object* state) {
    // Ensure directory exists
    char state_dir[MAX_PATH];
    strcpy(state_dir, STATE_FILE);
    char* last_slash = strrchr(state_dir, '/');
    if (last_slash) {
        *last_slash = '\0';
        mkdir(state_dir, 0755);
    }
    
    FILE* file = fopen(STATE_FILE, "w");
    if (file) {
        const char* json_str = json_object_to_json_string_ext(state, JSON_C_TO_STRING_PRETTY);
        fprintf(file, "%s", json_str);
        fclose(file);
    }
}

int get_all_skills(char skills[][MAX_PATH], int* count) {
    *count = 0;
    
    DIR* clawhub_dir = opendir(CLAWHUB_DIR);
    DIR* git_dir = opendir(GIT_DIR);
    
    if (!clawhub_dir || !git_dir) {
        if (clawhub_dir) closedir(clawhub_dir);
        if (git_dir) closedir(git_dir);
        return 0;
    }
    
    struct dirent* entry;
    
    // Process ClawHub skills
    while ((entry = readdir(clawhub_dir)) != NULL) {
        if (entry->d_name[0] != '.' && entry->d_type == DT_DIR) {
            char skill_path[MAX_PATH];
            snprintf(skill_path, sizeof(skill_path), "%s/%s/SKILL.md", CLAWHUB_DIR, entry->d_name);
            
            FILE* f = fopen(skill_path, "r");
            if (f) {
                fclose(f);
                strcpy(skills[*count], entry->d_name);
                (*count)++;
            }
        }
    }
    
    // Process Git skills
    while ((entry = readdir(git_dir)) != NULL) {
        if (entry->d_name[0] != '.' && entry->d_type == DT_DIR) {
            char skill_path[MAX_PATH];
            snprintf(skill_path, sizeof(skill_path), "%s/%s/SKILL.md", GIT_DIR, entry->d_name);
            
            FILE* f = fopen(skill_path, "r");
            if (f) {
                fclose(f);
                // Check if already added
                int found = 0;
                for (int i = 0; i < *count; i++) {
                    if (strcmp(skills[i], entry->d_name) == 0) {
                        found = 1;
                        break;
                    }
                }
                if (!found) {
                    strcpy(skills[*count], entry->d_name);
                    (*count)++;
                }
            }
        }
    }
    
    closedir(clawhub_dir);
    closedir(git_dir);
    
    return 1;
}

void init_git_repo(const char* skill_path, const char* skill_name) {
    char git_dir[MAX_PATH];
    snprintf(git_dir, sizeof(git_dir), "%s/.git", skill_path);
    
    if (access(git_dir, F_OK) != 0) {
        chdir(skill_path);
        system("git init > /dev/null 2>&1");
        system("git add . > /dev/null 2>&1");
        
        char commit_cmd[MAX_PATH * 2];
        snprintf(commit_cmd, sizeof(commit_cmd), "git commit -m \"Initial commit: %s skill\" > /dev/null 2>&1", skill_name);
        system(commit_cmd);
        
        char log_msg[MAX_PATH];
        snprintf(log_msg, sizeof(log_msg), "Git initialized for %s", skill_name);
        log_message(log_msg, NULL);
    }
}

const char* sync_skill_bidirectional(const char* skill_name) {
    char clawhub_path[MAX_PATH];
    char git_path[MAX_PATH];
    
    snprintf(clawhub_path, sizeof(clawhub_path), "%s/%s", CLAWHUB_DIR, skill_name);
    snprintf(git_path, sizeof(git_path), "%s/%s", GIT_DIR, skill_name);
    
    int clawhub_exists = access(clawhub_path, F_OK) == 0;
    int git_exists = access(git_path, F_OK) == 0;
    
    // Fall 1: Nur in ClawHub → zu Git
    if (clawhub_exists && !git_exists) {
        char log_msg[MAX_PATH];
        snprintf(log_msg, sizeof(log_msg), "NEW in ClawHub: %s → syncing to Git", skill_name);
        log_message(log_msg, NULL);
        
        if (sync_to_git(skill_name, 0)) {
            init_git_repo(git_path, skill_name);
            return "synced_to_git";
        }
    }
    // Fall 2: Nur in Git → zu ClawHub
    else if (git_exists && !clawhub_exists) {
        char log_msg[MAX_PATH];
        snprintf(log_msg, sizeof(log_msg), "NEW in Git: %s → syncing to ClawHub", skill_name);
        log_message(log_msg, NULL);
        
        if (sync_to_clawhub(skill_name, 0)) {
            return "synced_to_clawhub";
        }
    }
    // Fall 3: In beiden vorhanden
    else if (clawhub_exists && git_exists) {
        if (!validate_skill(clawhub_path)) {
            char log_msg[MAX_PATH];
            snprintf(log_msg, sizeof(log_msg), "Validation failed for ClawHub skill: %s", skill_name);
            log_message(log_msg, "ERROR");
            return "error";
        }
        if (!validate_skill(git_path)) {
            char log_msg[MAX_PATH];
            snprintf(log_msg, sizeof(log_msg), "Validation failed for Git skill: %s", skill_name);
            log_message(log_msg, "ERROR");
            return "error";
        }
        
        char clawhub_changes[MAX_PATH][MAX_PATH];
        char git_changes[MAX_PATH][MAX_PATH];
        int clawhub_change_count = 0;
        int git_change_count = 0;
        
        preview_changes(clawhub_path, git_path, clawhub_changes, &clawhub_change_count);
        preview_changes(git_path, clawhub_path, git_changes, &git_change_count);
        
        if (clawhub_change_count == 0 && git_change_count == 0) {
            char log_msg[MAX_PATH];
            snprintf(log_msg, sizeof(log_msg), "Content is identical for: %s", skill_name);
            log_message(log_msg, NULL);
            return "no_change";
        }
        
        if (clawhub_change_count > 0 && git_change_count == 0) {
            char log_msg[MAX_PATH];
            snprintf(log_msg, sizeof(log_msg), "Content difference detected for: %s", skill_name);
            log_message(log_msg, NULL);
            
            char update_msg[MAX_PATH];
            snprintf(update_msg, sizeof(update_msg), "UPDATE: %s ClawHub content is newer or different → syncing to Git", skill_name);
            log_message(update_msg, NULL);
            
            if (sync_to_git(skill_name, 0)) {
                chdir(git_path);
                system("git add . > /dev/null 2>&1");
                
                time_t now = time(NULL);
                struct tm* tm_info = localtime(&now);
                char timestamp[64];
                strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", tm_info);
                
                char commit_cmd[MAX_PATH * 2];
                snprintf(commit_cmd, sizeof(commit_cmd), "git commit -m \"Sync from ClawHub content diff: %s\" > /dev/null 2>&1", timestamp);
                system(commit_cmd);
                
                return "updated_git";
            }
            
            char error_msg[MAX_PATH];
            snprintf(error_msg, sizeof(error_msg), "Failed to sync %s to Git after content diff", skill_name);
            log_message(error_msg, "ERROR");
            return "error";
        }
        
        if (git_change_count > 0 && clawhub_change_count == 0) {
            char log_msg[MAX_PATH];
            snprintf(log_msg, sizeof(log_msg), "Content difference detected for: %s", skill_name);
            log_message(log_msg, NULL);
            
            char update_msg[MAX_PATH];
            snprintf(update_msg, sizeof(update_msg), "UPDATE: %s Git content is newer or different → syncing to ClawHub", skill_name);
            log_message(update_msg, NULL);
            
            if (sync_to_clawhub(skill_name, 0)) {
                return "updated_clawhub";
            }
            
            char error_msg[MAX_PATH];
            snprintf(error_msg, sizeof(error_msg), "Failed to sync %s to ClawHub after content diff", skill_name);
            log_message(error_msg, "ERROR");
            return "error";
        }
        
        char log_msg[MAX_PATH];
        snprintf(log_msg, sizeof(log_msg), "Content difference detected for: %s", skill_name);
        log_message(log_msg, NULL);
        
        double clawhub_time = newest_mtime(clawhub_path);
        double git_time = newest_mtime(git_path);
        
        if (clawhub_time >= git_time) {
            char update_msg[MAX_PATH];
            snprintf(update_msg, sizeof(update_msg), "UPDATE: %s ClawHub content is newer or different → syncing to Git", skill_name);
            log_message(update_msg, NULL);
            
            if (sync_to_git(skill_name, 0)) {
                chdir(git_path);
                system("git add . > /dev/null 2>&1");
                
                time_t now = time(NULL);
                struct tm* tm_info = localtime(&now);
                char timestamp[64];
                strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", tm_info);
                
                char commit_cmd[MAX_PATH * 2];
                snprintf(commit_cmd, sizeof(commit_cmd), "git commit -m \"Sync from ClawHub content diff: %s\" > /dev/null 2>&1", timestamp);
                system(commit_cmd);
                
                return "updated_git";
            }
        } else {
            char update_msg[MAX_PATH];
            snprintf(update_msg, sizeof(update_msg), "UPDATE: %s Git content is newer or different → syncing to ClawHub", skill_name);
            log_message(update_msg, NULL);
            
            if (sync_to_clawhub(skill_name, 0)) {
                return "updated_clawhub";
            }
        }
        
        char error_msg[MAX_PATH];
        snprintf(error_msg, sizeof(error_msg), "Failed to resolve content diff for %s", skill_name);
        log_message(error_msg, "ERROR");
        return "error";
    }
    
    return "no_change";
}

int preview_changes(const char* source_dir, const char* target_dir, char changes[][MAX_PATH], int* change_count) {
    *change_count = 0;
    
    char source_files[MAX_PATH][MAX_PATH];
    int source_count = 0;
    iter_sync_files(source_dir, source_files, &source_count);
    
    for (int i = 0; i < source_count; i++) {
        char tgt_file[MAX_PATH];
        snprintf(tgt_file, sizeof(tgt_file), "%s/%s", target_dir, source_files[i]);
        
        if (access(tgt_file, F_OK) != 0) {
            snprintf(changes[*change_count], MAX_PATH, "ADD %s", source_files[i]);
            (*change_count)++;
        } else {
            char src_hash[MAX_PATH];
            char tgt_hash[MAX_PATH];
            snprintf(src_hash, sizeof(src_hash), "%s", get_file_hash(source_files[i]));
            snprintf(tgt_hash, sizeof(tgt_hash), "%s", get_file_hash(tgt_file));
            
            if (strcmp(src_hash, tgt_hash) != 0) {
                snprintf(changes[*change_count], MAX_PATH, "UPDATE %s", source_files[i]);
                (*change_count)++;
            }
        }
    }
    
    return 1;
}

double newest_mtime(const char* skill_dir) {
    char files[MAX_PATH][MAX_PATH];
    int count = 0;
    iter_sync_files(skill_dir, files, &count);
    
    double max_mtime = 0.0;
    for (int i = 0; i < count; i++) {
        struct stat st;
        if (stat(files[i], &st) == 0) {
            if (st.st_mtime > max_mtime) {
                max_mtime = st.st_mtime;
            }
        }
    }
    
    return max_mtime;
}

void main() {
    log_message("=== ClawHub ↔ Git Sync Agent gestartet ===", NULL);
    
    // Load previous state
    json_object* state = load_state();
    
    char skills[MAX_SKILLS][MAX_PATH];
    int skill_count = 0;
    get_all_skills(skills, &skill_count);
    
    char log_msg[64];
    snprintf(log_msg, sizeof(log_msg), "Gefundene Skills: %d", skill_count);
    log_message(log_msg, NULL);
    
    // Dry-Run Phase: only report changes, no actual modifications
    log_message("--- Dry-Run Phase Start ---", NULL);
    for (int i = 0; i < skill_count; i++) {
        // Perform dry-run sync in both directions to capture potential changes
        sync_to_git(skills[i], 1);
        sync_to_clawhub(skills[i], 1);
    }
    log_message("--- Dry-Run Phase End ---", NULL);
    
    int synced_to_git_count = 0;
    int synced_to_clawhub_count = 0;
    int updated_git_count = 0;
    int updated_clawhub_count = 0;
    int no_change_count = 0;
    int errors_count = 0;
    
    char synced_to_git[MAX_SKILLS][MAX_PATH];
    char synced_to_clawhub[MAX_SKILLS][MAX_PATH];
    char updated_git[MAX_SKILLS][MAX_PATH];
    char updated_clawhub[MAX_SKILLS][MAX_PATH];
    char no_change[MAX_SKILLS][MAX_PATH];
    char errors[MAX_SKILLS][MAX_PATH];
    
    // Actual Sync Phase
    for (int i = 0; i < skill_count; i++) {
        const char* result = sync_skill_bidirectional(skills[i]);
        
        if (strcmp(result, "synced_to_git") == 0) {
            strcpy(synced_to_git[synced_to_git_count], skills[i]);
            synced_to_git_count++;
        } else if (strcmp(result, "synced_to_clawhub") == 0) {
            strcpy(synced_to_clawhub[synced_to_clawhub_count], skills[i]);
            synced_to_clawhub_count++;
        } else if (strcmp(result, "updated_git") == 0) {
            strcpy(updated_git[updated_git_count], skills[i]);
            updated_git_count++;
        } else if (strcmp(result, "updated_clawhub") == 0) {
            strcpy(updated_clawhub[updated_clawhub_count], skills[i]);
            updated_clawhub_count++;
        } else if (strcmp(result, "no_change") == 0) {
            strcpy(no_change[no_change_count], skills[i]);
            no_change_count++;
        } else if (strcmp(result, "error") == 0) {
            strcpy(errors[errors_count], skills[i]);
            errors_count++;
        }
    }
    
    // Zusammenfassung
    log_message("\n=== SYNC ZUSAMMENFASSUNG ===", NULL);
    
    char summary_msg[MAX_PATH];
    snprintf(summary_msg, sizeof(summary_msg), "Neu in Git: %d - ", synced_to_git_count);
    for (int i = 0; i < synced_to_git_count; i++) {
        strcat(summary_msg, synced_to_git[i]);
        if (i < synced_to_git_count - 1) strcat(summary_msg, ", ");
    }
    log_message(summary_msg, NULL);
    
    snprintf(summary_msg, sizeof(summary_msg), "Neu in ClawHub: %d - ", synced_to_clawhub_count);
    for (int i = 0; i < synced_to_clawhub_count; i++) {
        strcat(summary_msg, synced_to_clawhub[i]);
        if (i < synced_to_clawhub_count - 1) strcat(summary_msg, ", ");
    }
    log_message(summary_msg, NULL);
    
    snprintf(summary_msg, sizeof(summary_msg), "Git aktualisiert: %d - ", updated_git_count);
    for (int i = 0; i < updated_git_count; i++) {
        strcat(summary_msg, updated_git[i]);
        if (i < updated_git_count - 1) strcat(summary_msg, ", ");
    }
    log_message(summary_msg, NULL);
    
    snprintf(summary_msg, sizeof(summary_msg), "ClawHub aktualisiert: %d - ", updated_clawhub_count);
    for (int i = 0; i < updated_clawhub_count; i++) {
        strcat(summary_msg, updated_clawhub[i]);
        if (i < updated_clawhub_count - 1) strcat(summary_msg, ", ");
    }
    log_message(summary_msg, NULL);
    
    snprintf(summary_msg, sizeof(summary_msg), "Keine Änderung: %d", no_change_count);
    log_message(summary_msg, NULL);
    
    snprintf(summary_msg, sizeof(summary_msg), "Fehler: %d - ", errors_count);
    for (int i = 0; i < errors_count; i++) {
        strcat(summary_msg, errors[i]);
        if (i < errors_count - 1) strcat(summary_msg, ", ");
    }
    log_message(summary_msg, NULL);
    
    // State speichern
    json_object* history = json_object_object_get(state, "sync_history");
    if (!history) {
        history = json_object_new_array();
        json_object_object_add(state, "sync_history", history);
    }
    
    json_object* sync_result = json_object_new_object();
    json_object_object_add(sync_result, "timestamp", json_object_new_string("TODO"));
    
    json_object* results_obj = json_object_new_object();
    json_object_object_add(results_obj, "synced_to_git", json_object_new_int(synced_to_git_count));
    json_object_object_add(results_obj, "synced_to_clawhub", json_object_new_int(synced_to_clawhub_count));
    json_object_object_add(results_obj, "updated_git", json_object_new_int(updated_git_count));
    json_object_object_add(results_obj, "updated_clawhub", json_object_new_int(updated_clawhub_count));
    json_object_object_add(results_obj, "no_change", json_object_new_int(no_change_count));
    json_object_object_add(results_obj, "errors", json_object_new_int(errors_count));
    
    json_object_object_add(sync_result, "results", results_obj);
    json_object_array_add(history, sync_result);
    
    // Nur letzte 100 Einträge behalten
    int history_len = json_object_array_length(history);
    if (history_len > 100) {
        json_object* new_history = json_object_new_array();
        for (int i = history_len - 100; i < history_len; i++) {
            json_object_array_add(new_history, json_object_array_get_idx(history, i));
        }
        json_object_object_del(state, "sync_history");
        json_object_object_add(state, "sync_history", new_history);
    }
    
    save_state(state);
    
    log_message("=== Sync Agent beendet ===\n", NULL);
    
    json_object_put(state);
}
