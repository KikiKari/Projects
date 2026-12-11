<?php
// abstraction-provenance: {"artifact_sha256": "f2268b4147802de35134f6aebc356e726c836c1c538d6205541eaa143e5adc76", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "php"}
// sync_git_to_clawhub.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py
/**
 * Sync die aktiven Skill-Repositories zu ClawHub.
 */

require_once '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.php';

// Nur aktive Skill-Repositories synchronisieren.
$git_repos = [
    'sub-agents-utils',
    'multi-nodes-utils',
];

// Check if in git/
$git_path = '/home/openclaw/.openclaw/workspace/git';
foreach ($git_repos as $repo) {
    if (file_exists($git_path . '/' . $repo)) {
        \SyncClawhubGit\log('Syncing ' . $repo . ' from Git to ClawHub...');
        \SyncClawhubGit\sync_to_clawhub($repo, false);
        \SyncClawhubGit\log('✅ ' . $repo . ' synced to ClawHub');
    }
}
