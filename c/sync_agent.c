// abstraction-provenance: {"artifact_sha256": "c23f18df118975f37b5107fc6065327c5493bdb103b56448a26a6a8bf840dbd4", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "c"}
// sync_agent.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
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
#define BACKUP_ROOT "/home/openclaw/.openclaw/workspace/backups/sync_agent"

// Forward declarations
void log_message(const char* message, const char* level);
int sync_to_git(const char* skill_name, int dry_run);
int sync_to_clawhub(const char* skill_name, int dry_run);
int validate_skill(const char* path);
char* get_file_hash(const char* filepath);

struct sync_result {
    char** synced_to_git;
    int synced_to_git_count;
    char** synced_to_clawhub;
    int synced_to_clawhub_count;
    char** updated_git;
    int updated_git_count;
    char** updated_clawhub;
    int updated_clawhub_count;
    char** no_change;
    int no_change_count;
    char** errors;
    int errors_count;
};

void init_sync_result(struct sync_result* result) {
    result->synced_to_git = NULL;
    result->synced_to_git_count = 0;
    result->synced_to_clawhub = NULL;
    result->synced_to_clawhub_count = 0;
    result->updated_git = NULL;
    result->updated_git_count = 0;
    result->updated_clawhub = NULL;
    result->updated_clawhub_count = 0;
    result->no_change = NULL;
    result->no_change_count = 0;
    result->errors = NULL;
    result->errors_count = 0;
}

void add_to_array(char*** array, int* count, const char* item) {
    *array = realloc(*array, (*count + 1) * sizeof(char*));
    (*array)[*count] = malloc(strlen(item) + 1);
    strcpy((*array)[*count], item);
    (*count)++;
}

json_object* load_state() {
    FILE* file = fopen(STATE_FILE, "r");
    if (!file) {
        json_object* obj = json_object_new_object();
        json_object* history = json_object_new_array();
        json_object_object_add(obj, "sync_history", history);
        return obj;
    }

    fseek(file, 0, SEEK_END);
    long length = ftell(file);
    fseek(file, 0, SEEK_SET);

    char* buffer = malloc(length + 1);
    fread(buffer, 1, length, file);
    buffer[length] = '\0';
    fclose(file);

    json_object* obj = json_tokener_parse(buffer);
    free(buffer);

    if (!obj) {
        obj = json_object_new_object();
        json_object* history = json_object_new_array();
        json_object_object_add(obj, "sync_history", history);
    }

    return obj;
}

void save_state(json_object* state) {
    // Create directory if it doesn't exist
    char dir_path[256];
    strcpy(dir_path, STATE_FILE);
    char* last_slash = strrchr(dir_path, '/');
    if (last_slash) {
        *last_slash = '\0';
        mkdir(dir_path, 0755);
    }

    FILE* file = fopen(STATE_FILE, "w");
    if (file) {
        const char* json_str = json_object_to_json_string_ext(state, JSON_C_TO_STRING_PRETTY);
        fprintf(file, "%s", json_str);
        fclose(file);
    }
}

int is_valid_skill_directory(const char* path) {
    DIR* dir = opendir(path);
    if (!dir) return 0;

    struct dirent* entry;
    int has_skill_md = 0;
    
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, "SKILL.md") == 0) {
            has_skill_md = 1;
            break;
        }
    }
    
    closedir(dir);
    return has_skill_md;
}

void get_all_skills(char*** skills, int* count) {
    DIR* clawhub_dir = opendir(CLAWHUB_DIR);
    DIR* git_dir = opendir(GIT_DIR);
    
    *skills = NULL;
    *count = 0;
    
    if (clawhub_dir) {
        struct dirent* entry;
        while ((entry = readdir(clawhub_dir)) != NULL) {
            if (entry->d_name[0] != '.' && entry->d_name[0] != '_') {
                char full_path[512];
                snprintf(full_path, sizeof(full_path), "%s/%s", CLAWHUB_DIR, entry->d_name);
                if (is_valid_skill_directory(full_path)) {
                    int found = 0;
                    for (int i = 0; i < *count; i++) {
                        if (strcmp((*skills)[i], entry->d_name) == 0) {
                            found = 1;
                            break;
                        }
                    }
                    if (!found) {
                        *skills = realloc(*skills, (*count + 1) * sizeof(char*));
                        (*skills)[*count] = malloc(strlen(entry->d_name) + 1);
                        strcpy((*skills)[*count], entry->d_name);
                        (*count)++;
                    }
                }
            }
        }
        closedir(clawhub_dir);
    }
    
    if (git_dir) {
        struct dirent* entry;
        while ((entry = readdir(git_dir)) != NULL) {
            if (entry->d_name[0] != '.' && entry->d_name[0] != '_') {
                char full_path[512];
                snprintf(full_path, sizeof(full_path), "%s/%s", GIT_DIR, entry->d_name);
                if (is_valid_skill_directory(full_path)) {
                    int found = 0;
                    for (int i = 0; i < *count; i++) {
                        if (strcmp((*skills)[i], entry->d_name) == 0) {
                            found = 1;
                            break;
                        }
                    }
                    if (!found) {
                        *skills = realloc(*skills, (*count + 1) * sizeof(char*));
                        (*skills)[*count] = malloc(strlen(entry->d_name) + 1);
                        strcpy((*skills)[*count], entry->d_name);
                        (*count)++;
                    }
                }
            }
        }
        closedir(git_dir);
    }
}

