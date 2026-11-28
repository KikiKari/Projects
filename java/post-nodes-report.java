// abstraction-provenance: {"artifact_sha256": "2566b2c2667e77c9a5d70c906999d3c2a2c36c0655ac4564afa5cee73f9a83a5", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "java"}
// post-nodes-report.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

public class PostNodesReport {

    // Pfade
    private static final String DASHBOARD_PATH = Paths.get(System.getProperty("user.dir"), "../dashboards/nodes-overview.md").toString();
    private static final String REPORT_LOG = Paths.get(System.getProperty("user.dir"), "../logs/nodes-report.log").toString();

    // Farbcodes (werden bei Konsolenausgabe verwendet)
    private static final String GREEN = "\u001B[32m";
    private static final String YELLOW = "\u001B[33m";
    private static final String RED = "\u001B[31m";
    private static final String RESET = "\u001B[0m";

    public static void main(String[] args) {
        System.out.println(YELLOW + "📤 Sende Nodes-Übersicht in 'main'..." + RESET);
        postReport();
    }

    private static void postReport() {
        String content;
        try {
            content = new String(Files.readAllBytes(Paths.get(DASHBOARD_PATH)), "UTF-8");
        } catch (IOException err) {
            System.err.println(RED + "❌ Fehler beim Lesen der Dashboard-Datei:" + RESET + " " + err.getMessage());
            return;
        }

        // Nachricht über OpenClaw message senden
        // Da Java exec nicht direkt Shell-Ersetzungen wie $(...) unterstützt,
        // müssen wir den Inhalt manuell escapen und den Befehl anpassen
        String escapedContent = content.replace("\"", "\\\"").replace("\n", "\\n");
        String messageCmd = "openclaw message send --target=main --message \"" + escapedContent + "\"";

        try {
            Process process = Runtime.getRuntime().exec(new String[]{"/bin/sh", "-c", messageCmd});
            int exitCode = process.waitFor();

            if (exitCode == 0) {
                System.out.println(GREEN + "✅ Report erfolgreich im 'main'-Channel gepostet." + RESET);
                appendToLog("Report posted.");
            } else {
                BufferedReader errorReader = new BufferedReader(new InputStreamReader(process.getErrorStream()));
                StringBuilder errorMessage = new StringBuilder();
                String line;
                while ((line = errorReader.readLine()) != null) {
                    errorMessage.append(line).append("\n");
                }
                System.err.println(RED + "❌ Fehler beim Senden der Nachricht:" + RESET + " " + errorMessage.toString());
                appendToLog("Failed to post: " + errorMessage.toString());
            }
        } catch (Exception err) {
            System.err.println(RED + "❌ Fehler beim Senden der Nachricht:" + RESET + " " + err.getMessage());
            appendToLog("Failed to post: " + err.getMessage());
        }
    }

    private static void appendToLog(String message) {
        try (FileWriter fw = new FileWriter(REPORT_LOG, true);
             BufferedWriter bw = new BufferedWriter(fw)) {
            bw.write("[" + LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) + "] " + message + "\n");
        } catch (IOException e) {
            System.err.println(RED + "❌ Fehler beim Schreiben ins Logfile:" + RESET + " " + e.getMessage());
        }
    }
}
