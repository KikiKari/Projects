// abstraction-provenance: {"artifact_sha256": "55c9e87c64e4660e52b90d204adc75fb636a6908a4e5d486bacf677caaa7a603", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "c"}
// secret-scan.mjs — portiert nach c
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <regex.h>
#include <libgen.h>

#define MAX_PATH 4096
#define MAX_CONTENT 2000000
#define MAX_FINDINGS 1000

const char *skipped[] = {
    "node_modules",
    ".next",
    ".git",
    ".pytest_cache",
    "__pycache__",
    "media-production/raw",
    "media-production/private",
    NULL
};

const char *patterns[] = {
    "sk-(proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}",
    "(nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}",
    "ELEVENLABS_API_KEY\\s*=\\s*[\"']?[A-Za-z0-9]{20,}",
    "WAVESPEED_API_KEY\\s*=\\s*[\"']?[A-Za-z0-9]{20,}",
    NULL
};

char findings[MAX_FINDINGS][MAX_PATH];
int finding_count = 0;

int is_skipped(const char *relative_path) {
    for (int i = 0; skipped[i] != NULL; i++) {
        if (strcmp(relative_path, skipped[i]) == 0) {
            return 1;
        }
        
        size_t len = strlen(skipped[i]);
        if (strncmp(relative_path, skipped[i], len) == 0 && 
            (relative_path[len] == '/' || relative_path[len] == '\0')) {
            return 1;
        }
        
        char *token = strtok(strdup(relative_path), "/");
        while (token != NULL) {
            if (strcmp(token, skipped[i]) == 0) {
                free(token);
                return 1;
            }
            token = strtok(NULL, "/");
        }
    }
    return 0;
}

int is_env_file(const char *filename) {
    if (strcmp(filename, ".env") == 0) return 1;
    if (strncmp(filename, ".env.", 5) == 0 && strcmp(filename, ".env.example") != 0) return 1;
    return 0;
}

int matches_pattern(const char *content, const char *pattern_str) {
    regex_t regex;
    int ret = regcomp(&regex, pattern_str, REG_EXTENDED);
    if (ret) {
        regfree(&regex);
        return 0;
    }
    
    ret = regexec(&regex, content, 0, NULL, 0);
    regfree(&regex);
    return ret == 0;
}

void add_finding(const char *path) {
    for (int i = 0; i < finding_count; i++) {
        if (strcmp(findings[i], path) == 0) {
            return;
        }
    }
    
    if (finding_count < MAX_FINDINGS) {
        strcpy(findings[finding_count], path);
        finding_count++;
    }
}

int scan_file(const char *filepath, const char *relative_path) {
    FILE *file = fopen(filepath, "rb");
    if (!file) return 0;
    
    fseek(file, 0, SEEK_END);
    long file_size = ftell(file);
    fseek(file, 0, SEEK_SET);
    
    if (file_size >= MAX_CONTENT) {
        fclose(file);
        return 0;
    }
    
    char *content = malloc(file_size + 1);
    if (!content) {
        fclose(file);
        return 0;
    }
    
    fread(content, 1, file_size, file);
    content[file_size] = '\0';
    fclose(file);
    
    for (int i = 0; patterns[i] != NULL; i++) {
        if (matches_pattern(content, patterns[i])) {
            add_finding(relative_path);
            break;
        }
    }
    
    free(content);
    return 0;
}

int walk_directory(const char *base_path, const char *relative_base) {
    DIR *dir = opendir(base_path);
    if (!dir) return -1;
    
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        char full_path[MAX_PATH];
        snprintf(full_path, sizeof(full_path), "%s/%s", base_path, entry->d_name);
        
        char rel_path[MAX_PATH];
        if (strlen(relative_base) == 0) {
            strcpy(rel_path, entry->d_name);
        } else {
            snprintf(rel_path, sizeof(rel_path), "%s/%s", relative_base, entry->d_name);
        }
        
        if (is_env_file(entry->d_name) || is_skipped(rel_path)) {
            continue;
        }
        
        struct stat statbuf;
        if (stat(full_path, &statbuf) == -1) {
            continue;
        }
        
        if (S_ISDIR(statbuf.st_mode)) {
            walk_directory(full_path, rel_path);
        } else if (statbuf.st_size < 2000000) {
            scan_file(full_path, rel_path);
        }
    }
    
    closedir(dir);
    return 0;
}

int main(int argc, char *argv[]) {
    char current_dir[MAX_PATH];
    if (getcwd(current_dir, sizeof(current_dir)) == NULL) {
        fprintf(stderr, "Fehler beim Ermitteln des aktuellen Verzeichnisses\n");
        return 1;
    }
    
    char base_path[MAX_PATH];
    snprintf(base_path, sizeof(base_path), "%s/..", current_dir);
    
    walk_directory(base_path, "");
    
    if (finding_count > 0) {
        fprintf(stderr, "Secret-Scan fehlgeschlagen: ");
        for (int i = 0; i < finding_count; i++) {
            if (i > 0) fprintf(stderr, ", ");
            fprintf(stderr, "%s", findings[i]);
        }
        fprintf(stderr, "\n");
        return 1;
    }
    
    printf("Secret-Scan bestanden.\n");
    return 0;
}
