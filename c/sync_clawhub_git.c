// abstraction-provenance: {"artifact_sha256": "d71aed4d821e8e9699880a4414e75fee54d09f6c50cd5872995d102f78cea252", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "c"}
// sync_clawhub_git.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dirent.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <errno.h>
#include <unistd.h>
#include <getopt.h>
#include <sha256.h>

#define MAX_PATH_LEN 4096
#define MAX_LINE_LEN 1024

// Konfiguration
static const char *CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
static const char *GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
static const char *BACKUP_DIR = "/home/openclaw/.openclaw/workspace/backups/sync";
static const char *LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log";

// Hilfsfunktionen für Pfade
static void join_path(char *dest, size_t size, const char *a, const char *b) {
    snprintf(dest, size, "%s/%s", a, b);
}

// Logging
static void log_message(const char *message, const char *level) {
    time_t now = time(NULL);
    struct tm *tm_info = localtime(&now);
    char timestamp[32];
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S", tm_info);
    
    char entry[MAX_LINE_LEN];
    snprintf(entry, sizeof(entry), "[%s] [%s] %s", timestamp, level, message);
    
    printf("%s\n", entry);
    
    FILE *f = fopen(LOG_FILE, "a");
    if (f) {
        fprintf(f, "%s\n", entry);
        fclose(f);
    }
}

// Validierung
static int validate_skill(const char *skill_dir) {
    char skill_md_path[MAX_PATH_LEN];
    join_path(skill_md_path, sizeof(skill_md_path), skill_dir, "SKILL.md");
    
    if (access(skill_md_path, F_OK) != 0) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Validation failed: %s missing SKILL.md", skill_dir);
        log_message(msg, "ERROR");
        return 0;
    }
    return 1;
}

// Backup
static int create_backup(const char *source, const char *skill_name) {
    time_t now = time(NULL);
    struct tm *tm_info = localtime(&now);
    char timestamp[32];
    strftime(timestamp, sizeof(timestamp), "%Y%m%d_%H%M%S", tm_info);
    
    char backup_path[MAX_PATH_LEN];
    snprintf(backup_path, sizeof(backup_path), "%s/%s_%s", BACKUP_DIR, skill_name, timestamp);
    
    // Backup verzeichnis löschen falls es existiert
    if (access(backup_path, F_OK) == 0) {
        char cmd[MAX_LINE_LEN];
        snprintf(cmd, sizeof(cmd), "rm -rf \"%s\"", backup_path);
        if (system(cmd) != 0) {
            char msg[MAX_LINE_LEN];
            snprintf(msg, sizeof(msg), "Failed to remove existing backup %s", backup_path);
            log_message(msg, "ERROR");
            return 0;
        }
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Removed existing backup: %s", backup_path);
        log_message(msg, "INFO");
    }
    
    // Kopieren
    char cmd[MAX_LINE_LEN];
    snprintf(cmd, sizeof(cmd), "cp -a \"%s\" \"%s\"", source, backup_path);
    if (system(cmd) != 0) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Backup failed: %s", backup_path);
        log_message(msg, "ERROR");
        return 0;
    }
    
    char msg[MAX_LINE_LEN];
    snprintf(msg, sizeof(msg), "Backup created: %s", backup_path);
    log_message(msg, "INFO");
    return 1;
}

// Hash-Vergleich
static void compute_sha256(const char *file_path, char *hash_out) {
    FILE *f = fopen(file_path, "rb");
    if (!f) {
        hash_out[0] = '\0';
        return;
    }
    
    SHA256_CTX ctx;
    sha256_init(&ctx);
    
    unsigned char buffer[4096];
    size_t bytes;
    while ((bytes = fread(buffer, 1, sizeof(buffer), f)) > 0) {
        sha256_update(&ctx, buffer, bytes);
    }
    fclose(f);
    
    unsigned char digest[32];
    sha256_final(&ctx, digest);
    
    for (int i = 0; i < 32; i++) {
        sprintf(hash_out + (i * 2), "%02x", digest[i]);
    }
    hash_out[64] = '\0';
}

