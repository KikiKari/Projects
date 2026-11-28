<?php
// abstraction-provenance: {"artifact_sha256": "91a202e100eca56f7627d4a7daff958fe84de9c1af965864a891db1c7c284554", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "php"}
// sandbox-vpn.sh — portiert nach php
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
// als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
// Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
//
// Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
// userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
// Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.

function log_message($message) {
    echo "[sandbox-vpn] $message\n";
}

function file_get_contents_safe($filename) {
    if (!file_exists($filename)) {
        return false;
    }
    return file_get_contents($filename);
}

function exec_command($command, &$output = null, &$return_code = null) {
    $output = [];
    exec($command, $output, $return_code);
    return $return_code === 0;
}

// Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
$KEY = "";
$env_content = file_get_contents_safe(".env");
if ($env_content !== false) {
    if (preg_match('/^TAILSCALE_AUTH_KEY="(.*)"/m', $env_content, $matches)) {
        $KEY = $matches[1];
    }
}
if (empty($KEY)) {
    log_message("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN");
    exit(0);
}

// Tailscale installieren, falls nicht vorhanden
if (!exec_command("which tailscale")) {
    log_message("installiere Tailscale …");
    if (!exec_command("curl -fsSL https://tailscale.com/install.sh | sh >/dev/null 2>&1")) {
        log_message("WARNUNG: Tailscale-Install fehlgeschlagen");
        exit(0);
    }
}

// tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
if (!exec_command("tailscale status")) {
    log_message("starte tailscaled (userspace, SOCKS5 localhost:1055) …");
    if (!is_dir("/var/lib/tailscale")) {
        mkdir("/var/lib/tailscale", 0755, true);
    }
    exec("nohup tailscaled --tun=userspace-networking --socks5-server=localhost:1055 --outbound-http-proxy-listen=localhost:1056 --statedir=/var/lib/tailscale >/tmp/tailscaled.log 2>&1 &");
    sleep(4);
}

// Ins Tailnet, mit Tailscale-SSH aktiviert
$status_output = [];
$return_code = 0;
exec("tailscale status 2>/dev/null", $status_output, $return_code);
$in_tailnet = false;
foreach ($status_output as $line) {
    if (strpos($line, "claude-sandbox") !== false) {
        $in_tailnet = true;
        break;
    }
}

if (!$in_tailnet) {
    log_message("tailscale up (hostname=claude-sandbox, --ssh) …");
    if (!exec_command("tailscale up --authkey=\"$KEY\" --hostname=claude-sandbox --ssh --accept-routes >/dev/null 2>&1")) {
        log_message("WARNUNG: tailscale up fehlgeschlagen");
    }
} else {
    exec("tailscale set --ssh >/dev/null 2>&1");
}

if (exec_command("tailscale status")) {
    $ip_output = [];
    exec("tailscale ip -4 2>/dev/null", $ip_output, $return_code);
    $IP = !empty($ip_output) ? $ip_output[0] : "?";
    log_message("im Tailnet: claude-sandbox $IP · SSH aktiv · SOCKS5 localhost:1055");
}
exit(0);
?>
