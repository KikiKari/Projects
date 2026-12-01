// abstraction-provenance: {"artifact_sha256": "1fd8888fefbe4f0f644ca58b037ddc044b66d2268c89bf0b0e0b6cfb8e42a4fe", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "c"}
// test_node3.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>
#include <signal.h>
#include <errno.h>

#define TIMEOUT_SECONDS 15
#define COMMAND "/usr/local/bin/openclaw"
#define HOST "152.53.145.65"
#define PORT "18789"

// Signal-Handler für Timeout
void timeout_handler(int sig) {
    // Nichts tun, nur zum Unterbrechen von waitpid
}

int main() {
    // Test Node 3 Connection
    if (setenv("OPENCLAW_ALLOW_INSECURE_PRIVATE_WS", "1", 1) != 0) {
        perror("Failed to set environment variable");
        return 1;
    }
    
    printf("Starting node connection test...\n");
    fflush(stdout);
    
    // Kind-Prozess erstellen
    pid_t pid = fork();
    
    if (pid == -1) {
        perror("fork failed");
        return 1;
    }
    
    if (pid == 0) {
        // Kind-Prozess: Befehl ausführen
        execl(COMMAND, "openclaw", "node", "run", "--host", HOST, "--port", PORT, (char *)NULL);
        perror("execl failed"); // Wird nur erreicht, wenn execl fehlschlägt
        _exit(127);
    } else {
        // Elternprozess: Timeout-Logik
        signal(SIGALRM, timeout_handler);
        alarm(TIMEOUT_SECONDS);
        
        int status;
        pid_t result = waitpid(pid, &status, 0);
        
        // Alarm stoppen
        alarm(0);
        
        if (result == -1) {
            if (errno == EINTR) {
                // Timeout - Kind-Prozess töten
                kill(pid, SIGTERM);
                printf("Command timed out after %d seconds\n", TIMEOUT_SECONDS);
                printf("Exit code: 124\n");
                return 124;
            } else {
                perror("waitpid failed");
                return 1;
            }
        }
        
        // Exit-Code ermitteln
        int exit_code;
        if (WIFEXITED(status)) {
            exit_code = WEXITSTATUS(status);
        } else if (WIFSIGNALED(status)) {
            exit_code = 128 + WTERMSIG(status);
        } else {
            exit_code = 1;
        }
        
        printf("Exit code: %d\n", exit_code);
        return exit_code;
    }
}
