// abstraction-provenance: {"artifact_sha256": "1b63555cddd206c846de0ef24d71c0925ca567f5a83154e80c5924ce84727b2a", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "java"}
// setup-xvfb-node2.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;

public class SetupXvfbNode2 {

    public static void main(String[] args) {
        try {
            System.out.println("=== Xvfb + Chromium Setup für Node 2 ===");

            // Update & Install
            runCommand("sudo apt-get update");
            runCommand("sudo apt-get install -y xvfb chromium-browser chromium-chromedriver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils");

            // Xvfb Systemd Service erstellen
            String serviceContent = "[Unit]\n" +
                    "Description=X Virtual Framebuffer\n" +
                    "After=network.target\n\n" +
                    "[Service]\n" +
                    "Type=simple\n" +
                    "User=openclaw\n" +
                    "ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset\n" +
                    "Restart=always\n" +
                    "RestartSec=5\n\n" +
                    "[Install]\n" +
                    "WantedBy=multi-user.target";

            Files.write(Paths.get("/etc/systemd/system/xvfb.service"), serviceContent.getBytes());

            // Service aktivieren
            runCommand("sudo systemctl daemon-reload");
            runCommand("sudo systemctl enable xvfb");
            runCommand("sudo systemctl start xvfb");

            System.out.println("=== Xvfb läuft auf DISPLAY :99 ===");
            System.out.println("Chromium Version:");
            
            try {
                runCommand("chromium-browser --version");
            } catch (Exception e) {
                System.out.println("Chromium nicht gefunden");
            }

            System.out.println("=== Setup abgeschlossen ===");

        } catch (Exception e) {
            System.err.println("Fehler während der Installation: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void runCommand(String command) throws IOException, InterruptedException {
        ProcessBuilder pb = new ProcessBuilder(command.split(" "));
        pb.inheritIO();
        Process process = pb.start();
        int exitCode = process.waitFor();
        if (exitCode != 0) {
            throw new RuntimeException("Befehl fehlgeschlagen: " + command);
        }
    }
}
