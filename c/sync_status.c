// abstraction-provenance: {"artifact_sha256": "178b80400f295f9a80d1b572b4747ac09a6e55db205938b9502a3657acd9781b", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "c"}
// sync_status.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <time.h>
#include <errno.h>
#include <limits.h>
#include <unistd.h>

#define MAX_SKILLS 1024
#define MAX_NAME_LEN 256
#define MAX_PATH_LEN 512

typedef struct {
    char name[MAX_NAME_LEN];
    int in_clawhub;
    int in_git;
    int has_git_repo;
    char status[32];
    char clawhub_mtime[32];
    char git_mtime[32];
} SkillStatus;

typedef struct {
    SkillStatus items[MAX_SKILLS];
    int count;
} SkillList;

// Hilfsfunktion: Prüft, ob ein Verzeichnis existiert
int dir_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0 && S_ISDIR(st.st_mode);
}

// Hilfsfunktion: Prüft, ob eine Datei existiert
int file_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0 && S_ISREG(st.st_mode);
}

// Hilfsfunktion: Prüft, ob ein Verzeichnis .git enthält
int has_git_dir(const char *path) {
    char git_path[MAX_PATH_LEN];
    snprintf(git_path, sizeof(git_path), "%s/.git", path);
    return dir_exists(git_path);
}

// Hilfsfunktion: Ermittelt die neueste Modifikationszeit rekursiv
double get_latest_mtime(const char *dir_path, int exclude_git) {
    DIR *dir;
    struct dirent *entry;
    char path[MAX_PATH_LEN];
    double max_mtime = 0.0;
    struct stat st;

    dir = opendir(dir_path);
    if (!dir) return 0.0;

    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
            continue;

        snprintf(path, sizeof(path), "%s/%s", dir_path, entry->d_name);

        if (stat(path, &st) != 0) continue;

        if (S_ISDIR(st.st_mode)) {
            double mtime = get_latest_mtime(path, exclude_git);
            if (mtime > max_mtime) max_mtime = mtime;
        } else if (S_ISREG(st.st_mode)) {
            if (exclude_git && strstr(path, "/.git/") != NULL)
                continue;
            if (st.st_mtime > max_mtime)
                max_mtime = st.st_mtime;
        }
    }
    closedir(dir);
    return max_mtime;
}

// Hilfsfunktion: Wandelt Timestamp in formatierten String um
void format_time(time_t t, char *buf, size_t size) {
    struct tm *tm_info = localtime(&t);
    strftime(buf, size, "%Y-%m-%d %H:%M:%S", tm_info);
}

// Prüft Status eines Skills
SkillStatus check_skill_status(const char *skill_name) {
    SkillStatus status;
    memset(&status, 0, sizeof(status));
    strncpy(status.name, skill_name, MAX_NAME_LEN - 1);

    char clawhub_path[MAX_PATH_LEN], git_path[MAX_PATH_LEN];
    snprintf(clawhub_path, sizeof(clawhub_path), "/home/openclaw/.openclaw/workspace/skills/%s", skill_name);
    snprintf(git_path, sizeof(git_path), "/home/openclaw/.openclaw/workspace/git/skills/%s", skill_name);

    status.in_clawhub = dir_exists(clawhub_path);
    status.in_git = dir_exists(git_path);
    status.has_git_repo = status.in_git && has_git_dir(git_path);

    strncpy(status.status, "unknown", sizeof(status.status) - 1);

    if (status.in_clawhub && !status.in_git) {
        strncpy(status.status, "only_clawhub", sizeof(status.status) - 1);
    } else if (status.in_git && !status.in_clawhub) {
        strncpy(status.status, "only_git", sizeof(status.status) - 1);
    } else if (status.in_clawhub && status.in_git) {
        double clawhub_mtime = get_latest_mtime(clawhub_path, 0);
        double git_mtime = get_latest_mtime(git_path, 1);

        if (clawhub_mtime > 0) {
            time_t t = (time_t)clawhub_mtime;
            format_time(t, status.clawhub_mtime, sizeof(status.clawhub_mtime));
        }
        if (git_mtime > 0) {
            time_t t = (time_t)git_mtime;
            format_time(t, status.git_mtime, sizeof(status.git_mtime));
        }

        double diff = clawhub_mtime - git_mtime;
        if (diff < 0) diff = -diff;

        if (diff < 60) {
            strncpy(status.status, "synced", sizeof(status.status) - 1);
        } else if (clawhub_mtime > git_mtime) {
            strncpy(status.status, "clawhub_newer", sizeof(status.status) - 1);
        } else {
            strncpy(status.status, "git_newer", sizeof(status.status) - 1);
        }
    }

    return status;
}

// Hilfsfunktion: Fügt Skill zur passenden Kategorie hinzu
void add_to_category(SkillList *list, const SkillStatus *status) {
    if (list->count < MAX_SKILLS) {
        list->items[list->count++] = *status;
    }
}

// Hilfsfunktion: Holt Skill-Namen aus Verzeichnis
void collect_skills_from_dir(const char *dir_path, SkillList *list) {
    DIR *dir = opendir(dir_path);
    if (!dir) return;

    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;

        char path[MAX_PATH_LEN];
        snprintf(path, sizeof(path), "%s/%s", dir_path, entry->d_name);

        struct stat st;
        if (stat(path, &st) == 0 && S_ISDIR(st.st_mode)) {
            // Prüfen, ob Name bereits existiert
            int found = 0;
            for (int i = 0; i < list->count; i++) {
                if (strcmp(list->items[i].name, entry->d_name) == 0) {
                    found = 1;
                    break;
                }
            }
            if (!found && list->count < MAX_SKILLS) {
                strncpy(list->items[list->count].name, entry->d_name, MAX_NAME_LEN - 1);
                list->count++;
            }
        }
    }
    closedir(dir);
}

