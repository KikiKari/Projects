// abstraction-provenance: {"artifact_sha256": "191b0de95c125ad91a38c450ae919a86e6de163b3dfc2ca62350e50a831c578d", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "java"}
// pplx-refresh.sh — portiert nach java
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.TimeUnit;
import java.util.regex.Pattern;

public class PplxRefresh {

    // Refresh the codespace Perplexity session from a locally-exported cookie.
    //
    // Usage:
    //   java PplxRefresh [cookie-file]
    //
    // cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
    // __Secure-next-auth.session-token value (raw), or the whole Cookie header,
    // or a JSON cookie export, into that file first.
    //
    // Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
    //        -> trigger reinit -> verify authenticated.

    private static final String HERE = getCurrentDir();
    private static final String CFG = System.getenv().getOrDefault("PERPLEXITY_CONFIG_DIR", System.getProperty("user.home") + "/.perplexity-mcp");
    private static final String PROFILE = System.getenv().getOrDefault("PERPLEXITY_PROFILE", "codespace");

    public static void main(String[] args) {
        String cookieFile = args.length > 0 ? args[0] : System.getProperty("user.home") + "/pplx-cookies.txt";

        if (!Files.exists(Paths.get(cookieFile)) || new File(cookieFile).length() == 0) {
            System.err.println("✗ Cookie file empty/missing: " + cookieFile);
            System.err.println("  Export __Secure-next-auth.session-token from your local browser");
            System.err.println("  (DevTools → Application → Cookies → www.perplexity.ai) into that file.");
            System.exit(1);
        }

        try {
            // 1. ensure the extension daemon has a usable browser (idempotent)
            runCommand(new String[]{"bash", HERE + "/pplx-setup.sh"});

            // 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
            String lockPath = CFG + "/daemon.lock";
            if (!Files.exists(Paths.get(lockPath))) {
                System.err.println("✗ no daemon.lock at " + lockPath + " — is the extension running?");
                System.exit(1);
            }

            Map<String, Object> lockData = readJsonFromFile(lockPath);
            int pid = ((Number) lockData.get("pid")).intValue();
            if (!isProcessRunning(pid)) {
                System.err.println("✗ daemon pid " + pid + " not running");
                System.exit(1);
            }

            String pass = getEnvVarFromProcess(pid, "PERPLEXITY_VAULT_PASSPHRASE");
            if (pass == null || pass.isEmpty()) {
                System.err.println("✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env");
                System.exit(1);
            }

            // 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
            String dist = findDistDirectory();
            if (dist == null || dist.isEmpty()) {
                runCommand(new String[]{"npx", "-y", "perplexity-user-mcp", "--version"});
                dist = findDistDirectory();
            }

            // 4. inject
            ProcessBuilder pb = new ProcessBuilder("node", HERE + "/pplx-inject.mjs", cookieFile);
            Map<String, String> env = pb.environment();
            env.put("PERPLEXITY_VAULT_PASSPHRASE", pass);
            env.put("PERPLEXITY_CONFIG_DIR", CFG);
            env.put("PERPLEXITY_PROFILE", PROFILE);
            env.put("PPLX_DIST", dist);
            pb.inheritIO();
            Process process = pb.start();
            int exitCode = process.waitFor();
            if (exitCode != 0) {
                System.exit(exitCode);
            }

            // 5. trigger daemon reinit
            String reinitPath = CFG + "/profiles/" + PROFILE + "/.reinit";
            Files.write(Paths.get(reinitPath), String.valueOf(System.currentTimeMillis()).getBytes());
            System.out.println("→ reinit triggered, waiting for daemon...");

            // 6. verify
            String statPath = CFG + "/profiles/" + PROFILE + "/daemon-status.json";
            for (int i = 1; i <= 20; i++) {
                Thread.sleep(1500);
                Map<String, Object> statusData = readJsonFromFile(statPath);
                Boolean auth = (Boolean) statusData.get("authenticated");
                String tier = (String) statusData.get("tier");
                if (Boolean.TRUE.equals(auth)) {
                    System.out.println("✅ authenticated — tier: " + tier);
                    return;
                }
            }
            System.err.println("⚠️  not authenticated yet. Check: tail -20 " + CFG + "/daemon.log");
            System.exit(1);

        } catch (Exception e) {
            e.printStackTrace();
            System.exit(1);
        }
    }

    private static String getCurrentDir() {
        try {
            return new File(".").getCanonicalFile().getParent();
        } catch (IOException e) {
            throw new RuntimeException(e);
        }
    }

    private static void runCommand(String[] command) throws IOException, InterruptedException {
        ProcessBuilder pb = new ProcessBuilder(command);
        pb.inheritIO();
        Process process = pb.start();
        int exitCode = process.waitFor();
        if (exitCode != 0) {
            throw new RuntimeException("Command failed with exit code " + exitCode);
        }
    }

    private static Map<String, Object> readJsonFromFile(String filePath) throws IOException {
        String content = new String(Files.readAllBytes(Paths.get(filePath)));
        return parseJson(content);
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> parseJson(String json) {
        // Simple JSON parser for this specific use case
        json = json.trim();
        if (!json.startsWith("{") || !json.endsWith("}")) {
            throw new IllegalArgumentException("Invalid JSON format");
        }
        json = json.substring(1, json.length() - 1).trim();
        Map<String, Object> result = new HashMap<>();
        for (String pair : json.split(",")) {
            String[] parts = pair.split(":", 2);
            if (parts.length == 2) {
                String key = parts[0].trim().replaceAll("^\"|\"$", "");
                String value = parts[1].trim().replaceAll("^\"|\"$", "");
                if (value.equals("true")) {
                    result.put(key, true);
                } else if (value.equals("false")) {
                    result.put(key, false);
                } else if (Pattern.matches("-?\\d+", value)) {
                    result.put(key, Long.parseLong(value));
                } else {
                    result.put(key, value);
                }
            }
        }
        return result;
    }

    private static boolean isProcessRunning(int pid) {
        try {
            Process process = new ProcessBuilder("ps", "-p", String.valueOf(pid), "-o", "pid=").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String line = reader.readLine();
            process.waitFor();
            return line != null && line.trim().equals(String.valueOf(pid));
        } catch (Exception e) {
            return false;
        }
    }

    private static String getEnvVarFromProcess(int pid, String varName) throws IOException {
        Path environPath = Paths.get("/proc/" + pid + "/environ");
        if (!Files.exists(environPath)) {
            return null;
        }
        byte[] bytes = Files.readAllBytes(environPath);
        String environ = new String(bytes).replace("\0", "\n");
        for (String line : environ.split("\n")) {
            if (line.startsWith(varName + "=")) {
                return line.substring(varName.length() + 1);
            }
        }
        return null;
    }

    private static String findDistDirectory() throws IOException {
        Path npmDir = Paths.get(System.getProperty("user.home"), ".npm", "_npx");
        if (!Files.exists(npmDir)) {
            return null;
        }
        try (var stream = Files.walk(npmDir)) {
            return stream
                .filter(Files::isDirectory)
                .map(Path::toString)
                .filter(path -> path.contains("perplexity-user-mcp/dist"))
                .findFirst()
                .orElse(null);
        }
    }
}
