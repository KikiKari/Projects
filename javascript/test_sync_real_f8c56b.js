#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "033eb87c299b121cdbcd7d51032f72fbbb7d937f9f18c55f98c0de957aae9c08", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "javascript"}
// test_sync_real.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/** Test echte Synchronisation */

import { execSync } from 'child_process';
import { existsSync, readdirSync } from 'fs';
import { join } from 'path';

// Helper function to simulate Python's os.walk behavior
function walk(dir, callback, level = 0) {
  const files = readdirSync(dir, { withFileTypes: true });
  
  for (const file of files) {
    const path = join(dir, file.name);
    if (file.isDirectory()) {
      callback(path, true, level);
      walk(path, callback, level + 1);
    } else {
      callback(path, false, level);
    }
  }
}

// Simulate the log function (assuming it's a simple logger)
function log(message) {
  console.log(message);
}

// Simulate sync_to_git function by executing Python script
function syncToGit(skill, dryRun = false) {
  try {
    const cmd = `python3 /home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.py ${skill} ${dryRun ? '--dry-run' : ''}`;
    execSync(cmd, { stdio: 'inherit' });
    return true;
  } catch (error) {
    console.error(`Sync failed: ${error.message}`);
    return false;
  }
}

// Test: db-maintainer ClawHub → Git (ECHT)
console.log("=== TEST: db-maintainer sync (REAL) ===");
const skill = "db-maintainer";
const result = syncToGit(skill, false);
console.log(`Result: ${result ? 'SUCCESS' : 'FAILED'}`);

// Prüfe Ergebnis
const target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
if (existsSync(target)) {
  console.log(`\n✅ Git-Repo erstellt: ${target}`);
  
  // Display directory tree similar to Python's os.walk
  console.log(`${target}/`);
  walk(target, (path, isDir, level) => {
    const indent = ' '.repeat(2 * (level + 1));
    const basename = path.split('/').pop();
    if (isDir) {
      console.log(`${indent}${basename}/`);
    } else {
      console.log(`${indent}${basename}`);
    }
  }, 0);
}
