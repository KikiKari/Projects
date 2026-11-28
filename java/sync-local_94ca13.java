// abstraction-provenance: {"artifact_sha256": "ad5702630ea15e6221e7f43c16ae4fbeec2219e01dd5eaf61371a86918610bd5", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "java"}
// sync-local.sh — portiert nach java
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.TimeUnit;

public class SyncLocal {
    private static final String DEFAULT_BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx";
    private static final int DEFAULT_INTERVAL = 20;
    private static final String COMPOSE_FILE = "docker-compose.dev.yml";

    private String branch = DEFAULT_BRANCH;
    private int interval = DEFAULT_INTERVAL;
    private boolean once = false;
    private Path projectDir;

    public static void main(String[] args) {
        SyncLocal sync = new SyncLocal();
        sync.parseArgs(args);
        sync.projectDir = Paths.get(System.getProperty("user.dir"));
        sync.run();
    }

    private void parseArgs(String[] args) {
        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--branch":
                    if (i + 1 >= args.length) {
                        System.err.println("Fehlender Wert für --branch");
                        System.exit(1);
                    }
                    branch = args[++i];
                    break;
                case "--interval":
                    if (i + 1 >= args.length) {
                        System.err.println("Fehlender Wert für --interval");
                        System.exit(1);
                    }
                    try {
                        interval = Integer.parseInt(args[++i]);
                    } catch (NumberFormatException e) {
                        System.err.println("Ungültiger Intervallwert: " + args[i]);
                        System.exit(1);
                    }
                    break;
                case "--once":
                    once = true;
                    break;
                default:
                    System.err.println("Unbekannte Option: " + args[i]);
                    System.exit(1);
            }
        }
    }

    private void run() {
        try {
            // Wechsel ins Projektverzeichnis
            System.setProperty("user.dir", projectDir.toString());

            String currentBranch = getCurrentBranch();
            if (!branch.equals(currentBranch)) {
                log("Wechsle von '" + currentBranch + "' auf '" + branch + "' …");
                executeCommand("git fetch origin " + branch);
                
                try {
                    executeCommand("git switch " + branch);
                } catch (Exception e) {
                    executeCommand("git switch -c " + branch + " --track origin/" + branch);
                }
            }

            log("Sync aktiv: origin/" + branch + " -> " + projectDir + " (Intervall " + interval + "s, Compose: " + COMPOSE_FILE + ")");

            while (true) {
                try {
                    executeCommand("git fetch origin " + branch);

                    String localRev = executeCommand("git rev-parse HEAD").trim();
                    String remoteRev = executeCommand("git rev-parse origin/" + branch).trim();

                    if (!localRev.equals(remoteRev)) {
                        if (!isAncestor(localRev, remoteRev)) {
                            log("ACHTUNG: Lokaler Stand von origin/" + branch + " abgewichen — kein automatischer Merge, bitte manuell auflösen.");
                        } else {
                            List<String> changedFiles = getChangedFiles(localRev, remoteRev);
                            executeCommand("git merge --ff-only " + remoteRev);
                            log("Aktualisiert " + localRev.substring(0, 7) + " -> " + remoteRev.substring(0, 7) + 
                                " (" + changedFiles.size() + " Datei(en))");

                            boolean needsNone = true;
                            
                            if (changedFiles.contains(COMPOSE_FILE)) {
                                log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                                compose("up -d");
                                needsNone = false;
                            }
                            
                            for (String file : changedFiles) {
                                if (file.matches("^backend/(Dockerfile|requirements.*\\.txt)$")) {
                                    log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                                    compose("up -d --build backend");
                                    needsNone = false;
                                    break;
                                }
                            }
                            
                            for (String file : changedFiles) {
                                if (file.matches("^(package\\.json|package-lock\\.json)$")) {
                                    log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                                    compose("restart frontend");
                                    needsNone = false;
                                    break;
                                }
                            }
                            
                            if (needsNone) {
                                log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                            }
                        }
                    }
                } catch (Exception e) {
                    log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " + interval + "s");
                }

                if (once) break;
                Thread.sleep(interval * 1000L);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    private String getCurrentBranch() throws Exception {
        return executeCommand("git rev-parse --abbrev-ref HEAD").trim();
    }

    private boolean isAncestor(String ancestor, String descendant) {
        try {
            ProcessBuilder pb = new ProcessBuilder("git", "merge-base", "--is-ancestor", ancestor, descendant);
            pb.directory(projectDir.toFile());
            Process process = pb.start();
            return process.waitFor() == 0;
        } catch (Exception e) {
            return false;
        }
    }

    private List<String> getChangedFiles(String from, String to) throws Exception {
        String output = executeCommand("git diff --name-only " + from + ".." + to);
        return Arrays.asList(output.split("\n"));
    }

    private String executeCommand(String command) throws Exception {
        ProcessBuilder pb = new ProcessBuilder(command.split(" "));
        pb.directory(projectDir.toFile());
        Process process = pb.start();
        
        StringBuilder output = new StringBuilder();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()))) {
            String line;
            while ((line = reader.readLine()) != null) {
                output.append(line).append("\n");
            }
        }
        
        int exitCode = process.waitFor();
        if (exitCode != 0 && !command.startsWith("git switch")) {
            throw new RuntimeException("Befehl fehlgeschlagen: " + command);
        }
        
        return output.toString();
    }

    private void compose(String args) {
        try {
            String fullCommand = "docker compose -f " + COMPOSE_FILE + " " + args;
            ProcessBuilder pb = new ProcessBuilder(fullCommand.split(" "));
            pb.directory(projectDir.toFile());
            Process process = pb.start();
            
            // Leite Ausgabe weiter
            redirectOutput(process.getInputStream(), System.out);
            redirectOutput(process.getErrorStream(), System.err);
            
            int exitCode = process.waitFor();
            if (exitCode != 0) {
                log("WARNUNG: docker compose " + args + " fehlgeschlagen");
            }
        } catch (Exception e) {
            log("WARNUNG: docker compose " + args + " fehlgeschlagen");
        }
    }

    private void redirectOutput(InputStream input, PrintStream output) {
        new Thread(() -> {
            try (BufferedReader reader = new BufferedReader(new InputStreamReader(input))) {
                String line;
                while ((line = reader.readLine()) != null) {
                    output.println(line);
                }
            } catch (IOException e) {
                // Ignoriere
            }
        }).start();
    }

    private void log(String message) {
        String time = LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss"));
        System.out.println("[" + time + "] " + message);
    }
}
