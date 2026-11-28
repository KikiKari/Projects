// abstraction-provenance: {"artifact_sha256": "0962555053dc4ddaae8f856c45a6a9bf6b3acdb737511e659a145658af729a44", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "java"}
// sync-local.ps1 — portiert nach java
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

public class SyncLocal {
    private static final String DEFAULT_BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx";
    private static final int DEFAULT_INTERVAL_SECONDS = 20;
    private static final String DEFAULT_COMPOSE_FILE = "docker-compose.dev.yml";
    
    private String branch;
    private int intervalSeconds;
    private String composeFile;
    private boolean once;
    private Path repoRoot;
    
    public SyncLocal(String branch, int intervalSeconds, String composeFile, boolean once) {
        this.branch = branch;
        this.intervalSeconds = intervalSeconds;
        this.composeFile = composeFile;
        this.once = once;
        this.repoRoot = Paths.get("").toAbsolutePath();
    }
    
    private void log(String msg) {
        String timestamp = LocalDateTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss"));
        System.out.println("[" + timestamp + "] " + msg);
    }
    
    private ProcessResult runCommand(String... command) throws IOException, InterruptedException {
        ProcessBuilder pb = new ProcessBuilder(command);
        pb.directory(repoRoot.toFile());
        Process process = pb.start();
        
        StringBuilder output = new StringBuilder();
        StringBuilder error = new StringBuilder();
        
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
             BufferedReader errorReader = new BufferedReader(new InputStreamReader(process.getErrorStream()))) {
            
            String line;
            while ((line = reader.readLine()) != null) {
                output.append(line).append("\n");
            }
            
            while ((line = errorReader.readLine()) != null) {
                error.append(line).append("\n");
            }
        }
        
        int exitCode = process.waitFor();
        return new ProcessResult(exitCode, output.toString().trim(), error.toString().trim());
    }
    
    private void invokeCompose(String... composeArgs) {
        List<String> command = new ArrayList<>();
        command.add("docker");
        command.add("compose");
        command.add("-f");
        command.add(composeFile);
        Collections.addAll(command, composeArgs);
        
        try {
            ProcessResult result = runCommand(command.toArray(new String[0]));
            if (result.exitCode != 0) {
                log("WARNUNG: docker compose " + String.join(" ", composeArgs) + " fehlgeschlagen (Exit " + result.exitCode + ")");
            }
        } catch (Exception e) {
            log("WARNUNG: docker compose " + String.join(" ", composeArgs) + " fehlgeschlagen: " + e.getMessage());
        }
    }
    
    private boolean ensureBranchCheckedOut() throws IOException, InterruptedException {
        ProcessResult currentResult = runCommand("git", "rev-parse", "--abbrev-ref", "HEAD");
        String current = currentResult.output.trim();
        
        if (!current.equals(branch)) {
            log("Wechsle von '" + current + "' auf '" + branch + "' …");
            runCommand("git", "fetch", "origin", branch);
            
            ProcessResult switchResult = runCommand("git", "switch", branch);
            if (switchResult.exitCode != 0) {
                ProcessResult createResult = runCommand("git", "switch", "-c", branch, "--track", "origin/" + branch);
                if (createResult.exitCode != 0) {
                    throw new RuntimeException("Branch '" + branch + "' konnte nicht ausgecheckt werden.");
                }
            }
        }
        return true;
    }
    
    private Set<String> getChangedFiles(String local, String remote) throws IOException, InterruptedException {
        ProcessResult diffResult = runCommand("git", "diff", "--name-only", local + ".." + remote);
        Set<String> changed = new HashSet<>();
        if (!diffResult.output.isEmpty()) {
            String[] files = diffResult.output.split("\n");
            changed.addAll(Arrays.asList(files));
        }
        return changed;
    }
    
    private void syncOnce() throws IOException, InterruptedException {
        ProcessResult fetchResult = runCommand("git", "fetch", "origin", branch, "--quiet");
        if (fetchResult.exitCode != 0) {
            log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " + intervalSeconds + "s");
            return;
        }
        
        ProcessResult localResult = runCommand("git", "rev-parse", "HEAD");
        ProcessResult remoteResult = runCommand("git", "rev-parse", "origin/" + branch);
        
        String local = localResult.output.trim();
        String remote = remoteResult.output.trim();
        
        if (!local.equals(remote)) {
            ProcessResult ancestorResult = runCommand("git", "merge-base", "--is-ancestor", local, remote);
            if (ancestorResult.exitCode != 0) {
                log("ACHTUNG: Lokaler Stand ist von origin/" + branch + " abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.");
            } else {
                Set<String> changed = getChangedFiles(local, remote);
                ProcessResult mergeResult = runCommand("git", "merge", "--ff-only", remote, "--quiet");
                
                String localShort = local.length() > 7 ? local.substring(0, 7) : local;
                String remoteShort = remote.length() > 7 ? remote.substring(0, 7) : remote;
                log("Aktualisiert " + localShort + " -> " + remoteShort + " (" + changed.size() + " Datei(en))");
                
                boolean frontendDeps = changed.contains("package.json") || changed.contains("package-lock.json");
                boolean backendImage = false;
                boolean composeChanged = changed.contains(composeFile);
                
                for (String file : changed) {
                    if (file.matches("^backend/(Dockerfile|requirements.*\\.txt)$")) {
                        backendImage = true;
                        break;
                    }
                }
                
                if (composeChanged) {
                    log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                    invokeCompose("up", "-d");
                }
                if (backendImage) {
                    log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                    invokeCompose("up", "-d", "--build", "backend");
                }
                if (frontendDeps) {
                    log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                    invokeCompose("restart", "frontend");
                }
                if (!(composeChanged || backendImage || frontendDeps)) {
                    log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                }
            }
        }
    }
    
    public void run() throws IOException, InterruptedException {
        if (!ensureBranchCheckedOut()) {
            return;
        }
        
        log("Sync aktiv: origin/" + branch + " -> " + repoRoot + " (Intervall " + intervalSeconds + "s, Compose: " + composeFile + ")");
        
        do {
            syncOnce();
            if (!once) {
                try {
                    Thread.sleep(intervalSeconds * 1000);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
            }
        } while (!once);
    }
    
    public static void main(String[] args) {
        String branch = DEFAULT_BRANCH;
        int intervalSeconds = DEFAULT_INTERVAL_SECONDS;
        String composeFile = DEFAULT_COMPOSE_FILE;
        boolean once = false;
        
        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "-Branch":
                    if (i + 1 < args.length) {
                        branch = args[++i];
                    }
                    break;
                case "-IntervalSeconds":
                    if (i + 1 < args.length) {
                        intervalSeconds = Integer.parseInt(args[++i]);
                    }
                    break;
                case "-ComposeFile":
                    if (i + 1 < args.length) {
                        composeFile = args[++i];
                    }
                    break;
                case "-Once":
                    once = true;
                    break;
            }
        }
        
        try {
            new SyncLocal(branch, intervalSeconds, composeFile, once).run();
        } catch (Exception e) {
            System.err.println("Fehler: " + e.getMessage());
            e.printStackTrace();
        }
    }
    
    private static class ProcessResult {
        final int exitCode;
        final String output;
        final String error;
        
        ProcessResult(int exitCode, String output, String error) {
            this.exitCode = exitCode;
            this.output = output;
            this.error = error;
        }
    }
}
