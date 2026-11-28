<?php
// abstraction-provenance: {"artifact_sha256": "21203593bcbf736134cb3d667df49a1e8eea03b4d6e1f42c0d91f06e20e6c310", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "php"}
// sandbox-setup.sh — portiert nach php
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
//   - Node-Dependencies (Frontend, npm)
//   - Python-Dependencies (Backend inkl. pytest)
//   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
//     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
// Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
// Umgebung macht die apt-Installation zum Einmal-Aufwand.

$SKIP_HEAVY = 0;
if (isset($argv[1]) && $argv[1] === "--skip-heavy") {
    $SKIP_HEAVY = 1;
}

chdir(dirname(__DIR__));
function log($message) {
    echo "[sandbox-setup] $message\n";
}

log("Node-Dependencies (npm install) …");
exec("npm install --no-audit --no-fund", $output, $return_var);
if ($return_var !== 0) {
    log("FEHLER: npm install fehlgeschlagen");
    exit(1);
}

log("Python-Dependencies (backend/requirements-dev.txt) …");
exec("pip3 install --quiet -r backend/requirements-dev.txt", $output, $return_var);
if ($return_var !== 0) {
    log("FEHLER: pip install fehlgeschlagen");
    exit(1);
}

function apt_install($pkg, $binary) {
    global $APT_UPDATED;
    exec("command -v $binary", $output, $return_var);
    if ($return_var === 0) {
        exec("$binary -version 2>&1 | head -1", $version_output);
        $version_line = isset($version_output[0]) ? $version_output[0] : "";
        log("$pkg bereits vorhanden ($version_line)");
        return true;
    }
    log("Installiere $pkg …");
    if (!isset($APT_UPDATED) || $APT_UPDATED !== 1) {
        putenv("DEBIAN_FRONTEND=noninteractive");
        exec("apt-get update -qq", $output, $return_var);
        if ($return_var === 0) {
            $APT_UPDATED = 1;
        }
    }
    putenv("DEBIAN_FRONTEND=noninteractive");
    exec("apt-get install -y -qq $pkg >/dev/null 2>&1", $output, $return_var);
    if ($return_var !== 0) {
        log("WARNUNG: $pkg konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt");
    }
    return $return_var === 0;
}

apt_install("ffmpeg", "ffmpeg");
apt_install("imagemagick", "convert");
if ($SKIP_HEAVY === 0) {
    apt_install("gimp", "gimp");
    apt_install("blender", "blender");
}

// Visual QA: echtes Google Chrome (H.264/AAC-Codecs → Videos sichtbar; der
// Playwright-Bundle-Chromium hat keine proprietären Codecs), Xvfb (headed-Läufe
// für echte Web-Logins) und NSS-Tools, um die Proxy-CA in Chromes Trust-Store zu
// importieren. Ohne all das: Videos schwarz bzw. TLS-Fehler beim externen Surfen.
apt_install("xvfb", "Xvfb");
apt_install("x11-utils", "xdpyinfo");
apt_install("libnss3-tools", "certutil");

exec("command -v google-chrome-stable", $output, $return_var);
if ($return_var !== 0) {
    log("Installiere Google Chrome Stable …");
    $tmpdeb = tempnam(sys_get_temp_dir(), '') . '.deb';
    $download_success = false;
    if (function_exists('curl_init')) {
        $ch = curl_init();
        curl_setopt($ch, CURLOPT_URL, "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb");
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_FOLLOWLOCATION, true);
        $data = curl_exec($ch);
        if ($data !== false) {
            file_put_contents($tmpdeb, $data);
            $download_success = true;
        }
        curl_close($ch);
    } else {
        // Fallback to exec curl if curl extension is not available
        exec("curl -fsSL -o $tmpdeb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb", $output, $return_var);
        if ($return_var === 0) {
            $download_success = true;
        }
    }

    if ($download_success) {
        putenv("DEBIAN_FRONTEND=noninteractive");
        exec("apt-get install -y -qq $tmpdeb >/dev/null 2>&1", $output, $install_return);
        if ($install_return === 0) {
            exec("google-chrome-stable --version 2>/dev/null", $chrome_version_output);
            $chrome_version = isset($chrome_version_output[0]) ? $chrome_version_output[0] : "";
            log("Chrome installiert: $chrome_version");
        } else {
            log("WARNUNG: Chrome-Installation fehlgeschlagen");
        }
    } else {
        log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
    }
    unlink($tmpdeb);
}

