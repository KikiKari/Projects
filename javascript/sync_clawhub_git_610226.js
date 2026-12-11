#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "27dfc4d5600778fcd1a57561d3cc66b3fd96033d5a0ccccce2681ec93092e5b0", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "javascript"}
// sync_clawhub_git.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("fs");
const path = require("path");
const crypto = require("crypto");
const { parseArgs } = require("node:util");

// Konfiguration
const CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
const GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
const BACKUP_DIR = "/home/openclaw/.openclaw/workspace/backups/sync";
const LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log";

// Erstelle Verzeichnisse
fs.mkdirSync(GIT_DIR, { recursive: true });
fs.mkdirSync(BACKUP_DIR, { recursive: true });
fs.mkdirSync(path.dirname(LOG_FILE), { recursive: true });

function pad2(value) {
  return String(value).padStart(2, "0");
}

function formatTimestamp(date) {
  return (
    `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())} ` +
    `${pad2(date.getHours())}:${pad2(date.getMinutes())}:${pad2(date.getSeconds())}`
  );
}

function formatBackupTimestamp(date) {
  return (
    `${date.getFullYear()}${pad2(date.getMonth() + 1)}${pad2(date.getDate())}_` +
    `${pad2(date.getHours())}${pad2(date.getMinutes())}${pad2(date.getSeconds())}`
  );
}

// Logging
function log(message, level = "INFO") {
  const timestamp = formatTimestamp(new Date());
  const entry = `[${timestamp}] [${level}] ${message}`;
  console.log(entry);
  fs.appendFileSync(LOG_FILE, entry + "\n");
}

// Validierung
function validate_skill(skillDir) {
  // Prüft Skill-Struktur - SKILL.md required, scripts/ optional
  if (!fs.existsSync(path.join(skillDir, "SKILL.md"))) {
    log(`Validation failed: ${path.basename(skillDir)} missing SKILL.md`, "ERROR");
    return false;
  }
  return true;
}

// Backup
function create_backup(source, skillName) {
  // Erstellt Backup eines Skills
  const timestamp = formatBackupTimestamp(new Date());
  const backupPath = path.join(BACKUP_DIR, `${skillName}_${timestamp}`);

  // Backup verzeichnis löschen falls es existiert
  if (fs.existsSync(backupPath)) {
    try {
      fs.rmSync(backupPath, { recursive: true, force: true });
      log(`Removed existing backup: ${backupPath}`);
    } catch (e) {
      log(`Failed to remove existing backup ${backupPath}: ${e}`, "ERROR");
      return false;
    }
  }

  try {
    fs.cpSync(source, backupPath, { recursive: true, dereference: true });
    log(`Backup created: ${backupPath}`);
    return true;
  } catch (e) {
    log(`Backup failed: ${e}`, "ERROR");
    return false;
  }
}

// Hash-Vergleich
function get_file_hash(filePath) {
  // SHA256-Hash einer Datei
  const hasher = crypto.createHash("sha256");
  hasher.update(fs.readFileSync(filePath));
  return hasher.digest("hex");
}

function walkFiles(dir, callback) {
  const entries = fs.readdirSync(dir, { withFileTypes: true });

  for (const entry of entries) {
    const fullPath = path.join(dir, entry.name);

    if (entry.isDirectory()) {
      walkFiles(fullPath, callback);
    } else if (entry.isSymbolicLink()) {
      let stat;
      try {
        stat = fs.statSync(fullPath);
      } catch {
        continue;
      }
      if (stat.isDirectory()) {
        continue;
      }
      callback(fullPath);
    } else {
      callback(fullPath);
    }
  }
}