// Hilfsfunktion: Sortiert Skill-Liste alphabetisch
void sort_skills(SkillList *list) {
    for (int i = 0; i < list->count - 1; i++) {
        for (int j = i + 1; j < list->count; j++) {
            if (strcmp(list->items[i].name, list->items[j].name) > 0) {
                SkillStatus tmp = list->items[i];
                list->items[i] = list->items[j];
                list->items[j] = tmp;
            }
        }
    }
}

// Hilfsfunktion: Liest letzte Sync-Zeit aus State-Datei
void read_last_sync_time(const char *state_file) {
    FILE *f = fopen(state_file, "r");
    if (!f) return;

    char line[1024];
    char last_time[64] = "";
    while (fgets(line, sizeof(line), f)) {
        // Sehr einfache JSON-Parsing: Suche nach "last_sync" und dann nach Zeitstempel
        if (strstr(line, "\"last_sync\"")) {
            // Nächste Zeile mit Zeitstempel suchen
            if (fgets(line, sizeof(line), f)) {
                char *p = strchr(line, '"');
                if (p) {
                    p++;
                    char *end = strchr(p, '"');
                    if (end) {
                        *end = '\0';
                        strncpy(last_time, p, sizeof(last_time) - 1);
                    }
                }
            }
        }
    }
    fclose(f);

    if (last_time[0] != '\0') {
        printf("📅 Letzter automatischer Sync: %s\n", last_time);
    }
}

int main() {
    printf("================================================================================\n");
    printf("ClawHub ↔ Git Sync Status\n");
    printf("================================================================================\n");

    // Aktuelle Zeit
    time_t now = time(NULL);
    char time_buf[32];
    format_time(now, time_buf, sizeof(time_buf));
    printf("Zeitpunkt: %s\n\n", time_buf);

    // Skills sammeln
    SkillList all_skills = {0};
    collect_skills_from_dir("/home/openclaw/.openclaw/workspace/skills", &all_skills);
    collect_skills_from_dir("/home/openclaw/.openclaw/workspace/git/skills", &all_skills);
    sort_skills(&all_skills);

    // Kategorien initialisieren
    SkillList synced = {0};
    SkillList clawhub_newer = {0};
    SkillList git_newer = {0};
    SkillList only_clawhub = {0};
    SkillList only_git = {0};
    SkillList error_list = {0};

    // Status für jeden Skill prüfen
    for (int i = 0; i < all_skills.count; i++) {
        SkillStatus status = check_skill_status(all_skills.items[i].name);

        if (strcmp(status.status, "synced") == 0) {
            add_to_category(&synced, &status);
        } else if (strcmp(status.status, "clawhub_newer") == 0) {
            add_to_category(&clawhub_newer, &status);
        } else if (strcmp(status.status, "git_newer") == 0) {
            add_to_category(&git_newer, &status);
        } else if (strcmp(status.status, "only_clawhub") == 0) {
            add_to_category(&only_clawhub, &status);
        } else if (strcmp(status.status, "only_git") == 0) {
            add_to_category(&only_git, &status);
        } else {
            add_to_category(&error_list, &status);
        }
    }

    // Ausgabe
    printf("📊 Gesamt: %d Skills\n\n", all_skills.count);

    // Synchronisiert
    if (synced.count > 0) {
        printf("✅ Synchronisiert (%d)\n", synced.count);
        for (int i = 0; i < synced.count; i++) {
            printf("   - %s\n", synced.items[i].name);
        }
        printf("\n");
    }

    // ClawHub neuer
    if (clawhub_newer.count > 0) {
        printf("🔄 ClawHub neuer (%d)\n", clawhub_newer.count);
        for (int i = 0; i < clawhub_newer.count; i++) {
            printf("   - %s (ClawHub: %s)\n", clawhub_newer.items[i].name, clawhub_newer.items[i].clawhub_mtime);
        }
        printf("\n");
    }

    // Git neuer
    if (git_newer.count > 0) {
        printf("🔄 Git neuer (%d)\n", git_newer.count);
        for (int i = 0; i < git_newer.count; i++) {
            printf("   - %s (Git: %s)\n", git_newer.items[i].name, git_newer.items[i].git_mtime);
        }
        printf("\n");
    }

    // Nur in ClawHub
    if (only_clawhub.count > 0) {
        printf("📦 Nur in ClawHub (%d)\n", only_clawhub.count);
        for (int i = 0; i < only_clawhub.count; i++) {
            printf("   - %s\n", only_clawhub.items[i].name);
        }
        printf("\n");
    }

    // Nur in Git
    if (only_git.count > 0) {
        printf("📁 Nur in Git (%d)\n", only_git.count);
        for (int i = 0; i < only_git.count; i++) {
            printf("   - %s\n", only_git.items[i].name);
        }
        printf("\n");
    }

    // Fehler
    if (error_list.count > 0) {
        printf("❌ Fehler (%d)\n", error_list.count);
        for (int i = 0; i < error_list.count; i++) {
            printf("   - %s\n", error_list.items[i].name);
        }
        printf("\n");
    }

    // State-File Info
    read_last_sync_time("/home/openclaw/.openclaw/workspace/db/sync_state.json");

    printf("================================================================================\n");

    return 0;
}
