<?php
// abstraction-provenance: {"artifact_sha256": "5876dc0117e72ad75e55f8005f8a2a35825da437239b6efaf4b29b59e54ded59", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "php"}
// sync_git_to_clawhub.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py
// Sync die 4 Git-Repos zu ClawHub

// Log-Funktion
function log($message) {
    echo $message . PHP_EOL;
}

// Sync-Funktion: kopiert ein Repository nach ClawHub
function sync_to_clawhub($repo, $dry_run = false) {
    $source = "/home/openclaw/.openclaw/workspace/git/" . $repo;
    $destination = "/home/openclaw/.openclaw/workspace/clawhub/" . $repo;
    if ($dry_run) {
        log("Dry run: would sync $source to $destination");
        return;
    }
    if (!file_exists($source)) {
        log("Source $source does not exist");
        return;
    }
    if (is_dir($source)) {
        if (!is_dir($destination)) {
            mkdir($destination, 0777, true);
        }
        $iterator = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($source, RecursiveDirectoryIterator::SKIP_DOTS),
            RecursiveIteratorIterator::SELF_FIRST
        );
        foreach ($iterator as $item) {
            $target = $destination . DIRECTORY_SEPARATOR . $iterator->getSubPathName();
            if ($item->isDir()) {
                if (!is_dir($target)) {
                    mkdir($target, 0777, true);
                }
            } else {
                copy($item->getPathname(), $target);
            }
        }
    } else {
        copy($source, $destination);
    }
}

// Die 4 Git-Repos die zu ClawHub müssen
$git_repos = [
    "abstractions-utils",
    "sub-agents-utils",
    "multi-nodes-utils",
    "Abstraktionen"
];

// Check if in git/
$git_path = "/home/openclaw/.openclaw/workspace/git";
foreach ($git_repos as $repo) {
    if (file_exists("$git_path/$repo")) {
        log("Syncing $repo from Git to ClawHub...");
        // Rename für sync function
        if ($repo == "Abstraktionen") {
            continue; // Skip - ist kein Skill
        }
        sync_to_clawhub($repo, false);
        log("✅ $repo synced to ClawHub");
    }
}
