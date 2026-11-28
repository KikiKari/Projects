// abstraction-provenance: {"artifact_sha256": "4cb4be92540cb558d3733f4229037f488cd4a14448c2c12a901bf11fc40a04e1", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "c"}
// sync-local.ps1 — portiert nach c
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include <time.h>

#define MAX_BUFFER 1024
#define MAX_COMMAND 2048

// Globale Konfigurationsvariablen
char branch[256] = "claud/onboarding-persistent-sandbox-vjfmcx";
int interval_seconds = 20;
char compose_file[256] = "docker-compose.dev.yml";
int once_flag = 0;

void log_message(const char *msg) {
    time_t now;
    time(&now);
    struct tm *local = localtime(&now);
    printf("[%02d:%02d:%02d] %s\n", local->tm_hour, local->tm_min, local->tm_sec, msg);
    fflush(stdout);
}

int execute_command(const char *command, char *output, size_t output_size) {
    FILE *fp;
    int status;
    
    fp = popen(command, "r");
    if (fp == NULL) {
        perror("Fehler beim Ausführen des Befehls");
        return -1;
    }
    
    if (output != NULL) {
        fgets(output, output_size, fp);
        // Entferne Zeilenumbrüche am Ende
        char *newline = strchr(output, '\n');
        if (newline) *newline = '\0';
    }
    
    status = pclose(fp);
    return WEXITSTATUS(status);
}

void invoke_compose(char **args, int arg_count) {
    char command[MAX_COMMAND];
    snprintf(command, sizeof(command), "docker compose -f %s", compose_file);
    
    for (int i = 0; i < arg_count; i++) {
        strncat(command, " ", sizeof(command) - strlen(command) - 1);
        strncat(command, args[i], sizeof(command) - strlen(command) - 1);
    }
    
    int result = system(command);
    if (result != 0) {
        char warn_msg[512];
        snprintf(warn_msg, sizeof(warn_msg), 
                 "WARNUNG: docker compose Befehl fehlgeschlagen (Exit %d)", result >> 8);
        log_message(warn_msg);
    }
}

int file_in_list(const char *filename, const char **list, int list_size) {
    for (int i = 0; i < list_size; i++) {
        if (strcmp(filename, list[i]) == 0) {
            return 1;
        }
    }
    return 0;
}

int match_backend_pattern(const char *filename) {
    return (strncmp(filename, "backend/Dockerfile", 18) == 0) ||
           (strncmp(filename, "backend/requirements", 20) == 0 && 
            strstr(filename, ".txt") != NULL);
}

