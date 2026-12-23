<?php
// abstraction-provenance: {"artifact_sha256": "287b48761a81797e69d4ea2b515c4f8e3676d606ab7395b308283e27a0ee9748", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "php"}
// sync_status.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';
const STATE_FILE = '/home/openclaw/.openclaw/workspace/db/sync_state.json';

function latestFileModificationTime(string $directory, bool $excludeGit): int
{
    $latest = null;
    $iterator = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($directory, FilesystemIterator::SKIP_DOTS)
    );

    foreach ($iterator as $file) {
        if (!$file->isFile()) {
            continue;
        }

        $path = $file->getPathname();
        if ($excludeGit && str_contains($path, '.git')) {
            continue;
        }

        $mtime = $file->getMTime();
        $latest = $latest === null ? $mtime : max($latest, $mtime);
    }

    if ($latest === null) {
        throw new RuntimeException('No files found');
    }

    return $latest;
}

function check_skill_status(string $skill_name): array
{
    $clawhubPath = CLAWHUB_DIR . DIRECTORY_SEPARATOR . $skill_name;
    $gitPath = GIT_DIR . DIRECTORY_SEPARATOR . $skill_name;
    $inClawhub = file_exists($clawhubPath);
    $inGit = file_exists($gitPath);

    $status = [
        'name' => $skill_name,
        'in_clawhub' => $inClawhub,
        'in_git' => $inGit,
        'has_git_repo' => $inGit ? file_exists($gitPath . DIRECTORY_SEPARATOR . '.git') : false,
        'status' => 'unknown',
        'last_modified' => [],
    ];

    if ($inClawhub && !$inGit) {
        $status['status'] = 'only_clawhub';
    } elseif ($inGit && !$inClawhub) {
        $status['status'] = 'only_git';
    } elseif ($inClawhub && $inGit) {
        try {
            $clawhubMtime = latestFileModificationTime($clawhubPath, false);
            $gitMtime = latestFileModificationTime($gitPath, true);

            $status['last_modified']['clawhub'] = date('Y-m-d H:i:s', $clawhubMtime);
            $status['last_modified']['git'] = date('Y-m-d H:i:s', $gitMtime);

            if (abs($clawhubMtime - $gitMtime) < 60) {
                $status['status'] = 'synced';
            } elseif ($clawhubMtime > $gitMtime) {
                $status['status'] = 'clawhub_newer';
            } else {
                $status['status'] = 'git_newer';
            }
        } catch (Throwable $exception) {
            $status['status'] = 'error';
        }
    }

    return $status;
}

function main(): void
{
    echo str_repeat('=', 80) . PHP_EOL;
    echo "ClawHub ↔ Git Sync Status" . PHP_EOL;
    echo str_repeat('=', 80) . PHP_EOL;
    echo 'Zeitpunkt: ' . date('Y-m-d H:i:s') . PHP_EOL . PHP_EOL;

    $allSkills = [];

    foreach ([CLAWHUB_DIR, GIT_DIR] as $directory) {
        if (!is_dir($directory)) {
            continue;
        }

        foreach (new DirectoryIterator($directory) as $entry) {
            if ($entry->isDot() || !$entry->isDir() || str_starts_with($entry->getFilename(), '.')) {
                continue;
            }
            $allSkills[$entry->getFilename()] = true;
        }
    }

    $skills = array_keys($allSkills);
    sort($skills, SORT_STRING);

    $categories = [
        'synced' => [],
        'clawhub_newer' => [],
        'git_newer' => [],
        'only_clawhub' => [],
        'only_git' => [],
        'error' => [],
    ];

    foreach ($skills as $skill) {
        $status = check_skill_status($skill);
        $categories[$status['status']][] = $status;
    }

    echo '📊 Gesamt: ' . count($skills) . " Skills" . PHP_EOL . PHP_EOL;

    if ($categories['synced']) {
        echo '✅ Synchronisiert (' . count($categories['synced']) . ')' . PHP_EOL;
        foreach ($categories['synced'] as $skill) {
            echo '   - ' . $skill['name'] . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if ($categories['clawhub_newer']) {
        echo '🔄 ClawHub neuer (' . count($categories['clawhub_newer']) . ')' . PHP_EOL;
        foreach ($categories['clawhub_newer'] as $skill) {
            echo '   - ' . $skill['name'] . ' (ClawHub: ' . $skill['last_modified']['clawhub'] . ')' . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if ($categories['git_newer']) {
        echo '🔄 Git neuer (' . count($categories['git_newer']) . ')' . PHP_EOL;
        foreach ($categories['git_newer'] as $skill) {
            echo '   - ' . $skill['name'] . ' (Git: ' . $skill['last_modified']['git'] . ')' . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if ($categories['only_clawhub']) {
        echo '📦 Nur in ClawHub (' . count($categories['only_clawhub']) . ')' . PHP_EOL;
        foreach ($categories['only_clawhub'] as $skill) {
            echo '   - ' . $skill['name'] . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if ($categories['only_git']) {
        echo '📁 Nur in Git (' . count($categories['only_git']) . ')' . PHP_EOL;
        foreach ($categories['only_git'] as $skill) {
            echo '   - ' . $skill['name'] . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if ($categories['error']) {
        echo '❌ Fehler (' . count($categories['error']) . ')' . PHP_EOL;
        foreach ($categories['error'] as $skill) {
            echo '   - ' . $skill['name'] . PHP_EOL;
        }
        echo PHP_EOL;
    }

    if (file_exists(STATE_FILE)) {
        $state = json_decode(file_get_contents(STATE_FILE), true, 512, JSON_THROW_ON_ERROR);
        $lastRuns = array_keys($state['last_sync'] ?? []);
        if ($lastRuns) {
            echo '📅 Letzter automatischer Sync: ' . $lastRuns[count($lastRuns) - 1] . PHP_EOL;
        }
    }

    echo str_repeat('=', 80) . PHP_EOL;
}

if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === __FILE__) {
    main();
}
