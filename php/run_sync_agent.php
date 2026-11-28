<?php
// abstraction-provenance: {"artifact_sha256": "209b9ddf81849c633909a6d0d75842351440e2c515adf43e023ea80add8b6ed2", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "php"}
// run_sync_agent.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.
 */

// Füge Pfade zum Include-Pfad hinzu
set_include_path("/workspace/scripts" . PATH_SEPARATOR . 
                  "/workspace/skills/clawhub-git-sync-agent/scripts" . PATH_SEPARATOR . 
                  get_include_path());

// Definiere Konstanten für das sync_agent-Modul
define('CLAWHUB_DIR', '/workspace/skills');
define('GIT_DIR', '/workspace/git/skills');
define('STATE_FILE', '/workspace/db/sync_state.json');

// Importiere das sync_agent-Modul
require_once 'sync_agent.php';

// Hauptausführung
if (basename(__FILE__) == basename($_SERVER['SCRIPT_NAME'])) {
    sync_agent_main();
}
?>
