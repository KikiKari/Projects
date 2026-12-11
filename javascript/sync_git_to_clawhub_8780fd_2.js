#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "726f4df49cd4fc5223707fdaf1fc351daabbee6c8bcedae0a9407b0d07ca5814", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "javascript"}
// sync_git_to_clawhub.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

/**
 * Sync die 4 Git-Repos zu ClawHub
 */

"use strict";

const fs = require('fs');
const path = require('path');

// Import der Sync-Funktionen
const { sync_to_clawhub, log } = require('/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git');

// Die 4 Git-Repos die zu ClawHub müssen
const git_repos = [
    "abstractions-utils",
    "sub-agents-utils",
    "multi-nodes-utils",
    "Abstraktionen"
];

// Check if in git/
const git_path = "/home/openclaw/.openclaw/workspace/git";
for (const repo of git_repos) {
    if (fs.existsSync(path.join(git_path, repo))) {
        log(`Syncing ${repo} from Git to ClawHub...`);
        // Rename für sync function
        if (repo === "Abstraktionen") {
            continue; // Skip - ist kein Skill
        }
        sync_to_clawhub(repo, { dry_run: false });
        log(`✅ ${repo} synced to ClawHub`);
    }
}
