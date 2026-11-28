// abstraction-provenance: {"artifact_sha256": "e06f59582a16792b0ff75b88630a5df1d5908ba46f1635f1a898af9fad131f2b", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "c"}
// sync-local.sh — portiert nach c
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include <time.h>
#include <libgen.h>

#define BUFFER_SIZE 1024

char *BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx";
int INTERVAL = 20;
char *COMPOSE_FILE = "docker-compose.dev.yml";
int ONCE = 0;

void log_message(const char *format, ...) {
    time_t now;
    struct tm *tm_info;
    char buffer[20];
    
    time(&now);
    tm_info = localtime(&now);
    strftime(buffer, sizeof(buffer), "%H:%M:%S", tm_info);
    
    va_list args;
    va_start(args, format);
    printf("[%s] ", buffer);
    vprintf(format, args);
    printf("\n");
    va_end(args);
    fflush(stdout);
}

int execute_command(const char *command, char *output, size_t output_size) {
    FILE *fp;
    int status;
    
    fp = popen(command, "r");
    if (fp == NULL) {
        return -1;
    }
    
    if (output != NULL) {
        fgets(output, output_size, fp);
        // Remove trailing newline
        size_t len = strlen(output);
        if (len > 0 && output[len-1] == '\n') {
            output[len-1] = '\0';
        }
    }
    
    status = pclose(fp);
    return WEXITSTATUS(status);
}

void compose(const char *args) {
    char command[BUFFER_SIZE];
    int result;
    
    snprintf(command, sizeof(command), "docker compose -f \"%s\" %s", COMPOSE_FILE, args);
    result = system(command);
    if (result != 0) {
        log_message("WARNUNG: docker compose %s fehlgeschlagen", args);
    }
}

int file_exists_in_list(const char *filename, const char *file_list) {
    char *list_copy = strdup(file_list);
    char *token = strtok(list_copy, "\n");
    int found = 0;
    
    while (token != NULL) {
        if (strcmp(token, filename) == 0) {
            found = 1;
            break;
        }
        token = strtok(NULL, "\n");
    }
    
    free(list_copy);
    return found;
}

