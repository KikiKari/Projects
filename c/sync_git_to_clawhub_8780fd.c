// abstraction-provenance: {"artifact_sha256": "83b065cc39b70d3f54269e2fd92f0c763f15826b2a12fd63b81f47dc72407df7", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "c"}
// sync_git_to_clawhub.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <dirent.h>
#include <errno.h>

#define GIT_PATH "/home/openclaw/.openclaw/workspace/git"
#define CLAWHUB_PATH "/home/openclaw/.openclaw/workspace/clawhub"

static void log_msg(const char *msg) {
    printf("%s\n", msg);
    fflush(stdout);
}

static int path_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0;
}

static int mkdir_p(const char *path) {
    char tmp[1024];
    size_t len = strlen(path);
    if (len == 0 || len >= sizeof(tmp)) return -1;
    memcpy(tmp, path, len + 1);
    if (tmp[len - 1] == '/') tmp[len - 1] = '\0';
    for (char *p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = '\0';
            if (mkdir(tmp, 0755) != 0 && errno != EEXIST) return -1;
            *p = '/';
        }
    }
    if (mkdir(tmp, 0755) != 0 && errno != EEXIST) return -1;
    return 0;
}

static int copy_file(const char *src, const char *dst) {
    FILE *in = fopen(src, "rb");
    if (!in) return -1;
    FILE *out = fopen(dst, "wb");
    if (!out) { fclose(in); return -1; }
    char buf[8192];
    size_t n;
    int rc = 0;
    while ((n = fread(buf, 1, sizeof(buf), in)) > 0) {
        if (fwrite(buf, 1, n, out) != n) { rc = -1; break; }
    }
    if (ferror(in)) rc = -1;
    fclose(in);
    if (fclose(out) != 0) rc = -1;
    return rc;
}

static int copy_dir_recursive(const char *src, const char *dst) {
    DIR *dir = opendir(src);
    if (!dir) return -1;
    if (mkdir_p(dst) != 0) { closedir(dir); return -1; }
    struct dirent *entry;
    int rc = 0;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        char src_path[2048], dst_path[2048];
        snprintf(src_path, sizeof(src_path), "%s/%s", src, entry->d_name);
        snprintf(dst_path, sizeof(dst_path), "%s/%s", dst, entry->d_name);
        struct stat st;
        if (stat(src_path, &st) != 0) { rc = -1; continue; }
        if (S_ISDIR(st.st_mode)) {
            if (copy_dir_recursive(src_path, dst_path) != 0) rc = -1;
        } else if (S_ISREG(st.st_mode)) {
            if (copy_file(src_path, dst_path) != 0) rc = -1;
        }
    }
    closedir(dir);
    return rc;
}

static int sync_to_clawhub(const char *repo, int dry_run) {
    char src[1024], dst[1024];
    snprintf(src, sizeof(src), "%s/%s", GIT_PATH, repo);
    snprintf(dst, sizeof(dst), "%s/%s", CLAWHUB_PATH, repo);
    if (dry_run) {
        char msg[1200];
        snprintf(msg, sizeof(msg), "[dry-run] Would sync %s -> %s", src, dst);
        log_msg(msg);
        return 0;
    }
    return copy_dir_recursive(src, dst);
}

int main(void) {
    const char *git_repos[] = {
        "abstractions-utils",
        "sub-agents-utils",
        "multi-nodes-utils",
        "Abstraktionen"
    };
    size_t n = sizeof(git_repos) / sizeof(git_repos[0]);
    for (size_t i = 0; i < n; i++) {
        const char *repo = git_repos[i];
        char path[1024];
        snprintf(path, sizeof(path), "%s/%s", GIT_PATH, repo);
        if (path_exists(path)) {
            char msg[1200];
            snprintf(msg, sizeof(msg), "Syncing %s from Git to ClawHub...", repo);
            log_msg(msg);
            if (strcmp(repo, "Abstraktionen") == 0) {
                continue;
            }
            sync_to_clawhub(repo, 0);
            snprintf(msg, sizeof(msg), "\xe2\x9c\x85 %s synced to ClawHub", repo);
            log_msg(msg);
        }
    }
    return 0;
}
