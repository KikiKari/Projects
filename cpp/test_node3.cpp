// abstraction-provenance: {"artifact_sha256": "d5b71b0bd66a2ab32969e9944de140bad0d78d6cacf5fbe35bc252ab35270c3b", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "cpp"}
// test_node3.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <cstdlib>
#include <unistd.h>
#include <sys/wait.h>
#include <signal.h>

// Test Node 3 Connection
void timeout_handler(int sig) {
    // Timeout handler - does nothing, just to interrupt sleep
}

int main() {
    // Set environment variable
    setenv("OPENCLAW_ALLOW_INSECURE_PRIVATE_WS", "1", 1);
    
    std::cout << "Starting node connection test..." << std::endl;
    
    // Set up timeout handling
    signal(SIGALRM, timeout_handler);
    alarm(15);
    
    // Execute the command
    int result = system("/usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789 2>&1");
    
    // Cancel alarm
    alarm(0);
    
    // Get exit code
    int exit_code;
    if (WIFEXITED(result)) {
        exit_code = WEXITSTATUS(result);
    } else {
        exit_code = result;
    }
    
    std::cout << "Exit code: " << exit_code << std::endl;
    
    return exit_code;
}
