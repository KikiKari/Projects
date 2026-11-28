// abstraction-provenance: {"artifact_sha256": "3824e93bfe523e0942c78b63b1e4e16b1657575ec27723a3965f53c2f4e03a2b", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "java"}
// sandbox-vpn.sh — portiert nach java
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.regex.*;
import java.util.concurrent.TimeUnit;

public class SandboxVpn {
    private static final String LOG_PREFIX = "[sandbox-vpn] ";

    public static void main(String[] args) {
        try {
            log("Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers ...");
            
            // Auth-Key aus .env lesen
            String key = readTailscaleAuthKey();
            if (key == null || key.isEmpty()) {
                log("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN");
                System.exit(0);
            }

            // Tailscale installieren, falls nicht vorhanden
            if (!isCommandAvailable("tailscale")) {
                log("installiere Tailscale …");
                if (!installTailscale()) {
                    log("WARNUNG: Tailscale-Install fehlgeschlagen");
                    System.exit(0);
                }
            }

            // tailscaled im userspace-Modus starten
            if (!isTailscaleRunning()) {
                log("starte tailscaled (userspace, SOCKS5 localhost:1055) …");
                startTailscaled();
                Thread.sleep(4000); // sleep 4 seconds
            }

            // Ins Tailnet, mit Tailscale-SSH aktiviert
            if (!isSandboxInTailnet()) {
                log("tailscale up (hostname=claude-sandbox, --ssh) …");
                setupTailscale(key);
            } else {
                enableTailscaleSSH();
            }

            if (isTailscaleRunning()) {
                String ip = getTailscaleIP();
                log("im Tailnet: claude-sandbox " + (ip != null ? ip : "?") + " · SSH aktiv · SOCKS5 localhost:1055");
            }
            
        } catch (Exception e) {
            e.printStackTrace();
            System.exit(1);
        }
        System.exit(0);
    }

    private static void log(String message) {
        System.out.println(LOG_PREFIX + message);
    }

    private static String readTailscaleAuthKey() {
        try {
            Path envFile = Paths.get(".env");
            if (!Files.exists(envFile)) {
                return null;
            }
            
            Pattern pattern = Pattern.compile("^TAILSCALE_AUTH_KEY=\"(.*)\"$");
            for (String line : Files.readAllLines(envFile)) {
                Matcher matcher = pattern.matcher(line.trim());
                if (matcher.matches()) {
                    return matcher.group(1);
                }
            }
        } catch (IOException e) {
            // ignore
        }
        return null;
    }

    private static boolean isCommandAvailable(String command) {
        try {
            Process process = new ProcessBuilder("which", command).start();
            return process.waitFor() == 0;
        } catch (Exception e) {
            return false;
        }
    }

    private static boolean installTailscale() {
        try {
            Process process = new ProcessBuilder("sh", "-c", 
                "curl -fsSL https://tailscale.com/install.sh | sh >/dev/null 2>&1").start();
            return process.waitFor() == 0;
        } catch (Exception e) {
            return false;
        }
    }

    private static boolean isTailscaleRunning() {
        try {
            Process process = new ProcessBuilder("tailscale", "status").start();
            return process.waitFor() == 0;
        } catch (Exception e) {
            return false;
        }
    }

    private static void startTailscaled() {
        try {
            // Create directory
            new File("/var/lib/tailscale").mkdirs();
            
            // Start tailscaled in background
            ProcessBuilder pb = new ProcessBuilder(
                "tailscaled",
                "--tun=userspace-networking",
                "--socks5-server=localhost:1055",
                "--outbound-http-proxy-listen=localhost:1056",
                "--statedir=/var/lib/tailscale"
            );
            
            // Redirect output to file
            File logFile = new File("/tmp/tailscaled.log");
            pb.redirectOutput(logFile);
            pb.redirectError(logFile);
            
            // Start process in background
            pb.start();
        } catch (Exception e) {
            // ignore
        }
    }

    private static boolean isSandboxInTailnet() {
        try {
            Process process = new ProcessBuilder("tailscale", "status").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String line;
            while ((line = reader.readLine()) != null) {
                if (line.contains("claude-sandbox")) {
                    return true;
                }
            }
            return false;
        } catch (Exception e) {
            return false;
        }
    }

    private static void setupTailscale(String key) {
        try {
            ProcessBuilder pb = new ProcessBuilder(
                "tailscale", "up",
                "--authkey=" + key,
                "--hostname=claude-sandbox",
                "--ssh",
                "--accept-routes"
            );
            pb.redirectOutput(new File("/dev/null"));
            pb.redirectError(new File("/dev/null"));
            Process process = pb.start();
            process.waitFor();
        } catch (Exception e) {
            log("WARNUNG: tailscale up fehlgeschlagen");
        }
    }

    private static void enableTailscaleSSH() {
        try {
            ProcessBuilder pb = new ProcessBuilder("tailscale", "set", "--ssh");
            pb.redirectOutput(new File("/dev/null"));
            pb.redirectError(new File("/dev/null"));
            pb.start();
        } catch (Exception e) {
            // ignore
        }
    }

    private static String getTailscaleIP() {
        try {
            Process process = new ProcessBuilder("tailscale", "ip", "-4").start();
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            return reader.readLine(); // first line only
        } catch (Exception e) {
            return null;
        }
    }
}
