#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "0c34bafa61adcfb32d84d68123efdbd7810293e6451f8e5d7cbb15f46b261cc8", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "javascript"}
// sync_bulk.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

/**
 * Bulk Sync - Synchronisiert alle Skills
 */

const fs = require('node:fs');
const path = require('node:path');
const { parseArgs } = require('node:util');

// Import sync functions
const syncModule = require('/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.js');
const { sync_to_git, sync_to_clawhub, log, validate_skill } = syncModule;

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';

function getMaxMtime(dir, excludeGit = false) {
  let maxMtime = -Infinity;
  let found = false;

  function walk(currentDir) {
    const entries = fs.readdirSync(currentDir);
    for (const name of entries) {
      const fullPath = path.join(currentDir, name);
      let stat;
      try {
        stat = fs.statSync(fullPath);
      } catch (e) {
        // Ignoriere defekte Symlinks
        continue;
      }
      if (stat.isDirectory()) {
        walk(fullPath);
      } else if (stat.isFile()) {
        if (excludeGit && fullPath.includes('.git')) {
          continue;
        }
        if (stat.mtimeMs > maxMtime) {
          maxMtime = stat.mtimeMs;
        }
        found = true;
      }
    }
  }

  walk(dir);
  if (!found) {
    throw new Error('max() arg is an empty sequence');
  }
  return maxMtime / 1000;
}

function sync_all_skills(dry_run = true) {
  // Alle Skills finden
  const allSkills = new Set();
  if (fs.existsSync(CLAWHUB_DIR)) {
    for (const d of fs.readdirSync(CLAWHUB_DIR, { withFileTypes: true })) {
      if (d.isDirectory() && !d.name.startsWith('.')) {
        allSkills.add(d.name);
      }
    }
  }
  if (fs.existsSync(GIT_DIR)) {
    for (const d of fs.readdirSync(GIT_DIR, { withFileTypes: true })) {
      if (d.isDirectory() && !d.name.startsWith('.')) {
        allSkills.add(d.name);
      }
    }
  }

  log(`Bulk Sync: ${allSkills.size} Skills gefunden`);

  const results = {
    synced: [],
    skipped: [],
    failed: []
  };

  for (const skill of Array.from(allSkills).sort()) {
    const clawhubPath = path.join(CLAWHUB_DIR, skill);
    const gitPath = path.join(GIT_DIR, skill);

    try {
      // Nur in ClawHub → zu Git
      if (fs.existsSync(clawhubPath) && !fs.existsSync(gitPath)) {
        if (validate_skill(clawhubPath)) {
          log(`Syncing ${skill} to Git...`);
          if (sync_to_git(skill, dry_run)) {
            results.synced.push(`${skill} → Git`);
          } else {
            results.failed.push(skill);
          }
        } else {
          results.skipped.push(`${skill} (validation failed)`);
        }
      }
      // Nur in Git → zu ClawHub
      else if (fs.existsSync(gitPath) && !fs.existsSync(clawhubPath)) {
        if (validate_skill(gitPath)) {
          log(`Syncing ${skill} to ClawHub...`);
          if (sync_to_clawhub(skill, dry_run)) {
            results.synced.push(`${skill} → ClawHub`);
          } else {
            results.failed.push(skill);
          }
        } else {
          results.skipped.push(`${skill} (validation failed)`);
        }
      }
      // In beiden - prüfe ob Update nötig
      else if (fs.existsSync(clawhubPath) && fs.existsSync(gitPath)) {
        // Vereinfachte Prüfung
        const clawhubMtime = getMaxMtime(clawhubPath);
        const gitMtime = getMaxMtime(gitPath, true);

        if (Math.abs(clawhubMtime - gitMtime) > 60) {
          if (clawhubMtime > gitMtime) {
            log(`Updating ${skill} in Git...`);
            if (sync_to_git(skill, dry_run)) {
              results.synced.push(`${skill} → Git (update)`);
            } else {
              results.failed.push(skill);
            }
          } else {
            log(`Updating ${skill} in ClawHub...`);
            if (sync_to_clawhub(skill, dry_run)) {
              results.synced.push(`${skill} → ClawHub (update)`);
            } else {
              results.failed.push(skill);
            }
          }
        } else {
          results.skipped.push(`${skill} (already synced)`);
        }
      }
    } catch (e) {
      log(`Error processing ${skill}: ${e}`, 'ERROR');
      results.failed.push(skill);
    }
  }

  // Zusammenfassung
  console.log('\n' + '='.repeat(60));
  console.log(`Bulk Sync ${dry_run ? 'DRY-RUN' : 'EXECUTED'} - Zusammenfassung`);
  console.log('='.repeat(60));
  console.log(`✅ Synchronisiert: ${results.synced.length}`);
  for (const item of results.synced) {
    console.log(`   - ${item}`);
  }
  console.log(`\n⏭️  Übersprungen: ${results.skipped.length}`);
  if (results.skipped.length <= 10) {
    for (const item of results.skipped) {
      console.log(`   - ${item}`);
    }
  } else {
    console.log(`   - ${results.skipped.length} Skills (bereits synchron oder Validierung fehlgeschlagen)`);
  }
  console.log(`\n❌ Fehlgeschlagen: ${results.failed.length}`);
  for (const item of results.failed) {
    console.log(`   - ${item}`);
  }
  console.log('='.repeat(60));
}

function main() {
  const { values } = parseArgs({
    options: {
      'dry-run': { type: 'boolean' },
      'execute': { type: 'boolean' }
    }
  });

  const dryRun = values['dry-run'] || false;
  const execute = values['execute'] || false;

  if (!dryRun && !execute) {
    console.log('Bitte --dry-run oder --execute angeben');
    process.exit(1);
  }

  sync_all_skills(dryRun);
}

if (require.main === module) {
  main();
}
