#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c542dc775cbab144e17aeb0905d34bbaea9c32d53acdec07e578e2d034c22af2", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "javascript"}
// sync_status.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/**
 * Sync Status - Zeigt Status aller Skills
 */

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

// Konfiguration
const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';
const STATE_FILE = '/home/openclaw/.openclaw/workspace/db/sync_state.json';

/**
 * Berechnet Hash einer Datei
 */
function getFileHash(filePath) {
    const hash = crypto.createHash('md5');
    const fileBuffer = fs.readFileSync(filePath);
    hash.update(fileBuffer);
    return hash.digest('hex');
}

/**
 * Prüft Status eines Skills
 */
function checkSkillStatus(skillName) {
    const clawhubPath = path.join(CLAWHUB_DIR, skillName);
    const gitPath = path.join(GIT_DIR, skillName);
    
    const status = {
        name: skillName,
        in_clawhub: fs.existsSync(clawhubPath),
        in_git: fs.existsSync(gitPath),
        has_git_repo: fs.existsSync(path.join(gitPath, '.git')),
        status: 'unknown',
        last_modified: {}
    };
    
    // Wenn Git-Ordner nicht existiert, dann has_git_repo auf false setzen
    if (!status.in_git) {
        status.has_git_repo = false;
    }
    
    // Status bestimmen
    if (status.in_clawhub && !status.in_git) {
        status.status = 'only_clawhub';
    } else if (status.in_git && !status.in_clawhub) {
        status.status = 'only_git';
    } else if (status.in_clawhub && status.in_git) {
        // Timestamps vergleichen
        try {
            // Finde alle Dateien und hole das neueste Modified Datum
            let clawhubFiles = [];
            function walkDir(dir) {
                const files = fs.readdirSync(dir);
                for (const file of files) {
                    const filePath = path.join(dir, file);
                    const stat = fs.statSync(filePath);
                    if (stat.isDirectory()) {
                        walkDir(filePath);
                    } else {
                        clawhubFiles.push({ path: filePath, mtime: stat.mtime.getTime() });
                    }
                }
            }
            walkDir(clawhubPath);
            const clawhubMaxTime = Math.max(...clawhubFiles.map(f => f.mtime));
            
            // Für Git das gleiche
            let gitFiles = [];
            function walkGitDir(dir) {
                const files = fs.readdirSync(dir);
                for (const file of files) {
                    if (file === '.git') continue;
                    const filePath = path.join(dir, file);
                    const stat = fs.statSync(filePath);
                    if (stat.isDirectory()) {
                        walkGitDir(filePath);
                    } else {
                        gitFiles.push({ path: filePath, mtime: stat.mtime.getTime() });
                    }
                }
            }
            walkGitDir(gitPath);
            const gitMaxTime = Math.max(...gitFiles.map(f => f.mtime));
            
            status.last_modified.clawhub = new Date(clawhubMaxTime).toISOString().replace('T', ' ').substring(0, 19);
            status.last_modified.git = new Date(gitMaxTime).toISOString().replace('T', ' ').substring(0, 19);
            
            if (Math.abs(clawhubMaxTime - gitMaxTime) < 60000) { // 60 Sekunden in ms
                status.status = 'synced';
            } else if (clawhubMaxTime > gitMaxTime) {
                status.status = 'clawhub_newer';
            } else {
                status.status = 'git_newer';
            }
        } catch (err) {
            status.status = 'error';
        }
    }
    
    return status;
}

/**
 * Hauptfunktion
 */
function main() {
    console.log('=' .repeat(80));
    console.log('ClawHub ↔ Git Sync Status');
    console.log('=' .repeat(80));
    console.log(`Zeitpunkt: ${new Date().toISOString().replace('T', ' ').substring(0, 19)}`);
    console.log();
    
    // Alle Skills finden
    let allSkills = new Set();
    
    if (fs.existsSync(CLAWHUB_DIR)) {
        const clawhubDirs = fs.readdirSync(CLAWHUB_DIR)
            .filter(item => fs.statSync(path.join(CLAWHUB_DIR, item)).isDirectory() && !item.startsWith('.'));
        clawhubDirs.forEach(dir => allSkills.add(dir));
    }
    
    if (fs.existsSync(GIT_DIR)) {
        const gitDirs = fs.readdirSync(GIT_DIR)
            .filter(item => fs.statSync(path.join(GIT_DIR, item)).isDirectory() && !item.startsWith('.'));
        gitDirs.forEach(dir => allSkills.add(dir));
    }
    
    // Status-Kategorien
    const categories = {
        synced: [],
        clawhub_newer: [],
        git_newer: [],
        only_clawhub: [],
        only_git: [],
        error: []
    };
    
    // Status für jeden Skill prüfen
    for (const skill of Array.from(allSkills).sort()) {
        const status = checkSkillStatus(skill);
        categories[status.status].push(status);
    }
    
    // Ausgabe
    console.log(`📊 Gesamt: ${allSkills.size} Skills\n`);
    
    // Synchronisiert
    if (categories.synced.length > 0) {
        console.log(`✅ Synchronisiert (${categories.synced.length})`);
        categories.synced.forEach(s => console.log(`   - ${s.name}`));
        console.log();
    }
    
    // ClawHub neuer
    if (categories.clawhub_newer.length > 0) {
        console.log(`🔄 ClawHub neuer (${categories.clawhub_newer.length})`);
        categories.clawhub_newer.forEach(s => console.log(`   - ${s.name} (ClawHub: ${s.last_modified.clawhub})`));
        console.log();
    }
    
    // Git neuer
    if (categories.git_newer.length > 0) {
        console.log(`🔄 Git neuer (${categories.git_newer.length})`);
        categories.git_newer.forEach(s => console.log(`   - ${s.name} (Git: ${s.last_modified.git})`));
        console.log();
    }
    
    // Nur in ClawHub
    if (categories.only_clawhub.length > 0) {
        console.log(`📦 Nur in ClawHub (${categories.only_clawhub.length})`);
        categories.only_clawhub.forEach(s => console.log(`   - ${s.name}`));
        console.log();
    }
    
    // Nur in Git
    if (categories.only_git.length > 0) {
        console.log(`📁 Nur in Git (${categories.only_git.length})`);
        categories.only_git.forEach(s => console.log(`   - ${s.name}`));
        console.log();
    }
    
    // Fehler
    if (categories.error.length > 0) {
        console.log(`❌ Fehler (${categories.error.length})`);
        categories.error.forEach(s => console.log(`   - ${s.name}`));
        console.log();
    }
    
    // State-File Info
    if (fs.existsSync(STATE_FILE)) {
        const stateContent = fs.readFileSync(STATE_FILE, 'utf8');
        const state = JSON.parse(stateContent);
        const lastRuns = Object.keys(state.last_sync || {});
        if (lastRuns.length > 0) {
            console.log(`📅 Letzter automatischer Sync: ${lastRuns[lastRuns.length - 1]}`);
        }
    }
    
    console.log('=' .repeat(80));
}

main();
