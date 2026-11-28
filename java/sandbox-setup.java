// abstraction-provenance: {"artifact_sha256": "f0d04d340320f6a5d6d63cc235e8c6793460cfbd0f6edb7af3ffa0d2daf6e32f", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "java"}
// sandbox-setup.sh — portiert nach java
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.TimeUnit;

public class SandboxSetup {
    private static boolean skipHeavy = false;
    private static boolean aptUpdated = false;
    private static final String HOME_DIR = System.getProperty("user.home");
    
    public static void main(String[] args) {
        if (args.length > 0 && "--skip-heavy".equals(args[0])) {
            skipHeavy = true;
        }
        
        try {
            // Change to parent directory
            Path scriptDir = Paths.get(SandboxSetup.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI()).getParent().getParent();
            System.setProperty("user.dir", scriptDir.toString());
            
            log("Node-Dependencies (npm install) …");
            runCommand(new String[]{"npm", "install", "--no-audit", "--no-fund"}, 
                      "FEHLER: npm install fehlgeschlagen");
            
            log("Python-Dependencies (backend/requirements-dev.txt) …");
            runCommand(new String[]{"pip3", "install", "--quiet", "-r", "backend/requirements-dev.txt"}, 
                      "FEHLER: pip install fehlgeschlagen");
            
            aptInstall("ffmpeg", "ffmpeg");
            aptInstall("imagemagick", "convert");
            
            if (!skipHeavy) {
                aptInstall("gimp", "gimp");
                aptInstall("blender", "blender");
            }
            
            aptInstall("xvfb", "Xvfb");
            aptInstall("x11-utils", "xdpyinfo");
            aptInstall("libnss3-tools", "certutil");
            
            if (!commandExists("google-chrome-stable")) {
                log("Installiere Google Chrome Stable …");
                Path tmpDeb = Files.createTempFile(null, ".deb");
                try {
                    Process curlProcess = new ProcessBuilder("curl", "-fsSL", "-o", tmpDeb.toString(), 
                        "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb").start();
                    curlProcess.waitFor();
                    
                    if (curlProcess.exitValue() == 0) {
                        Process installProcess = new ProcessBuilder("apt-get", "install", "-y", "-qq", tmpDeb.toString()).start();
                        installProcess.waitFor();
                        
                        if (installProcess.exitValue() == 0) {
                            String versionOutput = runCommandAndGetOutput("google-chrome-stable", "--version");
                            log("Chrome installiert: " + versionOutput);
                        } else {
                            log("WARNUNG: Chrome-Installation fehlgeschlagen");
                        }
                    } else {
                        log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
                    }
                } finally {
                    Files.deleteIfExists(tmpDeb);
                }
            }
            
            // Proxy-CA import
            if (commandExists("certutil") && Files.exists(Paths.get("/root/.ccr/ca-bundle.crt"))) {
                Path nssdbPath = Paths.get(HOME_DIR, ".pki/nssdb");
                Files.createDirectories(nssdbPath);
                
                try {
                    runCommand(new String[]{"certutil", "-d", "sql:" + nssdbPath.toString(), "-N", "--empty-password"}, null);
                } catch (Exception e) {
                    // Ignore errors
                }
                
                try {
                    Process listProcess = new ProcessBuilder("certutil", "-d", "sql:" + nssdbPath.toString(), "-L").start();
                    BufferedReader reader = new BufferedReader(new InputStreamReader(listProcess.getInputStream()));
                    String line;
                    boolean found = false;
                    while ((line = reader.readLine()) != null) {
                        if (line.contains("ccr-proxy-ca")) {
                            found = true;
                            break;
                        }
                    }
                    
                    if (!found) {
                        runCommand(new String[]{"certutil", "-d", "sql:" + nssdbPath.toString(), "-A", "-t", "C,,", "-n", "ccr-proxy-ca", "-i", "/root/.ccr/ca-bundle.crt"}, null);
                        log("Proxy-CA in Chrome-NSS-Store importiert");
                    }
                } catch (Exception e) {
                    // Ignore errors
                }
            }
            
            // Playwright installation
            if (Files.exists(Paths.get("node_modules")) && !Files.exists(Paths.get("node_modules/playwright"))) {
                if (commandExists("npm")) {
                    try {
                        runCommand(new String[]{"npm", "install", "--no-audit", "--no-fund", "--no-save", "playwright"}, null);
                        log("Playwright (Node) installiert");
                    } catch (Exception e) {
                        log("WARNUNG: Playwright-npm-Install fehlgeschlagen");
                    }
                }
            }
            
            // Git configuration
            try {
                Process gitCheck = new ProcessBuilder("git", "rev-parse", "--is-inside-work-tree").start();
                gitCheck.waitFor();
                if (gitCheck.exitValue() == 0) {
                    runCommand(new String[]{"git", "config", "credential.https://x-access-token@github.com.helper", 
                        "!" + new File(".").getAbsolutePath() + "/.claude/git-credential-pat.sh"}, null);
                    runCommand(new String[]{"git", "remote", "set-url", "--push", "origin", 
                        "https://x-access-token@github.com/KikiKari/Onboarding.git"}, null);
                    log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
                }
            } catch (Exception e) {
                // Ignore git errors
            }
            
            // Docker daemon
            if (commandExists("dockerd") && !isDockerRunning()) {
                log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
                Path dockerDir = Paths.get("/etc/docker");
                Files.createDirectories(dockerDir);
                
                Path daemonJson = dockerDir.resolve("daemon.json");
                if (!Files.exists(daemonJson)) {
                    Files.write(daemonJson, Arrays.asList("{\"registry-mirrors\":[\"https://mirror.gcr.io\"]}"));
                }
                
                new ProcessBuilder("dockerd").redirectOutput(new File("/tmp/dockerd.log"))
                    .redirectError(new File("/tmp/dockerd.log")).start();
                
                boolean dockerStarted = false;
                for (int i = 0; i < 15; i++) {
                    Thread.sleep(1000);
                    if (isDockerRunning()) {
                        dockerStarted = true;
                        break;
                    }
                }
                
                if (dockerStarted) {
                    log("Docker-Daemon laeuft");
                } else {
                    log("WARNUNG: Docker-Daemon nicht gestartet");
                }
            }
            
            log("Fertig. Versionen:");
            try {
                String nodeVersion = runCommandAndGetOutput("node", "--version");
                log("  node " + nodeVersion);
            } catch (Exception e) {}
            
            try {
                String pythonVersion = runCommandAndGetOutput("python3", "--version");
                log("  " + pythonVersion);
            } catch (Exception e) {}
            
            if (commandExists("ffmpeg")) {
                try {
                    String ffmpegVersion = runCommandAndGetOutput("ffmpeg", "-version");
                    log("  " + ffmpegVersion.split("\n")[0]);
                } catch (Exception e) {}
            }
            
            if (commandExists("convert")) {
                try {
                    String convertVersion = runCommandAndGetOutput("convert", "-version");
                    log("  " + convertVersion.split("\n")[0]);
                } catch (Exception e) {}
            }
            
            if (commandExists("gimp") && !skipHeavy) {
                try {
                    String gimpVersion = runCommandAndGetOutput("gimp", "--version");
                    log("  " + gimpVersion.split("\n")[0]);
                } catch (Exception e) {}
            }
            
            if (commandExists("blender") && !skipHeavy) {
                try {
                    String blenderVersion = runCommandAndGetOutput("blender", "--version");
                    log("  " + blenderVersion.split("\n")[0]);
                } catch (Exception e) {}
            }
            
        } catch (Exception e) {
            System.err.println("Unerwarteter Fehler: " + e.getMessage());
            System.exit(1);
        }
    }
    
