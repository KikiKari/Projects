// abstraction-provenance: {"artifact_sha256": "14b4976fe338fef37606f7ce8a14609101ec0897b37bfadce610713d35680548", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "java"}
// pplx-setup.sh — portiert nach java
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedReader;
import java.io.File;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.Optional;
import java.util.stream.Stream;

public class PplxSetup {

    /**
     * One-time (idempotent): make sure the Perplexity VS Code extension daemon can
     * find a Chromium. The daemon uses its OWN bundled patchright, which pins a
     * specific chromium revision; install exactly that revision.
     */
    public static void main(String[] args) {
        try {
            String homeDir = System.getProperty("user.home");
            Path extensionsDir = Paths.get(homeDir, ".vscode-remote", "extensions");
            
            // Find the latest patchright directory
            Optional<Path> extPr = findLatestPatchright(extensionsDir);
            if (!extPr.isPresent()) {
                System.out.println("[setup] extension patchright not found — is the Perplexity extension installed?");
                return;
            }
            
            // Get expected chromium path
            String exp = getChromiumExecutablePath(extPr.get().toString());
            if (exp != null && Files.exists(Paths.get(exp)) && Files.isExecutable(Paths.get(exp))) {
                System.out.println("[setup] daemon browser already present: " + exp);
                return;
            }
            
            System.out.println("[setup] installing matching chromium for the extension daemon (expected: " + 
                             (exp != null ? exp : "unknown") + ")...");
            installChromium(extPr.get().toString());
            System.out.println("[setup] done.");
            
        } catch (Exception e) {
            System.err.println("Error during setup: " + e.getMessage());
            System.exit(1);
        }
    }
    
    private static Optional<Path> findLatestPatchright(Path extensionsDir) throws IOException {
        if (!Files.exists(extensionsDir)) {
            return Optional.empty();
        }
        
        try (Stream<Path> paths = Files.walk(extensionsDir, 3)) {
            return paths
                .filter(path -> path.toString().contains("nskha.perplexity-vscode"))
                .filter(path -> path.toString().endsWith("dist" + File.separator + "node_modules" + File.separator + "patchright"))
                .sorted((p1, p2) -> getVersionFromPath(p2).compareTo(getVersionFromPath(p1))) // Sort descending
                .findFirst();
        }
    }
    
    private static String getVersionFromPath(Path path) {
        String pathStr = path.toString();
        int start = pathStr.indexOf("nskha.perplexity-vscode-");
        if (start == -1) return "";
        start += "nskha.perplexity-vscode-".length();
        int end = pathStr.indexOf(File.separator, start);
        if (end == -1) end = pathStr.length();
        return pathStr.substring(start, end);
    }
    
    private static String getChromiumExecutablePath(String extPr) {
        try {
            Process process = new ProcessBuilder("node", "-e", 
                "const {chromium}=require('" + extPr + "');console.log(chromium.executablePath())")
                .start();
            
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String line = reader.readLine();
            process.waitFor();
            
            return line;
        } catch (Exception e) {
            return null;
        }
    }
    
    private static void installChromium(String extPr) throws IOException, InterruptedException {
        Process process = new ProcessBuilder("node", extPr + "/cli.js", "install", "chromium")
            .inheritIO()
            .start();
        process.waitFor();
    }
}
