// abstraction-provenance: {"artifact_sha256": "58bf1c24fe6b13a0fd4a0a08753f7bd0bbbdaf3e50158686c68f80d3c24c9782", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "java"}
// test_node3.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.concurrent.TimeUnit;

public class TestNode3 {
    public static void main(String[] args) {
        // Test Node 3 Connection
        System.setProperty("OPENCLAW_ALLOW_INSECURE_PRIVATE_WS", "1");
        System.out.println("Starting node connection test...");
        
        try {
            ProcessBuilder pb = new ProcessBuilder("/usr/local/bin/openclaw", "node", "run", "--host", "152.53.145.65", "--port", "18789");
            Process process = pb.start();
            
            // Start thread to consume process output
            Thread outputThread = new Thread(() -> {
                try (BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()))) {
                    String line;
                    while ((line = reader.readLine()) != null) {
                        System.out.println(line);
                    }
                } catch (Exception e) {
                    e.printStackTrace();
                }
            });
            
            outputThread.start();
            
            // Wait for process completion or timeout after 15 seconds
            boolean finished = process.waitFor(15, TimeUnit.SECONDS);
            if (!finished) {
                process.destroyForcibly();
                System.out.println("Process timed out and was terminated");
            }
            
            outputThread.join(1000); // Give output thread a moment to finish
            
            int exitCode = process.exitValue();
            System.out.println("Exit code: " + exitCode);
            
        } catch (Exception e) {
            System.err.println("Error running command: " + e.getMessage());
            e.printStackTrace();
            System.out.println("Exit code: 1");
        }
    }
}
