#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "6fa38499f6a63eda1056e672fb283fc52d747a80c54f9ca9fb64a3d0a761e554", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "javascript"}
// sync_agent.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/**
 * Permanenter ClawHub ↔ Git Sync Agent
 * Multi-Node fähig, stündliche Ausführung
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');
const { createHash } = require('crypto');

// Import sync functions (assuming they're in a separate module)
const { syncToGit, syncToClawhub, log, validateSkill, getFileHash } = require('./sync_clawhub_git');

const CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
const GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
const STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";

// Root directory for backups
const BACKUP_ROOT = "/home/openclaw/.openclaw/workspace/backups/sync_agent";

function loadState() {
    /** Lädt den Sync-State */
    if (fs.existsSync(STATE_FILE)) {
        return JSON.parse(fs.readFileSync(STATE_FILE, 'utf8'));
    }
    return { sync_history: [], pending: [] };
}

function saveState(state) {
    /** Speichert den Sync-State */
    const dir = path.dirname(STATE_FILE);
    if (!fs.existsSync(dir)) {
        fs.mkdirSync(dir, { recursive: true });
    }
    fs.writeFileSync(STATE_FILE, JSON.stringify(state, null, 2));
}

function getAllSkills() {
    /** Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen. */
    const clawhubSkills = new Set();
    const gitSkills = new Set();

    if (fs.existsSync(CLAWHUB_DIR)) {
        for (const item of fs.readdirSync(CLAWHUB_DIR)) {
            const fullPath = path.join(CLAWHUB_DIR, item);
            if (
                fs.statSync(fullPath).isDirectory() &&
                !item.startsWith('.') &&
                !item.startsWith('_') &&
                fs.existsSync(path.join(fullPath, "SKILL.md"))
            ) {
                clawhubSkills.add(item);
            }
        }
    }

    if (fs.existsSync(GIT_DIR)) {
        for (const item of fs.readdirSync(GIT_DIR)) {
            const fullPath = path.join(GIT_DIR, item);
            if (
                fs.statSync(fullPath).isDirectory() &&
                !item.startsWith('.') &&
                !item.startsWith('_') &&
                fs.existsSync(path.join(fullPath, "SKILL.md"))
            ) {
                gitSkills.add(item);
            }
        }
    }

    return new Set([...clawhubSkills, ...gitSkills]);
}

function initGitRepo(skillPath, skillName) {
    /** Initialisiert Git-Repo wenn nötig */
    const gitDir = path.join(skillPath, ".git");
    if (!fs.existsSync(gitDir)) {
        process.chdir(skillPath);
        execSync("git init", { stdio: 'ignore' });
        execSync("git add .", { stdio: 'ignore' });
        execSync(`git commit -m "Initial commit: ${skillName} skill"`, { stdio: 'ignore' });
        log(`Git initialized for ${skillName}`);
    }
}

function backupSkillDir(skillPath, skillName) {
    /** Creates a timestamped tar.gz backup of a skill directory. */
    if (!fs.existsSync(skillPath)) {
        return;
    }
    const timestamp = new Date().toISOString().replace(/[:.]/g, '').replace('T', '').slice(0, 12);
    const backupDir = path.join(BACKUP_ROOT, timestamp);
    if (!fs.existsSync(backupDir)) {
        fs.mkdirSync(backupDir, { recursive: true });
    }
    const archiveName = `${skillName}_${timestamp}`;
    const archivePath = path.join(backupDir, archiveName);
    
    // Using system tar command since Node.js doesn't have built-in tar support
    try {
        execSync(`tar -czf "${archivePath}.tar.gz" -C "${skillPath}" .`, { stdio: 'ignore' });
        log(`Backup created for ${skillName} at ${archivePath}.tar.gz`);
    } catch (error) {
        log(`Failed to create backup for ${skillName}: ${error.message}`, "ERROR");
    }
}

