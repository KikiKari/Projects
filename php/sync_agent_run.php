<?php
// abstraction-provenance: {"artifact_sha256": "584e2760857a88be9bda95c45604b060c6f42a2911316c67123adc12255025f4", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "php"}
// sync_agent_run.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
require_once '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.php';

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';

function agent_log(string $message, string $level = 'INFO'): void
{
    if (function_exists('sync_log')) {
        sync_log($message, $level);
        return;
    }

    echo $message . PHP_EOL;
}

function agent_datetime_iso(): string
{
    $now = new DateTime();
    $value = $now->format('Y-m-d\TH:i:s');
    $microseconds = $now->format('u');

    if ($microseconds !== '000000') {
        $value .= '.' . $microseconds;
    }

    return $value;
}

function agent_skill_directories(string $path): array
{
    $skills = [];

    foreach (new DirectoryIterator($path) as $entry) {
        if ($entry->isDir() && !$entry->isDot() && !str_starts_with($entry->getFilename(), '.')) {
            $skills[] = $entry->getFilename();
        }
    }

    return $skills;
}

function file_mtime(string $path): float
{
    try {
        $latest = 0.0;
        $iterator = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($path, FilesystemIterator::SKIP_DOTS)
        );

        foreach ($iterator as $file) {
            $filePath = $file->getPathname();
            if ($file->isFile() && strpos($filePath, '.git') === false) {
                $mtime = $file->getMTime();
                if ($mtime > $latest) {
                    $latest = (float) $mtime;
                }
            }
        }

        return $latest;
    } catch (Throwable $e) {
        return 0.0;
    }
}

function agent_run_command(string $command): void
{
    exec($command, $output, $status);
}

function agent_chdir(string $path): void
{
    if (!chdir($path)) {
        throw new RuntimeException("Unable to change directory to {$path}");
    }
}

agent_log(str_repeat('=', 70));
agent_log('CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF');
agent_log('Zeitstempel: ' . agent_datetime_iso());
agent_log(str_repeat('=', 70));

$clawhubSkills = agent_skill_directories(CLAWHUB_DIR);
$gitSkills = agent_skill_directories(GIT_DIR);

$results = [
    'synced_to_git' => [],
    'synced_to_clawhub' => [],
    'up_to_date' => [],
    'errors' => [],
];

// 1. NEU in ClawHub → zu Git syncen
agent_log("\n[PHASE 1] ClawHub → Git Synchronisation");
agent_log(str_repeat('-', 40));

$newInClawhub = array_values(array_diff($clawhubSkills, $gitSkills));
sort($newInClawhub, SORT_STRING);

foreach ($newInClawhub as $skill) {
    try {
        if (validate_skill(CLAWHUB_DIR . DIRECTORY_SEPARATOR . $skill)) {
            agent_log("→ Synchronisiere {$skill} zu Git...");
            if (sync_to_git($skill, dry_run: false)) {
                // Git init
                $gitPath = GIT_DIR . DIRECTORY_SEPARATOR . $skill;
                agent_chdir($gitPath);
                agent_run_command('git init -q 2>/dev/null');
                agent_run_command('git add . -f 2>/dev/null');
                $dt = date('Y-m-d H:i');
                agent_run_command('git commit -m ' . escapeshellarg('Initial: ' . $skill) . ' -q 2>/dev/null');
                $results['synced_to_git'][] = $skill;
                agent_log("  ✓ {$skill} synchronisiert & Git initialisiert");
            } else {
                $results['errors'][] = "{$skill} (sync failed)";
            }
        } else {
            $results['errors'][] = "{$skill} (invalid)";
        }
    } catch (Throwable $e) {
        agent_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = "{$skill} (exception)";
    }
}

// 2. In beiden - prüfe Änderungen
agent_log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
agent_log(str_repeat('-', 40));

$inBoth = array_values(array_intersect($clawhubSkills, $gitSkills));
sort($inBoth, SORT_STRING);

foreach ($inBoth as $skill) {
    try {
        $cMtime = file_mtime(CLAWHUB_DIR . DIRECTORY_SEPARATOR . $skill);
        $gMtime = file_mtime(GIT_DIR . DIRECTORY_SEPARATOR . $skill);
        $diff = $cMtime - $gMtime;

        if (abs($diff) > 60) {
            if ($diff > 0) {
                agent_log(sprintf('→ %s: ClawHub neuer (+%.0fs) → sync zu Git', $skill, $diff));
                if (sync_to_git($skill, dry_run: false)) {
                    $gitPath = GIT_DIR . DIRECTORY_SEPARATOR . $skill;
                    agent_chdir($gitPath);
                    agent_run_command('git add . -f 2>/dev/null');
                    $dt = date('Y-m-d H:i');
                    agent_run_command('git commit -m ' . escapeshellarg('Sync from ClawHub: ' . $dt) . ' -q 2>/dev/null');
                    $results['synced_to_git'][] = $skill;
                } else {
                    $results['errors'][] = "{$skill} (update failed)";
                }
            } else {
                agent_log(sprintf('→ %s: Git neuer (+%.0fs) → sync zu ClawHub', $skill, abs($diff)));
                if (sync_to_clawhub($skill, dry_run: false)) {
                    $results['synced_to_clawhub'][] = $skill;
                } else {
                    $results['errors'][] = "{$skill} (update failed)";
                }
            }
        } else {
            $results['up_to_date'][] = $skill;
        }
    } catch (Throwable $e) {
        agent_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = "{$skill} (exception)";
    }
}

// ZUSAMMENFASSUNG
agent_log("\n" . str_repeat('=', 70));
agent_log('SYNCHRONISATION ABGESCHLOSSEN');
agent_log(str_repeat('=', 70));
agent_log('Zu Git synchronisiert:     ' . count($results['synced_to_git']));
if ($results['synced_to_git']) {
    agent_log('  ' . implode(', ', $results['synced_to_git']));
}
agent_log('Zu ClawHub synchronisiert: ' . count($results['synced_to_clawhub']));
if ($results['synced_to_clawhub']) {
    agent_log('  ' . implode(', ', $results['synced_to_clawhub']));
}
agent_log('Bereits aktuell:           ' . count($results['up_to_date']));
agent_log('Fehler:                    ' . count($results['errors']));
if ($results['errors']) {
    agent_log('  ' . implode(', ', $results['errors']));
}
agent_log(str_repeat('=', 70));

// Speichere State
$stateFile = '/home/openclaw/.openclaw/workspace/db/sync_state.json';
$stateDirectory = dirname($stateFile);

if (!is_dir($stateDirectory)) {
    mkdir($stateDirectory, 0777, true);
}

$state = [
    'last_run' => agent_datetime_iso(),
    'results' => $results,
];

file_put_contents($stateFile, json_encode($state, JSON_PRETTY_PRINT));
agent_log("State gespeichert: {$stateFile}");