// Hilfsfunktion zum Kopieren eines Verzeichnisses (ohne .git)
static int copy_dir_recursive(const char *src, const char *dst, int dirs_exist_ok) {
    if (!dirs_exist_ok) {
        if (mkdir(dst, 0755) != 0 && errno != EEXIST) {
            char msg[MAX_LINE_LEN];
            snprintf(msg, sizeof(msg), "Failed to create directory %s: %s", dst, strerror(errno));
            log_message(msg, "ERROR");
            return -1;
        }
    }
    
    DIR *dir = opendir(src);
    if (!dir) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Failed to open directory %s: %s", src, strerror(errno));
        log_message(msg, "ERROR");
        return -1;
    }
    
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        if (strcmp(entry->d_name, ".git") == 0) continue;
        
        char src_path[MAX_PATH_LEN], dst_path[MAX_PATH_LEN];
        join_path(src_path, sizeof(src_path), src, entry->d_name);
        join_path(dst_path, sizeof(dst_path), dst, entry->d_name);
        
        struct stat st;
        if (stat(src_path, &st) != 0) continue;
        
        if (S_ISDIR(st.st_mode)) {
            if (mkdir(dst_path, 0755) != 0 && errno != EEXIST) {
                char msg[MAX_LINE_LEN];
                snprintf(msg, sizeof(msg), "Failed to create directory %s: %s", dst_path, strerror(errno));
                log_message(msg, "ERROR");
                closedir(dir);
                return -1;
            }
            if (copy_dir_recursive(src_path, dst_path, 1) != 0) {
                closedir(dir);
                return -1;
            }
        } else if (S_ISREG(st.st_mode)) {
            char copy_cmd[MAX_LINE_LEN];
            snprintf(copy_cmd, sizeof(copy_cmd), "cp \"%s\" \"%s\"", src_path, dst_path);
            if (system(copy_cmd) != 0) {
                char msg[MAX_LINE_LEN];
                snprintf(msg, sizeof(msg), "Failed to copy %s to %s", src_path, dst_path);
                log_message(msg, "ERROR");
                closedir(dir);
                return -1;
            }
        }
    }
    closedir(dir);
    return 0;
}

// Sync Richtung ClawHub → Git
static int sync_to_git(const char *skill_name, int dry_run) {
    char source[MAX_PATH_LEN], target[MAX_PATH_LEN];
    join_path(source, sizeof(source), CLAWHUB_DIR, skill_name);
    join_path(target, sizeof(target), GIT_DIR, skill_name);
    
    if (!validate_skill(source)) return 0;
    
    // Backup vor Änderungen (nur wenn target existiert)
    if (!dry_run && access(target, F_OK) == 0) {
        if (!create_backup(target, skill_name)) return 0;
    }
    
    // Änderungen erkennen
    int change_count = 0;
    char changes[1024][MAX_LINE_LEN]; // max 1024 Änderungen
    
    DIR *dir = opendir(source);
    if (!dir) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Failed to open source directory %s", source);
        log_message(msg, "ERROR");
        return 0;
    }
    
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        
        char src_path[MAX_PATH_LEN], tgt_path[MAX_PATH_LEN];
        join_path(src_path, sizeof(src_path), source, entry->d_name);
        join_path(tgt_path, sizeof(tgt_path), target, entry->d_name);
        
        struct stat st;
        if (stat(src_path, &st) != 0) continue;
        
        if (S_ISDIR(st.st_mode)) {
            // Verzeichnisse rekursiv durchlaufen
            DIR *subdir = opendir(src_path);
            if (!subdir) continue;
            
            struct dirent *subentry;
            while ((subentry = readdir(subdir)) != NULL) {
                if (strcmp(subentry->d_name, ".") == 0 || strcmp(subentry->d_name, "..") == 0) continue;
                
                char sub_src_path[MAX_PATH_LEN], sub_tgt_path[MAX_PATH_LEN];
                join_path(sub_src_path, sizeof(sub_src_path), src_path, subentry->d_name);
                join_path(sub_tgt_path, sizeof(sub_tgt_path), tgt_path, subentry->d_name);
                
                struct stat sub_st;
                if (stat(sub_src_path, &sub_st) != 0) continue;
                
                if (S_ISREG(sub_st.st_mode)) {
                    char rel_path[MAX_PATH_LEN];
                    snprintf(rel_path, sizeof(rel_path), "%s/%s", entry->d_name, subentry->d_name);
                    
                    if (access(sub_tgt_path, F_OK) != 0) {
                        snprintf(changes[change_count], sizeof(changes[change_count]), "ADD %s", rel_path);
                        change_count++;
                    } else {
                        char src_hash[65], tgt_hash[65];
                        compute_sha256(sub_src_path, src_hash);
                        compute_sha256(sub_tgt_path, tgt_hash);
                        if (strcmp(src_hash, tgt_hash) != 0) {
                            snprintf(changes[change_count], sizeof(changes[change_count]), "UPDATE %s", rel_path);
                            change_count++;
                        }
                    }
                }
            }
            closedir(subdir);
        } else if (S_ISREG(st.st_mode)) {
            if (access(tgt_path, F_OK) != 0) {
                snprintf(changes[change_count], sizeof(changes[change_count]), "ADD %s", entry->d_name);
                change_count++;
            } else {
                char src_hash[65], tgt_hash[65];
                compute_sha256(src_path, src_hash);
                compute_sha256(tgt_path, tgt_hash);
                if (strcmp(src_hash, tgt_hash) != 0) {
                    snprintf(changes[change_count], sizeof(changes[change_count]), "UPDATE %s", entry->d_name);
                    change_count++;
                }
            }
        }
    }
    closedir(dir);
    
    // Dry-Run Report
    if (dry_run) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "DRY-RUN: %s - %d changes", skill_name, change_count);
        log_message(msg, "INFO");
        for (int i = 0; i < change_count; i++) {
            log_message(changes[i], "INFO");
        }
        return 1;
    }
    
    // Echte Synchronisation
    char msg[MAX_LINE_LEN];
    snprintf(msg, sizeof(msg), "SYNC: %s - Applying %d changes", skill_name, change_count);
    log_message(msg, "INFO");
    
    if (access(target, F_OK) == 0) {
        if (copy_dir_recursive(source, target, 1) != 0) {
            log_message("SYNC failed during copy", "ERROR");
            return 0;
        }
    } else {
        if (copy_dir_recursive(source, target, 0) != 0) {
            log_message("SYNC failed during copy", "ERROR");
            return 0;
        }
    }
    
    snprintf(msg, sizeof(msg), "SYNC: %s - Complete", skill_name);
    log_message(msg, "INFO");
    return 1;
}