int main(int argc, char *argv[]) {
    int i;
    char cwd[BUFFER_SIZE];
    char current_branch[BUFFER_SIZE];
    char local_rev[BUFFER_SIZE];
    char remote_rev[BUFFER_SIZE];
    char changed_files[BUFFER_SIZE * 10]; // Buffer for multiple file names
    char command[BUFFER_SIZE];
    int result;
    
    // Parse command line arguments
    for (i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--branch") == 0 && i + 1 < argc) {
            BRANCH = argv[i + 1];
            i++;
        } else if (strcmp(argv[i], "--interval") == 0 && i + 1 < argc) {
            INTERVAL = atoi(argv[i + 1]);
            i++;
        } else if (strcmp(argv[i], "--once") == 0) {
            ONCE = 1;
        } else {
            fprintf(stderr, "Unbekannte Option: %s\n", argv[i]);
            return 1;
        }
    }
    
    // Change to script directory
    if (getcwd(cwd, sizeof(cwd)) != NULL) {
        char *dir = dirname(dirname(argv[0]));
        chdir(dir);
    }
    
    // Get current branch
    FILE *fp = popen("git rev-parse --abbrev-ref HEAD", "r");
    if (fp != NULL) {
        if (fgets(current_branch, sizeof(current_branch), fp) != NULL) {
            // Remove trailing newline
            size_t len = strlen(current_branch);
            if (len > 0 && current_branch[len-1] == '\n') {
                current_branch[len-1] = '\0';
            }
        }
        pclose(fp);
    }
    
    // Switch branch if needed
    if (strcmp(current_branch, BRANCH) != 0) {
        log_message("Wechsle von '%s' auf '%s' …", current_branch, BRANCH);
        snprintf(command, sizeof(command), "git fetch origin \"%s\"", BRANCH);
        system(command);
        
        snprintf(command, sizeof(command), "git switch \"%s\" 2>/dev/null", BRANCH);
        result = system(command);
        if (result != 0) {
            snprintf(command, sizeof(command), "git switch -c \"%s\" --track \"origin/%s\"", BRANCH, BRANCH);
            system(command);
        }
    }
    
    log_message("Sync aktiv: origin/%s -> %s (Intervall %ds, Compose: %s)", 
                BRANCH, getcwd(cwd, sizeof(cwd)), INTERVAL, COMPOSE_FILE);
    
    // Main loop
    while (1) {
        // Fetch from origin
        snprintf(command, sizeof(command), "git fetch origin \"%s\" --quiet", BRANCH);
        result = system(command);
        
        if (result != 0) {
            log_message("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in %ds", INTERVAL);
        } else {
            // Get local and remote revisions
            FILE *fp_local = popen("git rev-parse HEAD", "r");
            if (fp_local != NULL) {
                fgets(local_rev, sizeof(local_rev), fp_local);
                // Remove trailing newline
                size_t len = strlen(local_rev);
                if (len > 0 && local_rev[len-1] == '\n') {
                    local_rev[len-1] = '\0';
                }
                pclose(fp_local);
            }
            
            snprintf(command, sizeof(command), "git rev-parse \"origin/%s\"", BRANCH);
            FILE *fp_remote = popen(command, "r");
            if (fp_remote != NULL) {
                fgets(remote_rev, sizeof(remote_rev), fp_remote);
                // Remove trailing newline
                size_t len = strlen(remote_rev);
                if (len > 0 && remote_rev[len-1] == '\n') {
                    remote_rev[len-1] = '\0';
                }
                pclose(fp_remote);
            }
            
            // Check if revisions differ
            if (strcmp(local_rev, remote_rev) != 0) {
                // Check if merge is possible
                snprintf(command, sizeof(command), "git merge-base --is-ancestor \"%s\" \"%s\"", local_rev, remote_rev);
                result = system(command);
                
                if (result != 0) {
                    log_message("ACHTUNG: Lokaler Stand von origin/%s abgewichen — kein automatischer Merge, bitte manuell auflösen.", BRANCH);
                } else {
                    // Get changed files
                    snprintf(command, sizeof(command), "git diff --name-only \"%s..%s\"", local_rev, remote_rev);
                    FILE *fp_changed = popen(command, "r");
                    if (fp_changed != NULL) {
                        size_t total_read = 0;
                        size_t bytes_read;
                        while (total_read < sizeof(changed_files) - 1 && 
                               (bytes_read = fread(changed_files + total_read, 1, sizeof(changed_files) - total_read - 1, fp_changed)) > 0) {
                            total_read += bytes_read;
                        }
                        changed_files[total_read] = '\0';
                        pclose(fp_changed);
                    }
                    
                    // Perform fast-forward merge
                    snprintf(command, sizeof(command), "git merge --ff-only \"%s\" --quiet", remote_rev);
                    system(command);
                    
                    // Count lines in changed files
                    int line_count = 0;
                    char *temp = strdup(changed_files);
                    char *token = strtok(temp, "\n");
                    while (token != NULL) {
                        line_count++;
                        token = strtok(NULL, "\n");
                    }
                    free(temp);
                    
                    log_message("Aktualisiert %.7s -> %.7s (%d Datei(en))", local_rev, remote_rev, line_count);
                    
                    int needs_none = 1;
                    
                    // Check for compose file changes
                    if (file_exists_in_list(COMPOSE_FILE, changed_files)) {
                        log_message("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                        compose("up -d");
                        needs_none = 0;
                    }
                    
                    // Check for backend changes
                    char *backend_files[] = {"backend/Dockerfile", "backend/requirements.txt", "backend/requirements-dev.txt"};
                    int backend_changed = 0;
                    for (i = 0; i < 3; i++) {
                        if (file_exists_in_list(backend_files[i], changed_files)) {
                            backend_changed = 1;
                            break;
                        }
                    }
                    
                    if (backend_changed) {
                        log_message("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                        compose("up -d --build backend");
                        needs_none = 0;
                    }
                    
                    // Check for frontend dependency changes
                    char *frontend_files[] = {"package.json", "package-lock.json"};
                    int frontend_changed = 0;
                    for (i = 0; i < 2; i++) {
                        if (file_exists_in_list(frontend_files[i], changed_files)) {
                            frontend_changed = 1;
                            break;
                        }
                    }
                    
                    if (frontend_changed) {
                        log_message("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                        compose("restart frontend");
                        needs_none = 0;
                    }
                    
                    if (needs_none) {
                        log_message("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                    }
                }
            }
        }
        
        if (ONCE) {
            break;
        }
        
        sleep(INTERVAL);
    }
    
    return 0;
}
