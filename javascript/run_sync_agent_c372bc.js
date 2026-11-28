#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "8b8b33766460770ee7dbb459c87f7c4fa3aa0adbba824434ac270d03d652810f", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "javascript"}
// run_sync_agent.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Sandbox-Wrapper für sync_agent.js: mappt hartcodierte Host-Pfade auf /workspace.

import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

// Füge Pfade zum Modulsuchpfad hinzu
const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Da Node.js keine sys.path-Eigenschaft hat, verwenden wir stattdessen den Standard-Modul-Suchpfad
// und stellen sicher, dass sync_agent im gleichen Verzeichnis liegt oder über npm installiert ist

// Importiere sync_agent (muss als ES-Module verfügbar sein)
import * as sync_agent from './sync_agent.js';

// Setze Workspace-Pfade
const WS = '/workspace';
sync_agent.CLAWHUB_DIR = join(WS, 'skills');
sync_agent.GIT_DIR = join(WS, 'git', 'skills');
sync_agent.STATE_FILE = join(WS, 'db', 'sync_state.json');

// Führe Hauptfunktion aus
if (import.meta.url === `file://${process.argv[1]}`) {
    sync_agent.main();
}
