#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "f77f9fcdebd6facb1c4d6d26f414a778a3973281bcc8adf945fafb2a84ba4bc7", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "javascript"}
// sync_clawhub_git.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const WORKSPACE_ROOT = path.resolve(__dirname, "..");
const CLAWHUB_DIR = path.join(WORKSPACE_ROOT, "skills");
const GIT_DIR = path.join(WORKSPACE_ROOT, "git", "skills");
const BACKUP_DIR = path.join(WORKSPACE_ROOT, "backups", "sync");
const LOG_FILE = path.join(WORKSPACE_ROOT, "logs", "sync-agent.log");
const IGNORED_NAMES = new Set([
  ".git",
  ".clawhub",
  "node_modules",
  "__pycache__",
  ".pytest_cache",
]);
const RESERVED_SKILL_NAMES = new Set([
  "github-clones",
  "skills",
  "backups",
  ".restore",
  "git",
  "Abstraktionen",
]);
const PRESERVED_TARGET_NAMES = IGNORED_NAMES;

fs.mkdirSync(GIT_DIR, { recursive: true });
fs.mkdirSync(BACKUP_DIR, { recursive: true });
fs.mkdirSync(path.dirname(LOG_FILE), { recursive: true });

function log(message, level = "INFO") {
  const now = new Date();
  const timestamp = [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, "0"),
    String(now.getDate()).padStart(2, "0"),
  ].join("-") + " " + [
    String(now.getHours()).padStart(2, "0"),
    String(now.getMinutes()).padStart(2, "0"),
    String(now.getSeconds()).padStart(2, "0"),
  ].join(":");
  const entry = `[${timestamp}] [${level}] ${message}`;
  console.log(entry);
  fs.appendFileSync(LOG_FILE, `${entry}\n`);
}

function exists(filePath) {
  try {
    fs.accessSync(filePath);
    return true;
  } catch {
    return false;
  }
}

function validateSkill(skillDir) {
  const name = path.basename(skillDir);
  if (RESERVED_SKILL_NAMES.has(name)) {
    log(`Validation failed: ${name} is reserved and must not be synced as a skill`, "ERROR");
    return false;
  }
  if (!exists(path.join(skillDir, "SKILL.md"))) {
    log(`Validation failed: ${name} missing SKILL.md`, "ERROR");
    return false;
  }
  return true;
}

function isIgnoredPath(relativePath) {
  const parts = relativePath ? relativePath.split(path.sep) : [];
  return parts.some((part) => IGNORED_NAMES.has(part)) ||
    path.extname(relativePath) === ".pyc";
}

function isGeneratedDuplicatePath(root, relativePath) {
  const parts = relativePath ? relativePath.split(path.sep) : [];
  if (parts.length === 0) {
    return false;
  }
  if (parts[0] === path.basename(root)) {
    return true;
  }
  return parts.some((part, index) => index > 0 && part === parts[index - 1]);
}

function* iterSyncFiles(root) {
  function* walk(currentRoot, relativeRoot) {
    let entries;
    try {
      entries = fs.readdirSync(currentRoot, { withFileTypes: true });
    } catch {
      return;
    }

    const dirs = [];
    const files = [];

    for (const entry of entries) {
      const relativePath = relativeRoot
        ? path.join(relativeRoot, entry.name)
        : entry.name;

      if (entry.isDirectory()) {
        if (
          IGNORED_NAMES.has(entry.name) ||
          entry.name.startsWith("__pycache__") ||
          isGeneratedDuplicatePath(root, relativePath)
        ) {
          continue;
        }
        dirs.push([entry.name, relativePath]);
      } else if (entry.isSymbolicLink()) {
        let stats;
        try {
          stats = fs.statSync(path.join(currentRoot, entry.name));
        } catch {
          continue;
        }
        if (stats.isDirectory()) {
          continue;
        }
        files.push([entry.name, relativePath, stats.isFile()]);
      } else {
        files.push([entry.name, relativePath, entry.isFile()]);
      }
    }

    if (isIgnoredPath(relativeRoot)) {
      return;
    }

    for (const [file, relativePath, isFile] of files) {
      if (IGNORED_NAMES.has(file) || file.endsWith(".pyc")) {
        continue;
      }
      if (isIgnoredPath(relativePath)) {
        continue;
      }
      if (isGeneratedDuplicatePath(root, relativePath)) {
        continue;
      }
      if (file === "SKILL.md" && relativePath !== "SKILL.md") {
        continue;
      }
      if (!isFile) {
        continue;
      }
      yield [path.join(currentRoot, file), relativePath];
    }

    for (const [directory, relativePath] of dirs) {
      yield* walk(path.join(currentRoot, directory), relativePath);
    }
  }

  yield* walk(root, "");
}

function removeRecursively(filePath) {
  const stats = fs.lstatSync(filePath);
  if (stats.isDirectory() && !stats.isSymbolicLink()) {
    fs.rmSync(filePath, { recursive: true });
  } else {
    fs.unlinkSync(filePath);
  }
}

function resetSyncTarget(target) {
  fs.mkdirSync(target, { recursive: true });
  for (const child of fs.readdirSync(target)) {
    if (PRESERVED_TARGET_NAMES.has(child)) {
      continue;
    }
    removeRecursively(path.join(target, child));
  }
}

function copyFileWithMetadata(source, destination) {
  fs.copyFileSync(source, destination);
  const stats = fs.statSync(source);
  fs.chmodSync(destination, stats.mode);
  fs.utimesSync(destination, stats.atime, stats.mtime);
}

function copySyncFiles(source, target) {
  resetSyncTarget(target);
  for (const [srcFile, relativePath] of iterSyncFiles(source)) {
    const destFile = path.join(target, relativePath);
    fs.mkdirSync(path.dirname(destFile), { recursive: true });
    copyFileWithMetadata(srcFile, destFile);
  }
}

