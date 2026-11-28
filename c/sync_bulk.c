// abstraction-provenance: {"artifact_sha256": "470c4de0a3cbbd533ae44f10e2819cb286e04b4a029e8995f3bd026d7bea9249", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "c"}
// sync_bulk.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
#define GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"

typedef struct {
    char **synced;
    char **skipped;
    char **failed;
    int synced_count;
    int skipped_count;
    int failed_count;
} Results;

void log(const char *message, const char *level) {
    if (level) {
        printf("%s: %s\n", level, message);
    } else {
        printf("%s\n", message);
    }
}

int validate_skill(const char *path) {
    // Placeholder function, replace with actual validation logic
    return 1;
}

int sync_to_git(const char *skill, int dry_run) {
    // Placeholder function, replace with actual sync logic
    if (dry_run) {
        log("Dry run: Syncing to Git", NULL);
    } else {
        log("Syncing to Git", NULL);
    }
    return 1;
}

int sync_to_clawhub(const char *skill, int dry_run) {
    // Placeholder function, replace with actual sync logic
    if (dry_run) {
        log("Dry run: Syncing to ClawHub", NULL);
    } else {
        log("Syncing to ClawHub", NULL);
    }
    return 1;
}

time_t get_max_mtime(const char *dir_path) {
    DIR *dir;
    struct dirent *entry;
    struct stat statbuf;
    time_t max_mtime =0;

    dir = opendir(dir_path);
    if (!dir) {
        perror("opendir");
        return 0;
    }

    while ((entry = readdir(dir)) != NULL) {
        char path[1024];
        snprintf(path, sizeof(path), "%s/%s", dir_path, entry->d_name);

        if (stat(path, &statbuf) == -1) {
            perror("stat");
            continue;
        }

        if (S_ISDIR(statbuf.st_mode)) {
            if (strcmp(entry->d_name, ".") != 0 && strcmp(entry->d_name, "..") != 0) {
                time_t subdir_mtime = get_max_mtime(path);
                if (subdir_mtime > max_mtime) {
                    max_mtime = subdir_mtime;
                }
            }
        } else if (S_ISREG(statbuf.st_mode)) {
            if (max_mtime < statbuf.st_mtime) {
                max_mtime = statbuf.st_mtime;
            }
        }
    }

    closedir(dir);
    return max_mtime;
}

