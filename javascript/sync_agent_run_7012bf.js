#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "90e013d165f648df7cf416da0095671a5db88ab47a6a7c58f2d8587a823874d5", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "javascript"}
// sync_agent_run.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

/**
 * ClawHub ↔ Git Sync Agent - Produktionslauf
 */
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');
const { sync_to_git, sync_to_clawhub, log, validate_skill } = require('/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.js');

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';

function file_mtime(dirPath) {
  try {
    let maxMtime = 0;
    function walk(currentPath) {
      const entries = fs.readdirSync(currentPath, { withFileTypes: true });
      for (const entry of entries) {
        const fullPath = path.join(currentPath, entry.name);
        if (fullPath.includes('.git')) continue;
        if (entry.isFile()) {
          const stat = fs.statSync(fullPath);
          const mtime = stat.mtimeMs / 1000;
          if (mtime > maxMtime) {
            maxMtime = mtime;
          }
        } else if (entry.isDirectory()) {
          walk(fullPath);
        }
      }
    }
    walk(dirPath);
    return maxMtime;
  } catch (e) {
    return 0;
  }
}

function nowIso() {
  const d = new Date();
  const pad = (n, len = 2) => String(n).padStart(len, '0');
  const year = d.getFullYear();
  const month = pad(d.getMonth() + 1);
  const day = pad(d.getDate());
  const hours = pad(d.getHours());
  const minutes = pad(d.getMinutes());
  const seconds = pad(d.getSeconds());
  const ms = pad(d.getMilliseconds(), 3);
  return `${year}-${month}-${day}T${hours}:${minutes}:${seconds}.${ms}`;
}

function formatDateTime() {
  const d = new Date();
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

log("=".repeat(70));
log("CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF");
log(`Zeitstempel: ${nowIso()}`);
log("=".repeat(70));

const clawhubSkills = new Set(
  fs.readdirSync(CLAWHUB_DIR, { withFileTypes: true })
    .filter(d => d.isDirectory() && !d.name.startsWith('.'))
    .map(d => d.name)
);

const gitSkills = new Set(
  fs.readdirSync(GIT_DIR, { withFileTypes: true })
    .filter(d => d.isDirectory() && !d.name.startsWith('.'))
    .map(d => d.name)
);

const results = {
  synced_to_git: [],
  synced_to_clawhub: [],
  up_to_date: [],
  errors: []
};

// 1. NEU in ClawHub → zu Git syncen
log("\n[PHASE 1] ClawHub → Git Synchronisation");
log("-".repeat(40));

const newInClawhub = Array.from(clawhubSkills).filter(s => !gitSkills.has(s)).sort();
for (const skill of newInClawhub) {
  try {
    if (validate_skill(path.join(CLAWHUB_DIR, skill))) {
      log(`→ Synchronisiere ${skill} zu Git...`);
      if (sync_to_git(skill, false)) {
        // Git init
        const gitPath = path.join(GIT_DIR, skill);
        try { execSync('git init -q', { cwd: gitPath, stdio: 'ignore' }); } catch (e) {}
        try { execSync('git add . -f', { cwd: gitPath, stdio: 'ignore' }); } catch (e) {}
        const dt = formatDateTime();
        try { execSync(`git commit -m "Initial: ${skill}" -q`, { cwd: gitPath, stdio: 'ignore' }); } catch (e) {}
        results.synced_to_git.push(skill);
        log(`  ✓ ${skill} synchronisiert & Git initialisiert`);
      } else {
        results.errors.push(`${skill} (sync failed)`);
      }
    } else {
      results.errors.push(`${skill} (invalid)`);
    }
  } catch (e) {
    log(`  ✗ ERROR: ${skill} - ${e.message}`, "ERROR");
    results.errors.push(`${skill} (exception)`);
  }
}

// 2. In beiden - prüfe Änderungen
log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
log("-".repeat(40));

const inBoth = Array.from(clawhubSkills).filter(s => gitSkills.has(s)).sort();
for (const skill of inBoth) {
  try {
    const cMtime = file_mtime(path.join(CLAWHUB_DIR, skill));
    const gMtime = file_mtime(path.join(GIT_DIR, skill));
    const diff = cMtime - gMtime;

    if (Math.abs(diff) > 60) {
      if (diff > 0) {
        log(`→ ${skill}: ClawHub neuer (+${diff.toFixed(0)}s) → sync zu Git`);
        if (sync_to_git(skill, false)) {
          const gitPath = path.join(GIT_DIR, skill);
          try { execSync('git add . -f', { cwd: gitPath, stdio: 'ignore' }); } catch (e) {}
          const dt = formatDateTime();
          try { execSync(`git commit -m "Sync from ClawHub: ${dt}" -q`, { cwd: gitPath, stdio: 'ignore' }); } catch (e) {}
          results.synced_to_git.push(skill);
        } else {
          results.errors.push(`${skill} (update failed)`);
        }
      } else {
        log(`→ ${skill}: Git neuer (+${Math.abs(diff).toFixed(0)}s) → sync zu ClawHub`);
        if (sync_to_clawhub(skill, false)) {
          results.synced_to_clawhub.push(skill);
        } else {
          results.errors.push(`${skill} (update failed)`);
        }
      }
    } else {
      results.up_to_date.push(skill);
    }
  } catch (e) {
    log(`  ✗ ERROR: ${skill} - ${e.message}`, "ERROR");
    results.errors.push(`${skill} (exception)`);
  }
}

// ZUSAMMENFASSUNG
log("\n" + "=".repeat(70));
log("SYNCHRONISATION ABGESCHLOSSEN");
log("=".repeat(70));
log(`Zu Git synchronisiert:     ${results.synced_to_git.length}`);
if (results.synced_to_git.length) {
  log(`  ${results.synced_to_git.join(', ')}`);
}
log(`Zu ClawHub synchronisiert: ${results.synced_to_clawhub.length}`);
if (results.synced_to_clawhub.length) {
  log(`  ${results.synced_to_clawhub.join(', ')}`);
}
log(`Bereits aktuell:           ${results.up_to_date.length}`);
log(`Fehler:                    ${results.errors.length}`);
if (results.errors.length) {
  log(`  ${results.errors.join(', ')}`);
}
log("=".repeat(70));

// Speichere State
const STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";
fs.mkdirSync(path.dirname(STATE_FILE), { recursive: true });
const state = { last_run: nowIso(), results: results };
fs.writeFileSync(STATE_FILE, JSON.stringify(state, null, 2));
log(`State gespeichert: ${STATE_FILE}`);
