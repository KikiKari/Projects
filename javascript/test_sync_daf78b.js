#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "9ed10d74c31d1cf5aa5ce92c2db0705127c5e561cff389eabf752256be569639", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "javascript"}
// test_sync.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
// auch in: OpenClaw@gateway2:scripts/test_sync.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/** Test für Sync-Script */

const fs = require('fs');
const path = require('path');

// Füge das Verzeichnis zum Modulsuchpfad hinzu
const modulePath = '/home/openclaw/.openclaw/workspace/scripts';
const syncModule = require(path.join(modulePath, 'sync_clawhub_git.js'));

// Test: db-maintainer ClawHub → Git (DRY-RUN)
console.log("=== TEST: db-maintainer sync (DRY-RUN) ===");
const skill = "db-maintainer";
const result = syncModule.sync_to_git(skill, true);
console.log(`Result: ${result ? 'SUCCESS' : 'FAILED'}`);
console.log("\n=== LOG-Inhalt ===");
try {
    const logContent = fs.readFileSync("/home/openclaw/.openclaw/workspace/logs/sync.log", "utf8");
    console.log(logContent);
} catch (error) {
    console.error("Fehler beim Lesen der Log-Datei:", error.message);
}
