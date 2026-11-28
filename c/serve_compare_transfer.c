// abstraction-provenance: {"artifact_sha256": "a7584226368e86de68cda349820ec7d8ef525aa1de3c7cfb2ad8f18d02b24c29", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "c"}
// serve_compare_transfer.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <dirent.h>
#include <errno.h>
#include <libgen.h>

#define COMPARE_DIR "/home/openclaw/.openclaw/workspace/vscode/compare"
#define TRANSFER_DIR "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
#define HOST_IP "152.53.145.65"
#define PORT "80"

// Function to check if a file exists
int file_exists(const char *path) {
    struct stat buffer;
    return (stat(path, &buffer) == 0);
}

// Function to get absolute path
char* get_absolute_path(const char *path) {
    char *abs_path = realpath(path, NULL);
    return abs_path;
}

// Comparison function for qsort
int compare_strings(const void *a, const void *b) {
    return strcmp(*(const char **)a, *(const char **)b);
}

// Function to get files from directory
char** get_files_from_dir(const char *dir_path, const char *self_path, int *count) {
    DIR *dir;
    struct dirent *entry;
    char **files = NULL;
    int file_count = 0;
    int capacity = 10;
    
    // Allocate initial memory
    files = malloc(capacity * sizeof(char*));
    if (!files) {
        perror("malloc");
        exit(EXIT_FAILURE);
    }
    
    dir = opendir(dir_path);
    if (!dir) {
        perror("opendir");
        free(files);
        return NULL;
    }
    
    while ((entry = readdir(dir)) != NULL) {
        // Skip . and ..
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
            continue;
            
        // Build full path
        char full_path[PATH_MAX];
        snprintf(full_path, sizeof(full_path), "%s/%s", dir_path, entry->d_name);
        
        // Check if it's a regular file and not this executable
        struct stat statbuf;
        if (stat(full_path, &statbuf) == 0 && S_ISREG(statbuf.st_mode)) {
            // Check if it's not the self path
            if (strcmp(full_path, self_path) != 0) {
                // Reallocate if needed
                if (file_count >= capacity) {
                    capacity *= 2;
                    char **temp = realloc(files, capacity * sizeof(char*));
                    if (!temp) {
                        perror("realloc");
                        // Free previously allocated strings
                        for (int i = 0; i < file_count; i++) {
                            free(files[i]);
                        }
                        free(files);
                        closedir(dir);
                        exit(EXIT_FAILURE);
                    }
                    files = temp;
                }
                
                // Allocate and copy string
                files[file_count] = malloc(strlen(full_path) + 1);
                if (!files[file_count]) {
                    perror("malloc");
                    // Free previously allocated strings
                    for (int i = 0; i < file_count; i++) {
                        free(files[i]);
                    }
                    free(files);
                    closedir(dir);
                    exit(EXIT_FAILURE);
                }
                strcpy(files[file_count], full_path);
                file_count++;
            }
        }
    }
    
    closedir(dir);
    
    // Sort the files
    qsort(files, file_count, sizeof(char*), compare_strings);
    
    *count = file_count;
    return files;
}

// Function to free allocated file list
void free_file_list(char **files, int count) {
    if (files) {
        for (int i = 0; i < count; i++) {
            free(files[i]);
        }
        free(files);
    }
}

// Function to start HTTP server using Python
void start_http_server(const char *directory, const char *port) {
    if (chdir(directory) != 0) {
        perror("chdir");
        exit(EXIT_FAILURE);
    }
    
    printf("\nServer auf Port %s aktiv. Beenden mit STRG+C.\n\n", port);
    
    // Execute Python HTTP server
    execlp("python3", "python3", "-m", "http.server", port, "--bind", "0.0.0.0", (char *)NULL);
    
    // If execlp returns, it failed
    perror("execlp");
    exit(EXIT_FAILURE);
}

int main() {
    // Get self path
    char self_path_real[PATH_MAX];
    ssize_t len = readlink("/proc/self/exe", self_path_real, sizeof(self_path_real)-1);
    if (len != -1) {
        self_path_real[len] = '\0';
    } else {
        fprintf(stderr, "Konnte Pfad des Skripts nicht ermitteln\n");
        exit(EXIT_FAILURE);
    }
    
    // Get files from compare directory
    int file_count;
    char **files = get_files_from_dir(COMPARE_DIR, self_path_real, &file_count);
    
    if (file_count == 0) {
        printf("Keine Dateien in %s gefunden.\n", COMPARE_DIR);
        free_file_list(files, file_count);
        exit(EXIT_FAILURE);
    }
    
    printf("\nBereitgestellte Dateien aus %s:\n", COMPARE_DIR);
    for (int i = 0; i < file_count; i++) {
        char *filename = basename(strdup(files[i])); // strdup because basename may modify input
        printf("- %s\n", filename);
        free(filename);
    }
    
    printf("\nCopy/Paste auf anderem Gateway (Download nach %s):\n", TRANSFER_DIR);
    for (int i = 0; i < file_count; i++) {
        char *filename = basename(strdup(files[i])); // strdup because basename may modify input
        printf("curl -fL --retry 3 --connect-timeout 10 -o %s/%s http://%s:%s/%s\n", 
               TRANSFER_DIR, filename, HOST_IP, PORT, filename);
        free(filename);
    }
    
    // Start HTTP server
    start_http_server(COMPARE_DIR, PORT);
    
    // Cleanup (won't be reached due to exec)
    free_file_list(files, file_count);
    return 0;
}