function syncSkillBidirectional(skillName, dryRun = false) {
    /** Bidirektionale Synchronisation eines Skills */
    const clawhubPath = path.join(CLAWHUB_DIR, skillName);
    const gitPath = path.join(GIT_DIR, skillName);

    // Fall 1: Nur in ClawHub → zu Git
    if (fs.existsSync(clawhubPath) && !fs.existsSync(gitPath)) {
        log(`NEW in ClawHub: ${skillName} → syncing to Git`);
        if (!dryRun) {
            backupSkillDir(clawhubPath, `${skillName}_clawhub`);
        }
        if (syncToGit(skillName, dryRun)) {
            if (!dryRun) {
                initGitRepo(gitPath, skillName);
            }
            return "synced_to_git";
        }
    }

    // Fall 2: Nur in Git → zu ClawHub
    else if (fs.existsSync(gitPath) && !fs.existsSync(clawhubPath)) {
        log(`NEW in Git: ${skillName} → syncing to ClawHub`);
        if (!dryRun) {
            backupSkillDir(gitPath, `${skillName}_git`);
        }
        if (syncToClawhub(skillName, dryRun)) {
            return "synced_to_clawhub";
        }
    }

    // Fall 3: In beiden vorhanden → Vergleiche Timestamps
    else if (fs.existsSync(clawhubPath) && fs.existsSync(gitPath)) {
        // --- MODIFIZIERTE LOGIK: Robusterer Datei-Hash-Vergleich ---

        // Stelle sicher, dass beide als gültige Skills validiert werden
        if (!validateSkill(clawhubPath)) {
            log(`Validation failed for ClawHub skill: ${skillName}`, "ERROR");
            return "error";
        }
        if (!validateSkill(gitPath)) {
            log(`Validation failed for Git skill: ${skillName}`, "ERROR");
            return "error";
        }

        // Berechne Hashes für clawhub und git
        const clawhubHashes = getHashes(clawhubPath);
        const gitHashes = getHashes(gitPath);

        if (JSON.stringify(clawhubHashes) !== JSON.stringify(gitHashes)) {
            log(`Content difference detected for: ${skillName}`);

            // Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
            // Eine detailliertere Strategie (z.B. welche Version von Git übernehmen)
            // könnte hier implementiert werden, falls nötig.
            // Für jetzt: Wenn sie sich unterscheiden, priorisieren wir ClawHub > Git
            // und aktualisieren Git.

            const clawhubMtime = fs.statSync(clawhubPath).mtimeMs;
            const gitMtime = fs.statSync(gitPath).mtimeMs;
            
            const direction = clawhubMtime >= gitMtime ? "to-git" : "to-clawhub";
            log(`UPDATE: ${skillName} → syncing ${direction}`);
            if (!dryRun) {
                backupSkillDir(clawhubPath, `${skillName}_clawhub`);
                backupSkillDir(gitPath, `${skillName}_git`);
            }
            const sync = direction === "to-git" ? syncToGit : syncToClawhub;
            if (sync(skillName, dryRun)) {
                if (!dryRun && direction === "to-git") {
                    process.chdir(gitPath);
                    execSync("git add .", { stdio: 'ignore' });
                    execSync(`git commit -m "Sync from ClawHub content diff: ${new Date().toISOString().slice(0, 16).replace('T', ' ')}"`, { stdio: 'ignore' });
                }
                return direction === "to-git" ? "updated_git" : "updated_clawhub";
            } else {
                log(`Failed to sync ${skillName} to Git after content diff`, "ERROR");
                return "error";
            }
        } else {
            log(`Content is identical for: ${skillName}`);
            return "no_change";
        }
    }

    return "no_change";
}

// --- Hinzufügen dieser Hilfsfunktion ---
function getHashes(skillDir) {
    /** Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner. */
    const hashes = {};
    
    function walkDir(currentDir) {
        const items = fs.readdirSync(currentDir);
        for (const item of items) {
            const itemPath = path.join(currentDir, item);
            const relativePath = path.relative(skillDir, itemPath);
            
            // Ignoriere .git Verzeichnisse
            if (relativePath.includes('.git')) {
                continue;
            }
            
            const stat = fs.statSync(itemPath);
            if (stat.isDirectory()) {
                walkDir(itemPath);
            } else {
                hashes[relativePath] = getFileHash(itemPath);
            }
        }
    }
    
    walkDir(skillDir);
    return hashes;
}

function main() {
    /** Hauptfunktion des Sync-Agents */
    const args = process.argv.slice(2);
    const dryRun = args.includes('--dry-run');
    
    log("=== ClawHub ↔ Git Sync Agent gestartet ===");

    const state = loadState();
    const allSkills = getAllSkills();
    log(`Gefundene Skills: ${allSkills.size}`);

    const results = {
        synced_to_git: [],
        synced_to_clawhub: [],
        updated_git: [],
        updated_clawhub: [],
        no_change: [],
        errors: []
    };

    for (const skill of Array.from(allSkills).sort()) {
        try {
            const result = syncSkillBidirectional(skill, dryRun);
            results[result].push(skill);
        } catch (e) {
            log(`ERROR syncing ${skill}: ${e.message}`, "ERROR");
            results.errors.push(skill);
        }
    }

    // Zusammenfassung
    log("\n=== SYNC ZUSAMMENFASSUNG ===");
    log(`Neu in Git: ${results.synced_to_git.length} - ${results.synced_to_git}`);
    log(`Neu in ClawHub: ${results.synced_to_clawhub.length} - ${results.synced_to_clawhub}`);
    log(`Git aktualisiert: ${results.updated_git.length} - ${results.updated_git}`);
    log(`ClawHub aktualisiert: ${results.updated_clawhub.length} - ${results.updated_clawhub}`);
    log(`Keine Änderung: ${results.no_change.length}`);
    log(`Fehler: ${results.errors.length} - ${results.errors}`);

    // Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if (!dryRun) {
        if (!state.sync_history) {
            state.sync_history = [];
        }
        state.sync_history.push({
            timestamp: new Date().toISOString(),
            results: results
        });
        // Nur letzte 100 Einträge behalten
        state.sync_history = state.sync_history.slice(-100);
        saveState(state);
    }

    log("=== Sync Agent beendet ===\n");
}

if (require.main === module) {
    main();
}

module.exports = { 
    loadState, 
    saveState, 
    getAllSkills, 
    initGitRepo, 
    backupSkillDir, 
    syncSkillBidirectional, 
    getHashes,
    main
};
