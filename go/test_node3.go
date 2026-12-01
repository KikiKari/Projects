// abstraction-provenance: {"artifact_sha256": "07caa0c0813a045e62c79706fb44163dd1dd08427833398e1e765d0a488d8bb6", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "go"}
// test_node3.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"syscall"
	"time"
)

// Test Node 3 Connection
func main() {
	// Export environment variable
	os.Setenv("OPENCLAW_ALLOW_INSECURE_PRIVATE_WS", "1")

	fmt.Println("Starting node connection test...")

	// Create context with timeout of 15 seconds
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()

	// Prepare the command
	cmd := exec.CommandContext(ctx, "/usr/local/bin/openclaw", "node", "run", "--host", "152.53.145.65", "--port", "18789")
	
	// Connect pipes for stdout and stderr
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	// Run the command
	err := cmd.Run()
	
	// Determine exit code
	exitCode := 0
	if err != nil {
		if exitError, ok := err.(*exec.ExitError); ok {
			// Get the exit status
			if status, ok := exitError.Sys().(syscall.WaitStatus); ok {
				exitCode = status.ExitStatus()
			}
		} else if ctx.Err() == context.DeadlineExceeded {
			// Timeout case
			exitCode = 124 // Standard timeout exit code
		} else {
			// Other errors
			exitCode = 1
		}
	}

	fmt.Printf("Exit code: %d\n", exitCode)
	os.Exit(exitCode)
}