// Proxy-CA in Chromes NSS-DB, damit externes HTTPS ohne Zertifikatsfehler läuft.
exec("command -v certutil", $output, $certutil_exists);
if ($certutil_exists === 0 && file_exists("/root/.ccr/ca-bundle.crt")) {
    $home = getenv("HOME") ?: "/root";
    @mkdir("$home/.pki/nssdb", 0755, true);
    exec("certutil -d sql:$home/.pki/nssdb -N --empty-password 2>/dev/null", $output, $return_var);
    exec("certutil -d sql:$home/.pki/nssdb -L 2>/dev/null", $cert_list_output, $list_return);
    $cert_found = false;
    foreach ($cert_list_output as $line) {
        if (strpos($line, "ccr-proxy-ca") !== false) {
            $cert_found = true;
            break;
        }
    }
    if (!$cert_found) {
        exec("certutil -d sql:$home/.pki/nssdb -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null", $output, $import_return);
        if ($import_return === 0) {
            log("Proxy-CA in Chrome-NSS-Store importiert");
        }
    }
}

// Playwright-Node-Module ins Projekt verlinken (visual-qa.mjs / browser-session.mjs).
if (is_dir("node_modules") && !file_exists("node_modules/playwright")) {
    exec("command -v npm", $output, $npm_exists);
    if ($npm_exists === 0) {
        exec("npm install --no-audit --no-fund --no-save playwright >/dev/null 2>&1", $output, $playwright_return);
        if ($playwright_return === 0) {
            log("Playwright (Node) installiert");
        } else {
            log("WARNUNG: Playwright-npm-Install fehlgeschlagen");
        }
    }
}

// Git-Push-Weg: Der Session-Git-Proxy (origin) ist read-only. Pushes laufen
// direkt zu github.com mit dem Nutzer-PAT (GH_ACCESS_TOKEN aus Umgebungs-Env
// oder .env, geliefert vom Credential-Helper — kein Secret in der Git-Config).
exec("git rev-parse --is-inside-work-tree", $output, $git_exists);
if ($git_exists === 0) {
    $pwd = getcwd();
    exec("git config credential.\"https://x-access-token@github.com\".helper \"!$pwd/.claude/git-credential-pat.sh\"");
    exec("git remote set-url --push origin \"https://x-access-token@github.com/KikiKari/Onboarding.git\"");
    log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
}

// Docker-Daemon fuer Dev-Compose-Verifikation in der Sandbox.
// Docker-Hub-Blobs (cloudfront.docker.com) sind von der Netz-Policy blockiert —
// mirror.gcr.io liefert die Library-Images. Container brauchen zusaetzlich die
// Proxy-CA (siehe docker-compose.sandbox.yml).
exec("command -v dockerd", $output, $dockerd_exists);
if ($dockerd_exists === 0) {
    exec("docker info", $docker_info_output, $docker_running);
    if ($docker_running !== 0) {
        log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
        @mkdir("/etc/docker", 0755, true);
        if (!file_exists("/etc/docker/daemon.json")) {
            file_put_contents("/etc/docker/daemon.json", '{"registry-mirrors":["https://mirror.gcr.io"]}');
        }
        exec("(dockerd >/tmp/dockerd.log 2>&1 &)", $output);
        for ($i = 0; $i < 15; $i++) {
            exec("docker info >/dev/null 2>&1", $output, $docker_check);
            if ($docker_check === 0) {
                break;
            }
            sleep(1);
        }
        exec("docker info >/dev/null 2>&1", $output, $final_docker_check);
        if ($final_docker_check === 0) {
            log("Docker-Daemon laeuft");
        } else {
            log("WARNUNG: Docker-Daemon nicht gestartet");
        }
    }
}

log("Fertig. Versionen:");
exec("node --version", $node_version_output);
echo "[sandbox-setup]   node " . (isset($node_version_output[0]) ? $node_version_output[0] : "") . "\n";

exec("python3 --version", $python_version_output);
echo "[sandbox-setup]   " . (isset($python_version_output[0]) ? $python_version_output[0] : "") . "\n";

exec("command -v ffmpeg", $output, $ffmpeg_exists);
if ($ffmpeg_exists === 0) {
    exec("ffmpeg -version 2>/dev/null | head -1", $ffmpeg_version_output);
    echo "[sandbox-setup]   " . (isset($ffmpeg_version_output[0]) ? $ffmpeg_version_output[0] : "") . "\n";
}

exec("command -v convert", $output, $convert_exists);
if ($convert_exists === 0) {
    exec("convert -version 2>/dev/null | head -1", $convert_version_output);
    echo "[sandbox-setup]   " . (isset($convert_version_output[0]) ? $convert_version_output[0] : "") . "\n";
}

exec("command -v gimp", $output, $gimp_exists);
if ($gimp_exists === 0) {
    exec("gimp --version 2>/dev/null | head -1", $gimp_version_output);
    echo "[sandbox-setup]   " . (isset($gimp_version_output[0]) ? $gimp_version_output[0] : "") . "\n";
}

exec("command -v blender", $output, $blender_exists);
if ($blender_exists === 0) {
    exec("blender --version 2>/dev/null | head -1", $blender_version_output);
    echo "[sandbox-setup]   " . (isset($blender_version_output[0]) ? $blender_version_output[0] : "") . "\n";
}

exit(0);
?>
