<?php
// abstraction-provenance: {"artifact_sha256": "0d4c3088fe21d122ff4c8880b8c2d8fcdb257070cbf2d26f6ff620fd3a31ece3", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "php"}
// sync_agent_cron.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
$scriptDirectory = '/home/openclaw/.openclaw/workspace/scripts';
set_include_path(get_include_path() . PATH_SEPARATOR . $scriptDirectory);
require_once $scriptDirectory . '/sync_clawhub_git.php';

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';
const LOG_FILE = '/home/openclaw/.openclaw/workspace/logs/sync-agent.log';

function file_mtime(string $path): int|float
{
    try {
        if (!is_dir($path)) {
            throw new RuntimeException("Directory not found: {$path}");
        }

        $latest = 0;
        $iterator = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($path, FilesystemIterator::SKIP_DOTS)
        );

        foreach ($iterator as $file) {
            if ($file->isFile() && strpos($file->getPathname(), '.git') === false) {
                $mtime = $file->getMTime();
                if ($mtime > $latest) {
                    $latest = $mtime;
                }
            }
        }

        return $latest;
    } catch (Throwable $e) {
        return 0;
    }
}

function write_to_log(string $message, string $level = 'INFO'): void
{
    $timestamp = date('Y-m-d H:i:s');
    $entry = "[{$timestamp}] [{$level}] {$message}";
    echo $entry . PHP_EOL;
    file_put_contents(LOG_FILE, $entry . "\n", FILE_APPEND);
}

$GLOBALS['sync_clawhub_git_logger'] = 'write_to_log';
$GLOBALS['sync_clawhub_git_log'] = 'write_to_log';
if (function_exists('set_sync_clawhub_git_logger')) {
    set_sync_clawhub_git_logger('write_to_log');
}

write_to_log(str_repeat('=', 70));
write_to_log('CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF');
write_to_log('Zeitstempel: ' . date('Y-m-d\TH:i:s'));
write_to_log(str_repeat('=', 70));

function get_skill_directories(string $path): array
{
    $skills = [];

    foreach (new DirectoryIterator($path) as $entry) {
        if ($entry->isDir() && !$entry->isDot() && !str_starts_with($entry->getFilename(), '.')) {
            $skills[] = $entry->getFilename();
        }
    }

    return $skills;
}

$clawhubSkills = get_skill_directories(CLAWHUB_DIR);
$gitSkills = get_skill_directories(GIT_DIR);

write_to_log("\n[DRY-RUN] Analysiere Änderungen...");

$changesDetected = [
    'new_in_clawhub' => [],
    'new_in_git' => [],
    'clawhub_newer' => [],
    'git_newer' => [],
    'synced' => [],
];

$newInClawhub = array_values(array_diff($clawhubSkills, $gitSkills));
$newInGit = array_values(array_diff($gitSkills, $clawhubSkills));
sort($newInClawhub, SORT_STRING);
sort($newInGit, SORT_STRING);
$changesDetected['new_in_clawhub'] = $newInClawhub;
$changesDetected['new_in_git'] = $newInGit;

$inBoth = array_values(array_intersect($clawhubSkills, $gitSkills));
sort($inBoth, SORT_STRING);

foreach ($inBoth as $skill) {
    $clawhubMtime = file_mtime(CLAWHUB_DIR . '/' . $skill);
    $gitMtime = file_mtime(GIT_DIR . '/' . $skill);
    $diff = $clawhubMtime - $gitMtime;

    if (abs($diff) > 60) {
        if ($diff > 0) {
            $changesDetected['clawhub_newer'][] = [$skill, $diff];
        } else {
            $changesDetected['git_newer'][] = [$skill, abs($diff)];
        }
    } else {
        $changesDetected['synced'][] = $skill;
    }
}

$totalChanges = count($newInClawhub)
    + count($newInGit)
    + count($changesDetected['clawhub_newer'])
    + count($changesDetected['git_newer']);

write_to_log('Neu in ClawHub: ' . count($newInClawhub));
write_to_log('Neu in Git: ' . count($newInGit));
write_to_log('ClawHub neuer: ' . count($changesDetected['clawhub_newer']));
write_to_log('Git neuer: ' . count($changesDetected['git_newer']));
write_to_log('Synchron: ' . count($changesDetected['synced']));

if ($totalChanges === 0) {
    write_to_log("\n✅ Keine Änderungen erkannt. Sync nicht nötig.");
    write_to_log(str_repeat('=', 70));
    exit(0);
}

