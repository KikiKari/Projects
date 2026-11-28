// abstraction-provenance: {"artifact_sha256": "48da98d49c2d316e12965e1d0f3c8c9d45e67503766ca9c185928f9f0920a7c0", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "java"}
// setup-xvfb-node3.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedReader;
import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.file.Files;
import java.nio.file.Paths;

public class SetupXvfbNode3 {

    public static void main(String[] args) {
        try {
            System.out.println("=== Xvfb + Chromium Setup für Node 3 ===");
            System.out.println("=== Entferne altes VNC-Setup ===");

            // Altes VNC stoppen & entfernen (falls vorhanden)
            executeCommand("sudo systemctl stop vncserver@* 2>/dev/null || true");
            executeCommand("sudo systemctl disable vncserver@* 2>/dev/null || true");
            executeCommand("sudo apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null || true");
            executeCommand("sudo rm -rf ~/.vnc /tmp/.X11-unix/X*");

            System.out.println("=== Installiere Xvfb + Chromium ===");

            // Update & Install
            executeCommand("sudo apt-get update");
            executeCommand("sudo apt-get install -y " +
                    "xvfb " +
                    "chromium " +
                    "chromium-driver " +
                    "fonts-liberation " +
                    "libappindicator3-1 " +
                    "libasound2 " +
                    "libatk-bridge2.0-0 " +
                    "libatk1.0-0 " +
                    "libcups2 " +
                    "libgtk-3-0 " +
                    "libnspr4 " +
                    "libnss3 " +
                    "libxss1 " +
                    "xdg-utils");

            // Xvfb Systemd Service erstellen
            String serviceContent = "[Unit]\n" +
                    "Description=X Virtual Framebuffer\n" +
                    "After=network.target\n\n" +
                    "[Service]\n" +
                    "Type=simple\n" +
                    "User=root\n" +
                    "ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset\n" +
                    "Restart=always\n" +
                    "RestartSec=5\n\n" +
                    "[Install]\n" +
                    "WantedBy=multi-user.target\n";

            File serviceFile = new File("/etc/systemd/system/xvfb.service");
            try (FileWriter writer = new FileWriter(serviceFile)) {
                writer.write(serviceContent);
            }

            // Service aktivieren
            executeCommand("sudo systemctl daemon-reload");
            executeCommand("sudo systemctl enable xvfb");
            executeCommand("sudo systemctl start xvfb");

            System.out.println("=== Xvfb läuft auf DISPLAY :99 ===");
            System.out.println("Chromium Version:");
            
            try {
                Process process = Runtime.getRuntime().exec("chromium --version");
                BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
                String line = reader.readLine();
                if (line != null) {
                    System.out.println(line);
                } else {
                    System.out.println("Chromium nicht gefunden");
                }
            } catch (IOException e) {
                System.out.println("Chromium nicht gefunden");
            }

            System.out.println("=== Setup abgeschlossen ===");
            System.out.println("=== Altes VNC-Setup wurde entfernt ===");

        } catch (Exception e) {
            System.err.println("Fehler während der Ausführung: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void executeCommand(String command) throws IOException, InterruptedException {
        ProcessBuilder builder = new ProcessBuilder();
        builder.command("bash", "-c", command);
        builder.redirectErrorStream(true);
        Process process = builder.start();
        process.waitFor();
    }
}
