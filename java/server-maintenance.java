// abstraction-provenance: {"artifact_sha256": "8546bb5956e5abfef4d95f3cb0535e5267a90daa4e1756db0fe8ecb4935d3cea", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "java"}
// server-maintenance.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.concurrent.TimeUnit;

public class ServerMaintenance {

    private static final String LOG_FILE = "/var/log/server-maintenance.log";
    private static final DateTimeFormatter DATE_FORMAT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final String HOST = getHostName();

    // Farben für Terminal (nicht alle Terminals unterstützen das)
    private static final String RED = "\033[0;31m";
    private static final String GREEN = "\033[0;32m";
    private static final String YELLOW = "\033[1;33m";
    private static final String NC = "\033[0m";

    public static void main(String[] args) {
        LocalDateTime now = LocalDateTime.now(ZoneId.of("Europe/Berlin"));
        String dateStr = now.format(DATE_FORMAT);

        logMessage(dateStr, "=== Server Maintenance Check ===");

        // 1. APT Update Check (simuliert)
        logMessage(dateStr, "Checking for updates...");
        try {
            Process process = new ProcessBuilder("apt", "update", "-qq").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String line;
            int linesCount = 0;
            while ((line = reader.readLine()) != null && linesCount < 5) {
                logMessage(dateStr, line);
                linesCount++;
            }
            process.waitFor();

            // Simuliere Anzahl upgradbarer Pakete
            Process listProcess = new ProcessBuilder("apt", "list", "--upgradable").start();
            BufferedReader listReader = new BufferedReader(new InputStreamReader(listProcess.getInputStream()));
            long updates = listReader.lines().count() - 1; // -1 wegen Header
            listProcess.waitFor();

            if (updates > 1) {
                logMessage(dateStr, "⚠️ " + updates + " packages can be upgraded");
            }
        } catch (Exception e) {
            logMessage(dateStr, "Error checking updates: " + e.getMessage());
        }

        // 2. RAM Check (8GB total)
        logMessage(dateStr, "Checking RAM usage...");
        try {
            long ramTotal = 8192; // 8GB in MB
            long ramUsed = getUsedRamInMB();
            long ramPercent = (ramUsed * 100) / ramTotal;
            logMessage(dateStr, "RAM: " + ramUsed + "MB / " + ramTotal + "MB (" + ramPercent + "%)");
            if (ramPercent > 90) {
                logMessage(dateStr, "🔴 WARNING: RAM usage > 90%!");
            } else if (ramPercent > 80) {
                logMessage(dateStr, "🟡 WARNING: RAM usage > 80%");
            }
        } catch (Exception e) {
            logMessage(dateStr, "Error checking RAM: " + e.getMessage());
        }

        // 3. Disk Space Check
        logMessage(dateStr, "Checking disk space...");
        try {
            File root = new File("/");
            long totalSpace = root.getTotalSpace() / (1024 * 1024); // MB
            long freeSpace = root.getFreeSpace() / (1024 * 1024);   // MB
            long usedSpace = totalSpace - freeSpace;
            long diskPercent = (usedSpace * 100) / totalSpace;

            logMessage(dateStr, "Disk: " + usedSpace + "MB / " + totalSpace + "MB (" + diskPercent + "% used)");
            if (diskPercent > 90) {
                logMessage(dateStr, "🔴 WARNING: Disk > 90%!");
            } else if (diskPercent > 80) {
                logMessage(dateStr, "🟡 WARNING: Disk > 80%");
            }
        } catch (Exception e) {
            logMessage(dateStr, "Error checking disk space: " + e.getMessage());
        }

        // 4. NTP Check (vereinfacht)
        logMessage(dateStr, "Checking NTP sync...");
        try {
            Process process = new ProcessBuilder("timedatectl", "status").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String output = reader.lines().reduce("", (acc, line) -> acc + line + "\n");
            if (output.contains("NTP synchronized: yes")) {
                logMessage(dateStr, "✅ NTP synchronized");
            } else {
                logMessage(dateStr, "⚠️ NTP not synchronized");
            }
            process.waitFor();
        } catch (Exception e) {
            logMessage(dateStr, "Error checking NTP: " + e.getMessage());
        }

        // 5. OpenClaw Gateway Status
        logMessage(dateStr, "Checking OpenClaw Gateway...");
        try {
            Process process = new ProcessBuilder("systemctl", "is-active", "--quiet", "openclaw-gateway").start();
            int exitCode = process.waitFor();
            if (exitCode == 0) {
                logMessage(dateStr, "✅ OpenClaw Gateway running");
            } else {
                logMessage(dateStr, "🔴 OpenClaw Gateway NOT running!");
                // Versuche Neustart
                Process restartProcess = new ProcessBuilder("systemctl", "restart", "openclaw-gateway").start();
                restartProcess.waitFor();
            }
        } catch (Exception e) {
            logMessage(dateStr, "Error checking OpenClaw Gateway: " + e.getMessage());
        }

        // 6. Load Average
        logMessage(dateStr, "Checking load average...");
        try {
            Process process = new ProcessBuilder("uptime").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String uptimeOutput = reader.readLine();
            process.waitFor();

            String[] parts = uptimeOutput.split("load average:");
            if (parts.length > 1) {
                String[] loads = parts[1].trim().split(",");
                String load = loads[0].trim().replace(",", "");
                logMessage(dateStr, "Load Average: " + load);
            }
        } catch (Exception e) {
            logMessage(dateStr, "Error getting load average: " + e.getMessage());
        }

        logMessage(dateStr, "=== Maintenance Complete ===");
        logMessage(dateStr, "");
    }

    private static void logMessage(String date, String message) {
        String formattedMessage = "[" + date + "] " + message;
        System.out.println(formattedMessage);
        writeToFile(LOG_FILE, formattedMessage);
    }

    private static void writeToFile(String filename, String content) {
        try (FileWriter fw = new FileWriter(filename, true);
             PrintWriter pw = new PrintWriter(fw)) {
            pw.println(content);
        } catch (IOException e) {
            System.err.println("Could not write to log file: " + e.getMessage());
        }
    }

    private static String getHostName() {
        try {
            Process process = Runtime.getRuntime().exec("hostname");
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String hostname = reader.readLine();
            process.waitFor();
            return hostname != null ? hostname : "unknown";
        } catch (Exception e) {
            return "unknown";
        }
    }

    private static long getUsedRamInMB() throws Exception {
        Process process = Runtime.getRuntime().exec("free -m");
        BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
        String line;
        while ((line = reader.readLine()) != null) {
            if (line.startsWith("Mem:")) {
                String[] parts = line.trim().split("\\s+");
                return Long.parseLong(parts[2]); // used memory column
            }
        }
        process.waitFor();
        return 0;
    }
}