// Sync Richtung Git → ClawHub
static int sync_to_clawhub(const char *skill_name, int dry_run) {
    char source[MAX_PATH_LEN], target[MAX_PATH_LEN];
    join_path(source, sizeof(source), GIT_DIR, skill_name);
    join_path(target, sizeof(target), CLAWHUB_DIR, skill_name);
    
    if (!validate_skill(source)) return 0;
    
    // Backup vor Änderungen (nur wenn target existiert)
    if (!dry_run && access(target, F_OK) == 0) {
        if (!create_backup(target, skill_name)) return 0;
    }
    
    // Änderungen erkennen
    int change_count = 0;
    char changes[1024][MAX_LINE_LEN]; // max 1024 Änderungen
    
    DIR *dir = opendir(source);
    if (!dir) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "Failed to open source directory %s", source);
        log_message(msg, "ERROR");
        return 0;
    }
    
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        
        char src_path[MAX_PATH_LEN], tgt_path[MAX_PATH_LEN];
        join_path(src_path, sizeof(src_path), source, entry->d_name);
        join_path(tgt_path, sizeof(tgt_path), target, entry->d_name);
        
        struct stat st;
        if (stat(src_path, &st) != 0) continue;
        
        if (S_ISDIR(st.st_mode)) {
            // Verzeichnisse rekursiv durchlaufen
            DIR *subdir = opendir(src_path);
            if (!subdir) continue;
            
            struct dirent *subentry;
            while ((subentry = readdir(subdir)) != NULL) {
                if (strcmp(subentry->d_name, ".") == 0 || strcmp(subentry->d_name, "..") == 0) continue;
                
                char sub_src_path[MAX_PATH_LEN], sub_tgt_path[MAX_PATH_LEN];
                join_path(sub_src_path, sizeof(sub_src_path), src_path, subentry->d_name);
                join_path(sub_tgt_path, sizeof(sub_tgt_path), tgt_path, subentry->d_name);
                
                struct stat sub_st;
                if (stat(sub_src_path, &sub_st) != 0) continue;
                
                if (S_ISREG(sub_st.st_mode)) {
                    char rel_path[MAX_PATH_LEN];
                    snprintf(rel_path, sizeof(rel_path), "%s/%s", entry->d_name, subentry->d_name);
                    
                    if (access(sub_tgt_path, F_OK) != 0) {
                        snprintf(changes[change_count], sizeof(changes[change_count]), "ADD %s", rel_path);
                        change_count++;
                    } else {
                        char src_hash[65], tgt_hash[65];
                        compute_sha256(sub_src_path, src_hash);
                        compute_sha256(sub_tgt_path, tgt_hash);
                        if (strcmp(src_hash, tgt_hash) != 0) {
                            snprintf(changes[change_count], sizeof(changes[change_count]), "UPDATE %s", rel_path);
                            change_count++;
                        }
                    }
                }
            }
            closedir(subdir);
        } else if (S_ISREG(st.st_mode)) {
            if (access(tgt_path, F_OK) != 0) {
                snprintf(changes[change_count], sizeof(changes[change_count]), "ADD %s", entry->d_name);
                change_count++;
            } else {
                char src_hash[65], tgt_hash[65];
                compute_sha256(src_path, src_hash);
                compute_sha256(tgt_path, tgt_hash);
                if (strcmp(src_hash, tgt_hash) != 0) {
                    snprintf(changes[change_count], sizeof(changes[change_count]), "UPDATE %s", entry->d_name);
                    change_count++;
                }
            }
        }
    }
    closedir(dir);
    
    // Dry-Run Report
    if (dry_run) {
        char msg[MAX_LINE_LEN];
        snprintf(msg, sizeof(msg), "DRY-RUN: %s - %d changes", skill_name, change_count);
        log_message(msg, "INFO");
        for (int i = 0; i < change_count; i++) {
            log_message(changes[i], "INFO");
        }
        return 1;
    }
    
    // Echte Synchronisation
    char msg[MAX_LINE_LEN];
    snprintf(msg, sizeof(msg), "SYNC: %s - Applying %d changes", skill_name, change_count);
    log_message(msg, "INFO");
    
    if (access(target, F_OK) == 0) {
        if (copy_dir_recursive(source, target, 1) != 0) {
            log_message("SYNC failed during copy", "ERROR");
            return 0;
        }
    } else {
        if (copy_dir_recursive(source, target, 0) != 0) {
            log_message("SYNC failed during copy", "ERROR");
            return 0;
        }
    }
    
    snprintf(msg, sizeof(msg), "SYNC: %s - Complete", skill_name);
    log_message(msg, "INFO");
    return 1;
}