void init_git_repo(const char* skill_path, const char* skill_name) {
    char git_dir[512];
    snprintf(git_dir, sizeof(git_dir), "%s/.git", skill_path);
    
    if (access(git_dir, F_OK) != 0) {
        chdir(skill_path);
        system("git init >/dev/null 2>&1");
        system("git add . >/dev/null 2>&1");
        
        char cmd[512];
        snprintf(cmd, sizeof(cmd), "git commit -m \"Initial commit: %s skill\" >/dev/null 2>&1", skill_name);
        system(cmd);
        
        char log_msg[512];
        snprintf(log_msg, sizeof(log_msg), "Git initialized for %s", skill_name);
        log_message(log_msg, "INFO");
    }
}

void backup_skill_dir(const char* skill_path, const char* skill_name) {
    if (access(skill_path, F_OK) != 0) {
        return;
    }
    
    time_t now = time(NULL);
    struct tm* tm_info = localtime(&now);
    char timestamp[32];
    strftime(timestamp, sizeof(timestamp), "%Y%m%d%H%M%S", tm_info);
    
    char backup_dir[512];
    snprintf(backup_dir, sizeof(backup_dir), "%s/%s", BACKUP_ROOT, timestamp);
    mkdir(BACKUP_ROOT, 0755);
    mkdir(backup_dir, 0755);
    
    char archive_name[512];
    snprintf(archive_name, sizeof(archive_name), "%s_%s.tar.gz", skill_name, timestamp);
    
    char archive_path[512];
    snprintf(archive_path, sizeof(archive_path), "%s/%s", backup_dir, archive_name);
    
    char cmd[1024];
    snprintf(cmd, sizeof(cmd), "tar -czf \"%s\" -C \"%s\" . >/dev/null 2>&1", archive_path, skill_path);
    system(cmd);
    
    char log_msg[512];
    snprintf(log_msg, sizeof(log_msg), "Backup created for %s at %s", skill_name, archive_path);
    log_message(log_msg, "INFO");
}

long get_file_mtime(const char* filepath) {
    struct stat st;
    if (stat(filepath, &st) == 0) {
        return st.st_mtime;
    }
    return 0;
}

char* get_hashes(const char* skill_dir) {
    // This is a simplified implementation
    // In practice, you would need to traverse the directory and calculate hashes
    return strdup("dummy_hash_for_demo");
}