int main(int argc, char *argv[]) {
    // Parameterverarbeitung
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-Branch") == 0 && i + 1 < argc) {
            strncpy(branch, argv[++i], sizeof(branch) - 1);
        } else if (strcmp(argv[i], "-IntervalSeconds") == 0 && i + 1 < argc) {
            interval_seconds = atoi(argv[++i]);
        } else if (strcmp(argv[i], "-ComposeFile") == 0 && i + 1 < argc) {
            strncpy(compose_file, argv[++i], sizeof(compose_file) - 1);
        } else if (strcmp(argv[i], "-Once") == 0) {
            once_flag = 1;
        }
    }

    // In das Repository-Verzeichnis wechseln (angenommen: ein Verzeichnis höher als das Skript)
    chdir("..");

    char current_branch[MAX_BUFFER];
    char fetch_cmd[MAX_COMMAND];
    char local_commit[MAX_BUFFER];
    char remote_commit[MAX_BUFFER];

    // Sicherstellen, dass der Ziel-Branch ausgecheckt ist
    execute_command("git rev-parse --abbrev-ref HEAD", current_branch, sizeof(current_branch));
    
    if (strcmp(current_branch, branch) != 0) {
        char switch_msg[512];
        snprintf(switch_msg, sizeof(switch_msg), 
                 "Wechsle von '%s' auf '%s' ...", current_branch, branch);
        log_message(switch_msg);

        char fetch_branch_cmd[MAX_COMMAND];
        snprintf(fetch_branch_cmd, sizeof(fetch_branch_cmd), "git fetch origin %s", branch);
        execute_command(fetch_branch_cmd, NULL, 0);

        char switch_cmd[MAX_COMMAND];
        snprintf(switch_cmd, sizeof(switch_cmd), "git switch %s 2>/dev/null", branch);
        int switch_result = system(switch_cmd);
        
        if (WEXITSTATUS(switch_result) != 0) {
            char create_switch_cmd[MAX_COMMAND];
            snprintf(create_switch_cmd, sizeof(create_switch_cmd), 
                     "git switch -c %s --track \"origin/%s\"", branch, branch);
            int create_result = system(create_switch_cmd);
            
            if (WEXITSTATUS(create_result) != 0) {
                fprintf(stderr, "Branch '%s' konnte nicht ausgecheckt werden.\n", branch);
                exit(1);
            }
        }
    }

    char active_msg[512];
    snprintf(active_msg, sizeof(active_msg), 
             "Sync aktiv: origin/%s -> . (Intervall %ds, Compose: %s)",
             branch, interval_seconds, compose_file);
    log_message(active_msg);

    while (1) {
        snprintf(fetch_cmd, sizeof(fetch_cmd), "git fetch origin %s --quiet", branch);
        int fetch_result = system(fetch_cmd);
        
        if (WEXITSTATUS(fetch_result) != 0) {
            char fail_msg[256];
            snprintf(fail_msg, sizeof(fail_msg), 
                     "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in %ds", interval_seconds);
            log_message(fail_msg);
        } else {
            execute_command("git rev-parse HEAD", local_commit, sizeof(local_commit));
            char remote_ref[MAX_BUFFER];
            snprintf(remote_ref, sizeof(remote_ref), "origin/%s", branch);
            execute_command(remote_ref, remote_commit, sizeof(remote_commit));

            // Entferne Zeilenumbrüche
            char *newline = strchr(local_commit, '\n');
            if (newline) *newline = '\0';
            newline = strchr(remote_commit, '\n');
            if (newline) *newline = '\0';

            if (strcmp(local_commit, remote_commit) != 0) {
                char is_ancestor_cmd[MAX_COMMAND];
                snprintf(is_ancestor_cmd, sizeof(is_ancestor_cmd), 
                         "git merge-base --is-ancestor %s %s", local_commit, remote_commit);
                
                int ancestor_result = system(is_ancestor_cmd);
                if (WEXITSTATUS(ancestor_result) != 0) {
                    log_message("ACHTUNG: Lokaler Stand ist von origin/%s abgewichen "
                               "(lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.");
                } else {
                    char diff_cmd[MAX_COMMAND];
                    snprintf(diff_cmd, sizeof(diff_cmd), 
                             "git diff --name-only %s..%s", local_commit, remote_commit);
                    
                    FILE *fp = popen(diff_cmd, "r");
                    if (!fp) {
                        perror("Fehler beim Ausführen von git diff");
                        continue;
                    }

                    char changed_files[100][MAX_BUFFER]; // Maximal 100 geänderte Dateien
                    int file_count = 0;
                    
                    while (fgets(changed_files[file_count], MAX_BUFFER, fp) && file_count < 100) {
                        // Entferne Zeilenumbrüche
                        char *newline_ptr = strchr(changed_files[file_count], '\n');
                        if (newline_ptr) *newline_ptr = '\0';
                        file_count++;
                    }
                    pclose(fp);

                    char merge_cmd[MAX_COMMAND];
                    snprintf(merge_cmd, sizeof(merge_cmd), 
                             "git merge --ff-only %s --quiet", remote_commit);
                    system(merge_cmd);

                    char update_msg[256];
                    snprintf(update_msg, sizeof(update_msg), 
                             "Aktualisiert %.7s -> %.7s (%d Datei(en))", 
                             local_commit, remote_commit, file_count);
                    log_message(update_msg);

                    int frontend_deps_changed = 0;
                    int backend_image_changed = 0;
                    int compose_changed = 0;

                    const char *frontend_deps[] = {"package.json", "package-lock.json"};
                    
                    for (int i = 0; i < file_count; i++) {
                        if (file_in_list(changed_files[i], frontend_deps, 2)) {
                            frontend_deps_changed = 1;
                        }
                        if (match_backend_pattern(changed_files[i])) {
                            backend_image_changed = 1;
                        }
                        if (strcmp(changed_files[i], compose_file) == 0) {
                            compose_changed = 1;
                        }
                    }

                    if (compose_changed) {
                        log_message("Compose-Datei geändert — erzeuge Dev-Stack neu ...");
                        char *compose_args[] = {"up", "-d"};
                        invoke_compose(compose_args, 2);
                    }
                    
                    if (backend_image_changed) {
                        log_message("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu ...");
                        char *compose_args[] = {"up", "-d", "--build", "backend"};
                        invoke_compose(compose_args, 4);
                    }
                    
                    if (frontend_deps_changed) {
                        log_message("Frontend-Dependencies geändert — starte Frontend neu "
                                   "(npm install läuft im Container) ...");
                        char *compose_args[] = {"restart", "frontend"};
                        invoke_compose(compose_args, 2);
                    }
                    
                    if (!(compose_changed || backend_image_changed || frontend_deps_changed)) {
                        log_message("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                    }
                }
            }
        }

        if (once_flag) break;
        sleep(interval_seconds);
    }

    return 0;
}