void sync_all_skills(int dry_run) {
    DIR *clawhub_dir, *git_dir;
    struct dirent *entry;
    Results results = {NULL, NULL, NULL, 0, 0, 0};

    clawhub_dir = opendir(CLAWHUB_DIR);
    git_dir = opendir(GIT_DIR);

    if (clawhub_dir) {
        while ((entry = readdir(clawhub_dir)) != NULL) {
            if (entry->d_name[0] != '.') {
                char path[1024];
                snprintf(path, sizeof(path), "%s/%s", CLAWHUB_DIR, entry->d_name);
                struct stat statbuf;
                if (stat(path, &statbuf) == 0 && S_ISDIR(statbuf.st_mode)) {
                    // Add to skills list
                }
            }
        }
        closedir(clawhub_dir);
    }

    if (git_dir) {
        while ((entry = readdir(git_dir)) != NULL) {
            if (entry->d_name[0] != '.') {
                char path[1024];
                snprintf(path, sizeof(path), "%s/%s", GIT_DIR, entry->d_name);
                struct stat statbuf;
                if (stat(path, &statbuf) == 0 && S_ISDIR(statbuf.st_mode)) {
                    // Add to skills list
                }
            }
        }
        closedir(git_dir);
    }

    log("Bulk Sync: Skills found", NULL);

    // Placeholder for skills list
    const char *skills[] = {"skill1", "skill2"};
    int num_skills = sizeof(skills) / sizeof(skills[0]);

    for (int i = 0; i < num_skills; i++) {
        const char *skill = skills[i];
        char clawhub_path[1024];
        char git_path[1024];
        snprintf(clawhub_path, sizeof(clawhub_path), "%s/%s", CLAWHUB_DIR, skill);
        snprintf(git_path, sizeof(git_path), "%s/%s", GIT_DIR, skill);

        struct stat clawhub_stat, git_stat;
        int clawhub_exists = stat(clawhub_path, &clawhub_stat) == 0 && S_ISDIR(clawhub_stat.st_mode);
        int git_exists = stat(git_path, &git_stat) == 0&& S_ISDIR(git_stat.st_mode);

        if (clawhub_exists && !git_exists) {
            if (validate_skill(clawhub_path)) {
                log("Syncing to Git...", NULL);
                if (sync_to_git(skill, dry_run)) {
                    results.synced = realloc(results.synced, sizeof(char *) * (results.synced_count + 1));
                    results.synced[results.synced_count++] = strdup("→ Git");
                } else {
                    results.failed = realloc(results.failed, sizeof(char *) * (results.failed_count + 1));
                    results.failed[results.failed_count++] = strdup(skill);
                }
            } else {
                results.skipped = realloc(results.skipped, sizeof(char *) * (results.skipped_count + 1));
                results.skipped[results.skipped_count++] = strdup("(validation failed)");
            }
        } else if (!clawhub_exists && git_exists) {
            if (validate_skill(git_path)) {
                log("Syncing to ClawHub...", NULL);
                if (sync_to_clawhub(skill, dry_run)) {
                    results.synced = realloc(results.synced, sizeof(char *) * (results.synced_count + 1));
                    results.synced[results.synced_count++] = strdup("→ ClawHub");
                } else {
                    results.failed = realloc(results.failed, sizeof(char *) * (results.failed_count + 1));
                    results.failed[results.failed_count++] = strdup(skill);
                }
            } else {
                results.skipped = realloc(results.skipped, sizeof(char *) * (results.skipped_count + 1));
                results.skipped[results.skipped_count++] = strdup("(validation failed)");
            }
        } else if (clawhub_exists && git_exists) {
            time_t clawhub_mtime = get_max_mtime(clawhub_path);
            time_t git_mtime = get_max_mtime(git_path);

            if (abs(clawhub_mtime - git_mtime) > 60) {
                if (clawhub_mtime > git_mtime) {
                    log("Updating in Git...", NULL);
                    if (sync_to_git(skill, dry_run)) {
                        results.synced = realloc(results.synced, sizeof(char *) * (results.synced_count + 1));
                        results.synced[results.synced_count++] = strdup("→ Git (update)");
                    } else {
                        results.failed = realloc(results.failed, sizeof(char *) * (results.failed_count + 1));
                        results.failed[results.failed_count++] = strdup(skill);
                    }
                } else {
                    log("Updating in ClawHub...", NULL);
                    if (sync_to_clawhub(skill, dry_run)) {
                        results.synced = realloc(results.synced, sizeof(char *) * (results.synced_count + 1));
                        results.synced[results.synced_count++] = strdup("→ ClawHub (update)");
                    } else {
                        results.failed = realloc(results.failed, sizeof(char *) * (results.failed_count + 1));
                        results.failed[results.failed_count++] = strdup(skill);
                    }
                }
            } else {
                results.skipped = realloc(results.skipped, sizeof(char *) * (results.skipped_count + 1));
                results.skipped[results.skipped_count++] = strdup("(already synced)");
            }
        }
    }

    printf("\n============================================================\n");
    printf("Bulk Sync %s - Zusammenfassung\n", dry_run ? "DRY-RUN" : "EXECUTED");
    printf("============================================================\n");
    printf("✅ Synchronisiert: %d\n", results.synced_count);
    for (int i = 0; i < results.synced_count; i++) {
        printf("   - %s\n", results.synced[i]);
    }
    printf("\n⏭️  Übersprungen: %d\n", results.skipped_count);
    if (results.skipped_count <= 10) {
        for (int i = 0; i < results.skipped_count; i++) {
            printf("   - %s\n", results.skipped[i]);
        }
    } else {
        printf("   - %d Skills (bereits synchron oder Validierung fehlgeschlagen)\n", results.skipped_count);
    }
    printf("\n❌ Fehlgeschlagen: %d\n", results.failed_count);
    for (int i = 0; i < results.failed_count; i++) {
        printf("   - %s\n", results.failed[i]);
    }
    printf("============================================================\n");

    // Free allocated memory
    for (int i = 0; i < results.synced_count; i++) {
        free(results.synced[i]);
    }
    free(results.synced);
    for (int i = 0; i < results.skipped_count; i++) {
        free(results.skipped[i]);
    }
    free(results.skipped);
    for (int i = 0; i < results.failed_count; i++) {
        free(results.failed[i]);
    }
    free(results.failed);
}

int main(int argc, char *argv[]) {
    int dry_run = 0;
    int execute =0;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--dry-run") == 0) {
            dry_run = 1;
        } else if (strcmp(argv[i], "--execute") == 0) {
            execute = 1;
        }
    }

    if (!dry_run && !execute) {
        printf("Bitte --dry-run oder --execute angeben\n");
        return 1;
    }

    sync_all_skills(dry_run);
    return 0;
}