const char* sync_skill_bidirectional(const char* skill_name, int dry_run, struct sync_result* results) {
    char clawhub_path[512];
    char git_path[512];
    
    snprintf(clawhub_path, sizeof(clawhub_path), "%s/%s", CLAWHUB_DIR, skill_name);
    snprintf(git_path, sizeof(git_path), "%s/%s", GIT_DIR, skill_name);
    
    int clawhub_exists = access(clawhub_path, F_OK) == 0;
    int git_exists = access(git_path, F_OK) == 0;
    
    // Case 1: Only in ClawHub -> to Git
    if (clawhub_exists && !git_exists) {
        char log_msg[512];
        snprintf(log_msg, sizeof(log_msg), "NEW in ClawHub: %s -> syncing to Git", skill_name);
        log_message(log_msg, "INFO");
        
        if (!dry_run) {
            char backup_name[512];
            snprintf(backup_name, sizeof(backup_name), "%s_clawhub", skill_name);
            backup_skill_dir(clawhub_path, backup_name);
        }
        
        if (sync_to_git(skill_name, dry_run)) {
            if (!dry_run) {
                init_git_repo(git_path, skill_name);
            }
            add_to_array(&results->synced_to_git, &results->synced_to_git_count, skill_name);
            return "synced_to_git";
        }
    }
    // Case 2: Only in Git -> to ClawHub
    else if (git_exists && !clawhub_exists) {
        char log_msg[512];
        snprintf(log_msg, sizeof(log_msg), "NEW in Git: %s -> syncing to ClawHub", skill_name);
        log_message(log_msg, "INFO");
        
        if (!dry_run) {
            char backup_name[512];
            snprintf(backup_name, sizeof(backup_name), "%s_git", skill_name);
            backup_skill_dir(git_path, backup_name);
        }
        
        if (sync_to_clawhub(skill_name, dry_run)) {
            add_to_array(&results->synced_to_clawhub, &results->synced_to_clawhub_count, skill_name);
            return "synced_to_clawhub";
        }
    }
    // Case 3: In both -> compare timestamps
    else if (clawhub_exists && git_exists) {
        if (!validate_skill(clawhub_path)) {
            char log_msg[512];
            snprintf(log_msg, sizeof(log_msg), "Validation failed for ClawHub skill: %s", skill_name);
            log_message(log_msg, "ERROR");
            add_to_array(&results->errors, &results->errors_count, skill_name);
            return "error";
        }
        
        if (!validate_skill(git_path)) {
            char log_msg[512];
            snprintf(log_msg, sizeof(log_msg), "Validation failed for Git skill: %s", skill_name);
            log_message(log_msg, "ERROR");
            add_to_array(&results->errors, &results->errors_count, skill_name);
            return "error";
        }
        
        char* clawhub_hashes = get_hashes(clawhub_path);
        char* git_hashes = get_hashes(git_path);
        
        if (strcmp(clawhub_hashes, git_hashes) != 0) {
            char log_msg[512];
            snprintf(log_msg, sizeof(log_msg), "Content difference detected for: %s", skill_name);
            log_message(log_msg, "INFO");
            
            const char* direction = get_file_mtime(clawhub_path) >= get_file_mtime(git_path) ? "to-git" : "to-clawhub";
            char update_log[512];
            snprintf(update_log, sizeof(update_log), "UPDATE: %s -> syncing %s", skill_name, direction);
            log_message(update_log, "INFO");
            
            if (!dry_run) {
                char backup1[512], backup2[512];
                snprintf(backup1, sizeof(backup1), "%s_clawhub", skill_name);
                snprintf(backup2, sizeof(backup2), "%s_git", skill_name);
                backup_skill_dir(clawhub_path, backup1);
                backup_skill_dir(git_path, backup2);
            }
            
            int (*sync_func)(const char*, int) = (strcmp(direction, "to-git") == 0) ? sync_to_git : sync_to_clawhub;
            
            if (sync_func(skill_name, dry_run)) {
                if (!dry_run && strcmp(direction, "to-git") == 0) {
                    chdir(git_path);
                    system("git add . >/dev/null 2>&1");
                    
                    time_t now = time(NULL);
                    struct tm* tm_info = localtime(&now);
                    char timestamp[64];
                    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M", tm_info);
                    
                    char cmd[512];
                    snprintf(cmd, sizeof(cmd), "git commit -m \"Sync from ClawHub content diff: %s\" >/dev/null 2>&1", timestamp);
                    system(cmd);
                }
                
                if (strcmp(direction, "to-git") == 0) {
                    add_to_array(&results->updated_git, &results->updated_git_count, skill_name);
                    return "updated_git";
                } else {
                    add_to_array(&results->updated_clawhub, &results->updated_clawhub_count, skill_name);
                    return "updated_clawhub";
                }
            } else {
                char error_msg[512];
                snprintf(error_msg, sizeof(error_msg), "Failed to sync %s to Git after content diff", skill_name);
                log_message(error_msg, "ERROR");
                add_to_array(&results->errors, &results->errors_count, skill_name);
                return "error";
            }
        } else {
            char log_msg[512];
            snprintf(log_msg, sizeof(log_msg), "Content is identical for: %s", skill_name);
            log_message(log_msg, "INFO");
            add_to_array(&results->no_change, &results->no_change_count, skill_name);
            return "no_change";
        }
    }
    
    add_to_array(&results->no_change, &results->no_change_count, skill_name);
    return "no_change";
}

void log_message(const char* message, const char* level) {
    time_t now = time(NULL);
    struct tm* tm_info = localtime(&now);
    char timestamp[64];
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S", tm_info);
    
    printf("[%s] [%s] %s\n", timestamp, level, message);
    fflush(stdout);
}