function detectChanges(source, target) {
  const changes = [];

  walkFiles(source, (srcFile) => {
    const relDir = path.relative(source, path.dirname(srcFile)) || ".";
    const fileName = path.basename(srcFile);
    const relFile = `${relDir}/${fileName}`;
    const tgtFile = path.join(target, relDir === "." ? "" : relDir, fileName);

    if (!fs.existsSync(tgtFile)) {
      changes.push(`ADD ${relFile}`);
    } else if (get_file_hash(srcFile) !== get_file_hash(tgtFile)) {
      changes.push(`UPDATE ${relFile}`);
    }
  });

  return changes;
}

function copySkill(source, target) {
  fs.cpSync(source, target, {
    recursive: true,
    force: true,
    dereference: true,
    filter: (src) => path.basename(src) !== ".git",
  });
}

// Sync Richtung ClawHub → Git
function sync_to_git(skillName, dryRun = true) {
  // Synchronisiert ClawHub Skill zu Git
  const source = path.join(CLAWHUB_DIR, skillName);
  const target = path.join(GIT_DIR, skillName);

  if (!validate_skill(source)) {
    return false;
  }

  // Backup vor Änderungen (nur wenn target existiert)
  if (!dryRun && fs.existsSync(target)) {
    create_backup(target, skillName);
  }

  // Änderungen erkennen
  const changes = detectChanges(source, target);

  // Dry-Run Report
  if (dryRun) {
    log(`DRY-RUN: ${skillName} - ${changes.length} changes`);
    for (const change of changes) {
      log(`  ${change}`);
    }
    return true;
  }

  // Echte Synchronisation
  log(`SYNC: ${skillName} - Applying ${changes.length} changes`);
  copySkill(source, target);
  log(`SYNC: ${skillName} - Complete`);
  return true;
}

// Sync Richtung Git → ClawHub
function sync_to_clawhub(skillName, dryRun = true) {
  // Synchronisiert Git Skill zu ClawHub
  const source = path.join(GIT_DIR, skillName);
  const target = path.join(CLAWHUB_DIR, skillName);

  if (!validate_skill(source)) {
    return false;
  }

  // Backup vor Änderungen (nur wenn target existiert)
  if (!dryRun && fs.existsSync(target)) {
    create_backup(target, skillName);
  }

  // Änderungen erkennen (gleiche Logik wie oben)
  const changes = detectChanges(source, target);

  // Dry-Run Report
  if (dryRun) {
    log(`DRY-RUN: ${skillName} - ${changes.length} changes`);
    for (const change of changes) {
      log(`  ${change}`);
    }
    return true;
  }

  // Echte Synchronisation
  log(`SYNC: ${skillName} - Applying ${changes.length} changes`);
  copySkill(source, target);
  log(`SYNC: ${skillName} - Complete`);
  return true;
}

// Hauptfunktion
function main() {
  let parsed;

  try {
    parsed = parseArgs({
      options: {
        skill: { type: "string" },
        direction: { type: "string" },
        "dry-run": { type: "boolean" },
        force: { type: "boolean" },
      },
      allowPositionals: false,
    });
  } catch (e) {
    console.error(e.message);
    process.exit(2);
  }

  const skill = parsed.values.skill;
  const direction = parsed.values.direction;
  const dryRun = parsed.values["dry-run"] === true;

  const missing = [];
  if (!skill) missing.push("--skill");
  if (!direction) missing.push("--direction");

  if (missing.length > 0) {
    console.error(`error: the following arguments are required: ${missing.join(", ")}`);
    process.exit(2);
  }

  if (direction !== "to-git" && direction !== "to-clawhub") {
    console.error(
      `error: argument --direction: invalid choice: '${direction}' (choose from 'to-git', 'to-clawhub')`
    );
    process.exit(2);
  }

  log(`Starting sync: ${skill} (${direction})`);

  let success;
  if (direction === "to-git") {
    success = sync_to_git(skill, dryRun);
  } else {
    success = sync_to_clawhub(skill, dryRun);
  }

  if (!success) {
    log("Sync failed", "ERROR");
    process.exit(1);
  }

  log("Sync completed");
}

main();