    private static void log(String message) {
        System.out.println("[sandbox-setup] " + message);
    }
    
    private static void runCommand(String[] command, String errorMessage) throws IOException, InterruptedException {
        Process process = new ProcessBuilder(command).start();
        process.waitFor();
        if (process.exitValue() != 0) {
            if (errorMessage != null) {
                log(errorMessage);
                System.exit(1);
            } else {
                throw new RuntimeException("Command failed: " + String.join(" ", command));
            }
        }
    }
    
    private static String runCommandAndGetOutput(String... command) throws IOException, InterruptedException {
        Process process = new ProcessBuilder(command).start();
        process.waitFor();
        if (process.exitValue() == 0) {
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            return reader.readLine();
        }
        return "";
    }
    
    private static boolean commandExists(String command) {
        try {
            Process process = new ProcessBuilder("command", "-v", command).start();
            process.waitFor();
            return process.exitValue() == 0;
        } catch (Exception e) {
            return false;
        }
    }
    
    private static void aptInstall(String pkg, String bin) throws IOException, InterruptedException {
        if (commandExists(bin)) {
            try {
                String versionOutput = runCommandAndGetOutput(bin, "-version");
                log(pkg + " bereits vorhanden (" + versionOutput.split("\n")[0] + ")");
            } catch (Exception e) {
                log(pkg + " bereits vorhanden");
            }
            return;
        }
        
        log("Installiere " + pkg + " …");
        if (!aptUpdated) {
            Process updateProcess = new ProcessBuilder("apt-get", "update", "-qq").start();
            updateProcess.waitFor();
            if (updateProcess.exitValue() == 0) {
                aptUpdated = true;
            }
        }
        
        Process installProcess = new ProcessBuilder("apt-get", "install", "-y", "-qq", pkg).start();
        installProcess.waitFor();
        if (installProcess.exitValue() != 0) {
            log("WARNUNG: " + pkg + " konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt");
        }
    }
    
    private static boolean isDockerRunning() {
        try {
            Process process = new ProcessBuilder("docker", "info").start();
            process.waitFor(5, TimeUnit.SECONDS);
            return process.exitValue() == 0;
        } catch (Exception e) {
            return false;
        }
    }
}