write_to_log("\n🔄 {$totalChanges} Änderungen erkannt - starte Synchronisation...");

$results = [
    'synced_to_git' => [],
    'synced_to_clawhub' => [],
    'up_to_date' => [],
    'errors' => [],
];

foreach ($newInClawhub as $skill) {
    try {
        if (validate_skill(CLAWHUB_DIR . '/' . $skill)) {
            write_to_log("→ Synchronisiere {$skill} zu Git...");
            if (sync_to_git($skill, false)) {
                $gitPath = GIT_DIR . '/' . $skill;
                chdir($gitPath);
                system('git init -q 2>/dev/null');
                system('git add . -f 2>/dev/null');
                system('git commit -m "Initial: ' . $skill . '" -q 2>/dev/null');
                $results['synced_to_git'][] = $skill;
                write_to_log("  ✓ {$skill} synchronisiert");
            }
        } else {
            $results['errors'][] = "{$skill} (invalid)";
        }
    } catch (Throwable $e) {
        write_to_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = $skill;
    }
}

foreach ($newInGit as $skill) {
    try {
        if (validate_skill(GIT_DIR . '/' . $skill)) {
            write_to_log("→ Synchronisiere {$skill} zu ClawHub...");
            if (sync_to_clawhub($skill, false)) {
                $results['synced_to_clawhub'][] = $skill;
                write_to_log("  ✓ {$skill} synchronisiert");
            }
        } else {
            $results['errors'][] = "{$skill} (invalid)";
        }
    } catch (Throwable $e) {
        write_to_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = $skill;
    }
}

foreach ($changesDetected['clawhub_newer'] as [$skill, $diff]) {
    try {
        write_to_log('→ Update ' . $skill . ' (ClawHub +' . sprintf('%.0f', $diff) . 's neuer)...');
        if (sync_to_git($skill, false)) {
            $gitPath = GIT_DIR . '/' . $skill;
            chdir($gitPath);
            system('git add . -f 2>/dev/null');
            $timestamp = date('Y-m-d H:i');
            system('git commit -m "Sync from ClawHub: ' . $timestamp . '" -q 2>/dev/null');
            $results['synced_to_git'][] = $skill;
            write_to_log("  ✓ {$skill} aktualisiert");
        }
    } catch (Throwable $e) {
        write_to_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = $skill;
    }
}

foreach ($changesDetected['git_newer'] as [$skill, $diff]) {
    try {
        write_to_log('→ Update ' . $skill . ' (Git +' . sprintf('%.0f', $diff) . 's neuer)...');
        if (sync_to_clawhub($skill, false)) {
            $results['synced_to_clawhub'][] = $skill;
            write_to_log("  ✓ {$skill} aktualisiert");
        }
    } catch (Throwable $e) {
        write_to_log("  ✗ ERROR: {$skill} - {$e->getMessage()}", 'ERROR');
        $results['errors'][] = $skill;
    }
}

$results['up_to_date'] = $changesDetected['synced'];

write_to_log("\n" . str_repeat('=', 70));
write_to_log('SYNCHRONISATION ABGESCHLOSSEN');
write_to_log(str_repeat('=', 70));
write_to_log('Zu Git synchronisiert:     ' . count($results['synced_to_git']));
write_to_log('Zu ClawHub synchronisiert: ' . count($results['synced_to_clawhub']));
write_to_log('Bereits aktuell:           ' . count($results['up_to_date']));
write_to_log('Fehler:                    ' . count($results['errors']));
if ($results['errors']) {
    write_to_log('  Fehlerhafte: ' . implode(', ', $results['errors']));
}
write_to_log(str_repeat('=', 70));

$stateFile = '/home/openclaw/.openclaw/workspace/db/sync_state.json';
$stateDirectory = dirname($stateFile);
if (!is_dir($stateDirectory)) {
    mkdir($stateDirectory, 0777, true);
}

$changeCounts = [];
foreach ($changesDetected as $key => $value) {
    $changeCounts[$key] = is_array($value) ? count($value) : $value;
}

$state = [
    'last_run' => date('Y-m-d\TH:i:s'),
    'results' => $results,
    'changes_detected' => $changeCounts,
];

file_put_contents($stateFile, json_encode($state, JSON_PRETTY_PRINT));
write_to_log("State gespeichert: {$stateFile}");
