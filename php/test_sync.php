<?php
// abstraction-provenance: {"artifact_sha256": "a0ea7a9a165b0ecd18cb663f3f6c8d9b237f35349e233bea10d61bc929c04fcf", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "php"}
// test_sync.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
// auch in: OpenClaw@gateway2:scripts/test_sync.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Test für Sync-Script
 */

// Füge das Verzeichnis zum Include-Pfad hinzu
set_include_path('/home/openclaw/.openclaw/workspace/scripts' . PATH_SEPARATOR . get_include_path());

// Importiere die benötigten Funktionen
require_once 'sync_clawhub_git.php';

// Test: db-maintainer ClawHub → Git (DRY-RUN)
echo "=== TEST: db-maintainer sync (DRY-RUN) ===\n";
$skill = "db-maintainer";
$result = sync_to_git($skill, true);
echo "Result: " . ($result ? 'SUCCESS' : 'FAILED') . "\n";
echo "\n=== LOG-Inhalt ===\n";
echo file_get_contents("/home/openclaw/.openclaw/workspace/logs/sync.log");
?>
