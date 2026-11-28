<?php
// abstraction-provenance: {"artifact_sha256": "0141840636f828085aca8a363047130d6584f9fde0e401048daacf71f5497f60", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "php"}
// sync-local.sh — portiert nach php
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// PHP-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
// Nutzung: php scripts/sync-local.php [--branch <name>] [--interval <s>] [--once]

$options = getopt("", ["branch:", "interval:", "once"]);
$branch = $options["branch"] ?? "claude/onboarding-persistent-sandbox-vjfmcx";
$interval = (int)($options["interval"] ?? 20);
$composeFile = "docker-compose.dev.yml";
$once = isset($options["once"]);
$repoPath = dirname(__DIR__);

chdir($repoPath);

function logMessage($message) {
    $timestamp = date('H:i:s');
    echo "[$timestamp] $message\n";
}

function runCommand($command, $allowFailure = false) {
    $output = [];
    $returnCode = 0;
    exec("$command 2>&1", $output, $returnCode);
    $result = [
        'output' => implode("\n", $output),
        'returnCode' => $returnCode
    ];
    
    if (!$allowFailure && $returnCode !== 0) {
        logMessage("WARNUNG: Befehl fehlgeschlagen: $command");
    }
    
    return $result;
}

function compose($args) {
    global $composeFile;
    $command = "docker compose -f " . escapeshellarg($composeFile) . " " . $args;
    return runCommand($command, true);
}

$currentBranchResult = runCommand("git rev-parse --abbrev-ref HEAD");
$currentBranch = trim($currentBranchResult['output']);

if ($currentBranch !== $branch) {
    logMessage("Wechsle von '$currentBranch' auf '$branch' …");
    runCommand("git fetch origin " . escapeshellarg($branch));
    $switchResult = runCommand("git switch " . escapeshellarg($branch), true);
    if ($switchResult['returnCode'] !== 0) {
        runCommand("git switch -c " . escapeshellarg($branch) . " --track origin/" . escapeshellarg($branch));
    }
}

logMessage("Sync aktiv: origin/$branch -> " . getcwd() . " (Intervall {$interval}s, Compose: $composeFile)");

while (true) {
    $fetchResult = runCommand("git fetch origin " . escapeshellarg($branch) . " --quiet", true);
    if ($fetchResult['returnCode'] !== 0) {
        logMessage("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {$interval}s");
    } else {
        $localRevResult = runCommand("git rev-parse HEAD");
        $localRev = trim($localRevResult['output']);
        
        $remoteRevResult = runCommand("git rev-parse origin/" . escapeshellarg($branch));
        $remoteRev = trim($remoteRevResult['output']);
        
        if ($localRev !== $remoteRev) {
            $ancestorCheck = runCommand("git merge-base --is-ancestor " . escapeshellarg($localRev) . " " . escapeshellarg($remoteRev), true);
            if ($ancestorCheck['returnCode'] !== 0) {
                logMessage("ACHTUNG: Lokaler Stand von origin/$branch abgewichen — kein automatischer Merge, bitte manuell auflösen.");
            } else {
                $diffResult = runCommand("git diff --name-only " . escapeshellarg("$localRev..$remoteRev"));
                $changedFiles = array_filter(explode("\n", $diffResult['output']));
                
                runCommand("git merge --ff-only " . escapeshellarg($remoteRev) . " --quiet");
                $fileCount = count($changedFiles);
                logMessage("Aktualisiert " . substr($localRev, 0, 7) . " -> " . substr($remoteRev, 0, 7) . " ($fileCount Datei(en))");

                $needsNone = true;
                $changedFileList = implode("\n", $changedFiles);
                
                if (strpos($changedFileList, $composeFile) !== false) {
                    logMessage("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                    compose("up -d");
                    $needsNone = false;
                }
                
                $backendPattern = '/^backend\/(Dockerfile|requirements.*\.txt)$/';
                $backendChanged = false;
                foreach ($changedFiles as $file) {
                    if (preg_match($backendPattern, $file)) {
                        $backendChanged = true;
                        break;
                    }
                }
                
                if ($backendChanged) {
                    logMessage("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                    compose("up -d --build backend");
                    $needsNone = false;
                }
                
                $frontendPattern = '/^(package\.json|package-lock\.json)$/';
                $frontendChanged = false;
                foreach ($changedFiles as $file) {
                    if (preg_match($frontendPattern, $file)) {
                        $frontendChanged = true;
                        break;
                    }
                }
                
                if ($frontendChanged) {
                    logMessage("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                    compose("restart frontend");
                    $needsNone = false;
                }
                
                if ($needsNone) {
                    logMessage("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                }
            }
        }
    }
    
    if ($once) {
        break;
    }
    
    sleep($interval);
}
?>
