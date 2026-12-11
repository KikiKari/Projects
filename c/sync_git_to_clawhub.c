// abstraction-provenance: {"artifact_sha256": "a72b47eec2c565980049cef01ea0718362476df5528ed64b7aa6474b0770c3b7", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "c"}
// sync_git_to_clawhub.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <dirent.h>
#include <unistd.h>

/* Loggt eine Nachricht auf stdout. */
static void log_msg(const char *msg) {
    printf("%s\n", msg);
    fflush(stdout);
}

/* Prueft, ob ein Pfad existiert. */
static int path_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0;
}

/* Kopiert eine einzelne Datei. */
static int copy_file(const char *src, const char *dst) {
    FILE *in = fopen(src, "rb");
    if (!in) {
        return -1;
    }
    FILE *out = fopen(dst, "wb");
    if (!out) {
        fclose(in);
        return -1;
    }
    char buf[8192];
    size_t n;
    while ((n = fread(buf, 1, sizeof(buf), in)) > 0) {
        if (fwrite(buf, 1, n, out) != n) {
            fclose(in);
            fclose(out);
            return -1;
        }
    }
    fclose(in);
    fclose(out);
    return 0;
}

/* Kopiert ein Verzeichnis rekursiv. */
static int copy_dir(const char *src, const char *dst) {
    mkdir(dst, 0755);
    DIR *d = opendir(src);
    if (!d) {
        return -1;
    }
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (strcmp(e->d_name, ".") == 0 || strcmp(e->d_name, "..") == 0) {
            continue;
        }
        char sp[4096];
        char dp[4096];
        snprintf(sp, sizeof(sp), "%s/%s", src, e->d_name);
        snprintf(dp, sizeof(dp), "%s/%s", dst, e->d_name);
        struct stat st;
        if (stat(sp, &st) != 0) {
            continue;
        }
        if (S_ISDIR(st.st_mode)) {
            copy_dir(sp, dp);
        } else if (S_ISREG(st.st_mode)) {
            copy_file(sp, dp);
        }
    }
    closedir(d);
    return 0;
}

/* Synchronisiert ein Repository zu ClawHub. */
static void sync_to_clawhub(const char *repo, int dry_run) {
    const char *git_path = "/home/openclaw/.openclaw/workspace/git";
    const char *clawhub_path = "/home/openclaw/.openclaw/workspace/clawhub";
    char src[4096];
    char dst[4096];
    snprintf(src, sizeof(src), "%s/%s", git_path, repo);
    snprintf(dst, sizeof(dst), "%s/%s", clawhub_path, repo);
    if (dry_run) {
        printf("[dry-run] %s -> %s\n", src, dst);
        return;
    }
    mkdir(clawhub_path, 0755);
    copy_dir(src, dst);
}

int main(void) {
    /* Nur aktive Skill-Repositories synchronisieren. */
    const char *git_repos[] = {
        "sub-agents-utils",
        "multi-nodes-utils",
    };
    const char *git_path = "/home/openclaw/.openclaw/workspace/git";
    size_t count = sizeof(git_repos) / sizeof(git_repos[0]);
    for (size_t i = 0; i < count; i++) {
        const char *repo = git_repos[i];
        char path[4096];
        snprintf(path, sizeof(path), "%s/%s", git_path, repo);
        if (path_exists(path)) {
            char msg[4096];
            snprintf(msg, sizeof(msg), "Syncing %s from Git to ClawHub...", repo);
            log_msg(msg);
            sync_to_clawhub(repo, 0);
            snprintf(msg, sizeof(msg), "\xE2\x9C\x85 %s synced to ClawHub", repo);
            log_msg(msg);
        }
    }
    return 0;
}