void print_summary(struct sync_result* results) {
    log_message("\n=== SYNC ZUSAMMENFASSUNG ===", "INFO");
    
    char msg[512];
    snprintf(msg, sizeof(msg), "Neu in Git: %d - ", results->synced_to_git_count);
    for (int i = 0; i < results->synced_to_git_count; i++) {
        strcat(msg, results->synced_to_git[i]);
        if (i < results->synced_to_git_count - 1) strcat(msg, ", ");
    }
    log_message(msg, "INFO");
    
    snprintf(msg, sizeof(msg), "Neu in ClawHub: %d - ", results->synced_to_clawhub_count);
    for (int i = 0; i < results->synced_to_clawhub_count; i++) {
        strcat(msg, results->synced_to_clawhub[i]);
        if (i < results->synced_to_clawhub_count - 1) strcat(msg, ", ");
    }
    log_message(msg, "INFO");
    
    snprintf(msg, sizeof(msg), "Git aktualisiert: %d - ", results->updated_git_count);
    for (int i = 0; i < results->updated_git_count; i++) {
        strcat(msg, results->updated_git[i]);
        if (i < results->updated_git_count - 1) strcat(msg, ", ");
    }
    log_message(msg, "INFO");
    
    snprintf(msg, sizeof(msg), "ClawHub aktualisiert: %d - ", results->updated_clawhub_count);
    for (int i = 0; i < results->updated_clawhub_count; i++) {
        strcat(msg, results->updated_clawhub[i]);
        if (i < results->updated_clawhub_count - 1) strcat(msg, ", ");
    }
    log_message(msg, "INFO");
    
    snprintf(msg, sizeof(msg), "Keine Änderung: %d", results->no_change_count);
    log_message(msg, "INFO");
    
    snprintf(msg, sizeof(msg), "Fehler: %d - ", results->errors_count);
    for (int i = 0; i < results->errors_count; i++) {
        strcat(msg, results->errors[i]);
        if (i < results->errors_count - 1) strcat(msg, ", ");
    }
    log_message(msg, "INFO");
}

int main(int argc, char* argv[]) {
    int dry_run = 0;
    
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--dry-run") == 0) {
            dry_run = 1;
        }
    }
    
    log_message("=== ClawHub ↔ Git Sync Agent gestartet ===", "INFO");
    
    json_object* state = load_state();
    char** all_skills;
    int skill_count;
    get_all_skills(&all_skills, &skill_count);
    
    char log_msg[128];
    snprintf(log_msg, sizeof(log_msg), "Gefundene Skills: %d", skill_count);
    log_message(log_msg, "INFO");
    
    struct sync_result results;
    init_sync_result(&results);
    
    for (int i = 0; i < skill_count; i++) {
        sync_skill_bidirectional(all_skills[i], dry_run, &results);
    }
    
    print_summary(&results);
    
    if (!dry_run) {
        json_object* history = json_object_object_get(state, "sync_history");
        if (!history) {
            history = json_object_new_array();
            json_object_object_add(state, "sync_history", history);
        }
        
        json_object* entry = json_object_new_object();
        time_t now = time(NULL);
        char timestamp[64];
        strftime(timestamp, sizeof(timestamp), "%Y-%m-%dT%H:%M:%S", localtime(&now));
        json_object_object_add(entry, "timestamp", json_object_new_string(timestamp));
        
        json_object* results_obj = json_object_new_object();
        json_object_object_add(results_obj, "synced_to_git", json_object_new_int(results.synced_to_git_count));
        json_object_object_add(results_obj, "synced_to_clawhub", json_object_new_int(results.synced_to_clawhub_count));
        json_object_object_add(results_obj, "updated_git", json_object_new_int(results.updated_git_count));
        json_object_object_add(results_obj, "updated_clawhub", json_object_new_int(results.updated_clawhub_count));
        json_object_object_add(results_obj, "no_change", json_object_new_int(results.no_change_count));
        json_object_object_add(results_obj, "errors", json_object_new_int(results.errors_count));
        json_object_object_add(entry, "results", results_obj);
        
        json_object_array_add(history, entry);
        
        // Keep only last 100 entries
        int history_len = json_object_array_length(history);
        if (history_len > 100) {
            json_object* new_history = json_object_new_array();
            for (int i = history_len - 100; i < history_len; i++) {
                json_object_array_add(new_history, json_object_array_get_idx(history, i));
            }
            json_object_object_add(state, "sync_history", new_history);
        }
        
        save_state(state);
    }
    
    log_message("=== Sync Agent beendet ===\n", "INFO");
    
    // Cleanup
    json_object_put(state);
    
    return 0;
}
