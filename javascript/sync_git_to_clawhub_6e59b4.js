#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "b9a2b7377e62da082558fe887d05b94854a5794a58d81cbbd140afe333dc0f1f", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "javascript"}
// sync_git_to_clawhub.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

"use strict";

/**
 * Sync die aktiven Skill-Repositories zu ClawHub.
 */

const fs = require("node:fs");
const path = require("node:path");

const WORKSPACE = "/home/openclaw/.openclaw/workspace";
const GIT_PATH = path.join(WORKSPACE, "git");
const CLAWHUB_PATH = path.join(WORKSPACE, "clawhub");

/**
 * Schreibt eine Log-Zeile mit Zeitstempel auf stdout.
 * @param {string} message
 */
function log(message) {
  const stamp = new Date().toISOString().replace("T", " ").slice(0, 19);
  process.stdout.write(`[${stamp}] ${message}\n`);
}

/**
 * Zaehlt alle regulaeren Dateien unterhalb eines Verzeichnisses.
 * @param {string} dir
 * @returns {number}
 */
function countFiles(dir) {
  let total = 0;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      total += countFiles(full);
    } else if (entry.isFile()) {
      total += 1;
    }
  }
  return total;
}

/**
 * Kopiert ein Git-Repository aus dem Workspace nach ClawHub.
 * @param {string} repo
 * @param {{dryRun?: boolean}} [options]
 * @returns {{repo: string, source: string, target: string, dryRun: boolean, files: number}}
 */
function syncToClawhub(repo, { dryRun = false } = {}) {
  const source = path.join(GIT_PATH, repo);
  const target = path.join(CLAWHUB_PATH, repo);

  if (!fs.existsSync(source)) {
    throw new Error(`Repository nicht gefunden: ${source}`);
  }

  log(`Sync ${repo}: ${source} -> ${target}${dryRun ? " (dry-run)" : ""}`);

  if (dryRun) {
    return { repo, source, target, dryRun: true, files: 0 };
  }

  fs.mkdirSync(target, { recursive: true });
  fs.cpSync(source, target, {
    recursive: true,
    force: true,
    filter: (src) => path.basename(src) !== ".git",
  });

  const files = countFiles(target);
  log(`Sync abgeschlossen: ${repo} (${files} Dateien)`);

  return { repo, source, target, dryRun: false, files };
}

// Nur aktive Skill-Repositories synchronisieren.
const gitRepos = [
  "sub-agents-utils",
  "multi-nodes-utils",
];

// Pruefen, ob im git/-Verzeichnis vorhanden.
for (const repo of gitRepos) {
  if (fs.existsSync(path.join(GIT_PATH, repo))) {
    log(`Syncing ${repo} from Git to ClawHub...`);
    syncToClawhub(repo, { dryRun: false });
    log(`✅ ${repo} synced to ClawHub`);
  }
}
