<?php
// abstraction-provenance: {"artifact_sha256": "473fe2d50d9bb4c4c5910ec32a16922091cb2ffb8f1ca82aa960d12757dc9f79", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "php"}
// sync-local.ps1 — portiert nach php
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * SYNOPSIS
 *   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
 *
 * DESCRIPTION
 *   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
 *   der Diff, was nötig ist:
 *     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
 *     - package.json / package-lock.json  -> Frontend-Container neu starten
 *                                            (Entrypoint installiert Dependencies nur
 *                                            bei geändertem Lockfile-Hash nach)
 *     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
 *     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
 *   Es wird nie „blind" der ganze Branch neu gebaut.
 *
 * EXAMPLE
 *   php scripts/sync-local.php                // Dauerbetrieb, 20-s-Intervall
 *   php scripts/sync-local.php --once          // genau ein Sync-Durchlauf
 *   php scripts/sync-local.php --branch main   // anderen Branch verfolgen
 */

// Parameterverarbeitung
$options = getopt("", ["branch::", "interval::", "compose-file::", "once"]);
$branch = $options["branch"] ?? "claude/onboarding-persistent-sandbox-vjfmcx";
$intervalSeconds = (int)($options["interval"] ?? 20);
$composeFile = $options["compose-file"] ?? "docker-compose.dev.yml";
$once = isset($options["once"]);

// Fehlerverhalten: Skript bei Fehler beenden
set_error_handler(function($severity, $message, $file, $line) {
    throw new ErrorException($message, 0, $severity, $file, $line);
});

// Arbeitsverzeichnis auf Repo-Root setzen
$repoRoot = dirname(__DIR__);
chdir($repoRoot);

function logMessage($msg) {
    echo "[" . date("H:i:s") . "] " . $msg . "\n";
}

function invokeCompose($composeArgs, $composeFile) {
    $cmd = "docker compose -f " . escapeshellarg($composeFile) . " " . implode(" ", array_map("escapeshellarg", $composeArgs));
    $exitCode = 0;
    system($cmd, $exitCode);
    if ($exitCode !== 0) {
        logMessage("WARNUNG: docker compose " . implode(" ", $composeArgs) . " fehlgeschlagen (Exit $exitCode)");
    }
}

// Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
$current = trim(shell_exec("git rev-parse --abbrev-ref HEAD"));
if ($current !== $branch) {
    logMessage("Wechsle von '$current' auf '$branch' …");
    shell_exec("git fetch origin " . escapeshellarg($branch));
    $switchResult = 0;
    system("git switch " . escapeshellarg($branch) . " 2>/dev/null", $switchResult);
    if ($switchResult !== 0) {
        system("git switch -c " . escapeshellarg($branch) . " --track origin/" . escapeshellarg($branch), $switchResult);
    }
    if ($switchResult !== 0) {
        throw new Exception("Branch '$branch' konnte nicht ausgecheckt werden.");
    }
}

logMessage("Sync aktiv: origin/$branch -> $repoRoot (Intervall {$intervalSeconds}s, Compose: $composeFile)");

while (true) {
    $fetchResult = 0;
    system("git fetch origin " . escapeshellarg($branch) . " --quiet 2>&1", $fetchResult);
    if ($fetchResult !== 0) {
        logMessage("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {$intervalSeconds}s");
    } else {
        $local = trim(shell_exec("git rev-parse HEAD"));
        $remote = trim(shell_exec("git rev-parse origin/" . escapeshellarg($branch)));

        if ($local !== $remote) {
            $mergeBaseResult = 0;
            system("git merge-base --is-ancestor " . escapeshellarg($local) . " " . escapeshellarg($remote), $mergeBaseResult);
            if ($mergeBaseResult !== 0) {
                logMessage("ACHTUNG: Lokaler Stand ist von origin/$branch abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.");
            } else {
                $changedOutput = shell_exec("git diff --name-only " . escapeshellarg("$local..$remote"));
                $changed = array_filter(explode("\n", trim($changedOutput)));

                $mergeResult = 0;
                system("git merge --ff-only " . escapeshellarg($remote) . " --quiet", $mergeResult);
                logMessage("Aktualisiert " . substr($local, 0, 7) . " -> " . substr($remote, 0, 7) . " (" . count($changed) . " Datei(en))");

                $frontendDeps = array_filter($changed, function($file) {
                    return in_array($file, ["package.json", "package-lock.json"]);
                });

                $backendImage = array_filter($changed, function($file) {
                    return preg_match('#^backend/(Dockerfile|requirements.*\.txt)$#', $file);
                });

                $composeChanged = in_array($composeFile, $changed);

                if ($composeChanged) {
                    logMessage("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                    invokeCompose(["up", "-d"], $composeFile);
                }
                if ($backendImage) {
                    logMessage("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                    invokeCompose(["up", "-d", "--build", "backend"], $composeFile);
                }
                if ($frontendDeps) {
                    logMessage("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                    invokeCompose(["restart", "frontend"], $composeFile);
                }
                if (!($composeChanged || $backendImage || $frontendDeps)) {
                    logMessage("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                }
            }
        }
    }

    if ($once) {
        break;
    }
    sleep($intervalSeconds);
}
?>