function copyTree(source, destination) {
  fs.mkdirSync(destination, { recursive: true });
  for (const name of fs.readdirSync(source)) {
    if (IGNORED_NAMES.has(name) || name.endsWith(".pyc")) {
      continue;
    }
    const sourcePath = path.join(source, name);
    const destinationPath = path.join(destination, name);
    const stats = fs.statSync(sourcePath);
    if (stats.isDirectory()) {
      copyTree(sourcePath, destinationPath);
    } else if (stats.isFile()) {
      fs.mkdirSync(path.dirname(destinationPath), { recursive: true });
      copyFileWithMetadata(sourcePath, destinationPath);
    }
  }
  const stats = fs.statSync(source);
  fs.chmodSync(destination, stats.mode);
  fs.utimesSync(destination, stats.atime, stats.mtime);
}

function createBackup(source, skillName) {
  const now = new Date();
  const timestamp = [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, "0"),
    String(now.getDate()).padStart(2, "0"),
  ].join("") + "_" + [
    String(now.getHours()).padStart(2, "0"),
    String(now.getMinutes()).padStart(2, "0"),
    String(now.getSeconds()).padStart(2, "0"),
  ].join("");
  const backupPath = path.join(BACKUP_DIR, `${skillName}_${timestamp}`);

  if (exists(backupPath)) {
    try {
      fs.rmSync(backupPath, { recursive: true });
      log(`Removed existing backup: ${backupPath}`);
    } catch (error) {
      log(`Failed to remove existing backup ${backupPath}: ${error.message}`, "ERROR");
      return false;
    }
  }

  try {
    copyTree(source, backupPath);
    log(`Backup created: ${backupPath}`);
    return true;
  } catch (error) {
    log(`Backup failed: ${error.message}`, "ERROR");
    return false;
  }
}

function getFileHash(filePath) {
  try {
    if (!fs.statSync(filePath).isFile()) {
      return "";
    }
    const hash = crypto.createHash("sha256");
    const data = fs.readFileSync(filePath);
    hash.update(data);
    return hash.digest("hex");
  } catch (error) {
    log(`Failed to hash ${filePath}: ${error.message}`, "ERROR");
    return "";
  }
}

function syncSkill(skillName, sourceDir, targetDir, dryRun) {
  const source = path.join(sourceDir, skillName);
  const target = path.join(targetDir, skillName);

  if (!validateSkill(source)) {
    return false;
  }

  if (!dryRun && exists(target)) {
    createBackup(target, skillName);
  }

  const changes = [];
  for (const [srcFile, relativePath] of iterSyncFiles(source)) {
    const targetFile = path.join(target, relativePath);
    if (!exists(targetFile)) {
      changes.push(`ADD ${relativePath}`);
    } else if (getFileHash(srcFile) !== getFileHash(targetFile)) {
      changes.push(`UPDATE ${relativePath}`);
    }
  }

  if (dryRun) {
    log(`DRY-RUN: ${skillName} - ${changes.length} changes`);
    for (const change of changes) {
      log(`  ${change}`);
    }
    return true;
  }

  log(`SYNC: ${skillName} - Applying ${changes.length} changes`);
  copySyncFiles(source, target);
  log(`SYNC: ${skillName} - Complete`);
  return true;
}

function parseArgs(argv) {
  const args = {
    skill: undefined,
    direction: undefined,
    dryRun: false,
    force: false,
  };

  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];

    if (arg === "--help" || arg === "-h") {
      console.log(
        "usage: sync_clawhub_git.js --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n\n" +
        "Bidirektionaler Sync ClawHub ↔ Git\n\n" +
        "options:\n" +
        "  --skill SKILL       Skill name\n" +
        "  --direction {to-git,to-clawhub}\n" +
        "  --dry-run           Nur Änderungen anzeigen\n" +
        "  --force             Ohne Backup\n"
      );
      process.exit(0);
    } else if (arg === "--dry-run") {
      args.dryRun = true;
    } else if (arg === "--force") {
      args.force = true;
    } else if (arg === "--skill" || arg === "--direction") {
      if (i + 1 >= argv.length) {
        argumentError(`argument ${arg}: expected one argument`);
      }
      const value = argv[++i];
      if (arg === "--skill") {
        args.skill = value;
      } else {
        args.direction = value;
      }
    } else if (arg.startsWith("--skill=")) {
      args.skill = arg.slice("--skill=".length);
    } else if (arg.startsWith("--direction=")) {
      args.direction = arg.slice("--direction=".length);
    } else {
      argumentError(`unrecognized arguments: ${arg}`);
    }
  }

  if (args.skill === undefined) {
    argumentError("the following arguments are required: --skill");
  }
  if (args.direction === undefined) {
    argumentError("the following arguments are required: --direction");
  }
  if (args.direction !== "to-git" && args.direction !== "to-clawhub") {
    argumentError(`argument --direction: invalid choice: '${args.direction}' (choose from 'to-git', 'to-clawhub')`);
  }

  return args;
}

function argumentError(message) {
  console.error(`usage: sync_clawhub_git.js --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]`);
  console.error(`sync_clawhub_git.js: error: ${message}`);
  process.exit(2);
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  log(`Starting sync: ${args.skill} (${args.direction})`);

  const success = args.direction === "to-git"
    ? syncSkill(args.skill, CLAWHUB_DIR, GIT_DIR, args.dryRun)
    : syncSkill(args.skill, GIT_DIR, CLAWHUB_DIR, args.dryRun);

  if (!success) {
    log("Sync failed", "ERROR");
    process.exit(1);
  }

  log("Sync completed");
}

main();