// Hilfsfunktion zum Erstellen von Verzeichnissen
static int ensure_dir(const char *path) {
    struct stat st;
    if (stat(path, &st) != 0) {
        if (mkdir(path, 0755) != 0) {
            char msg[MAX_LINE_LEN];
            snprintf(msg, sizeof(msg), "Failed to create directory %s: %s", path, strerror(errno));
            log_message(msg, "ERROR");
            return 0;
        }
    }
    return 1;
}

// Hauptfunktion
int main(int argc, char *argv[]) {
    // Verzeichnisse erstellen
    ensure_dir(GIT_DIR);
    ensure_dir(BACKUP_DIR);
    ensure_dir(LOG_FILE);
    
    // Argumente parsen
    char *skill_name = NULL;
    char *direction = NULL;
    int dry_run = 0;
    int force = 0;
    
    static struct option long_options[] = {
        {"skill", required_argument, 0, 's'},
        {"direction", required_argument, 0, 'd'},
        {"dry-run", no_argument, 0, 'r'},
        {"force", no_argument, 0, 'f'},
        {0, 0, 0, 0}
    };
    
    int opt;
    while ((opt = getopt_long(argc, argv, "s:d:rf", long_options, NULL)) != -1) {
        switch (opt) {
            case 's':
                skill_name = optarg;
                break;
            case 'd':
                direction = optarg;
                break;
            case 'r':
                dry_run = 1;
                break;
            case 'f':
                force = 1;
                break;
            default:
                fprintf(stderr, "Usage: %s --skill <name> --direction [to-git|to-clawhub] [--dry-run] [--force]\n", argv[0]);
                return 1;
        }
    }
    
    if (!skill_name || !direction) {
        fprintf(stderr, "Usage: %s --skill <name> --direction [to-git|to-clawhub] [--dry-run] [--force]\n", argv[0]);
        return 1;
    }
    
    char msg[MAX_LINE_LEN];
    snprintf(msg, sizeof(msg), "Starting sync: %s (%s)", skill_name, direction);
    log_message(msg, "INFO");
    
    int success;
    if (strcmp(direction, "to-git") == 0) {
        success = sync_to_git(skill_name, dry_run);
    } else if (strcmp(direction, "to-clawhub") == 0) {
        success = sync_to_clawhub(skill_name, dry_run);
    } else {
        snprintf(msg, sizeof(msg), "Invalid direction: %s", direction);
        log_message(msg, "ERROR");
        return 1;
    }
    
    if (!success) {
        log_message("Sync failed", "ERROR");
        return 1;
    }
    
    log_message("Sync completed", "INFO");
    return 0;
}
