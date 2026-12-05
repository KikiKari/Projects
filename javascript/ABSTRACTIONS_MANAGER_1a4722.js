#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "2c5bdfc717ffe563504bc6771f7f822204872432aad8bb7f7da174b956ab7c8c", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "javascript"}
// ABSTRACTIONS_MANAGER.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"use strict";

/**
 * Skill-Einstieg fuer den kanonischen Abstractions Manager.
 */

const fs = require("node:fs");
const { spawnSync } = require("node:child_process");

const KANONISCHER_MANAGER =
  "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py";

function istDatei(pfad) {
  try {
    return fs.statSync(pfad).isFile();
  } catch {
    return false;
  }
}

function main() {
  if (!istDatei(KANONISCHER_MANAGER)) {
    process.stderr.write(
      `Kanonischer Abstractions Manager fehlt: ${KANONISCHER_MANAGER}\n`
    );
    process.exit(1);
  }

  const ergebnis = spawnSync("python3", [KANONISCHER_MANAGER], {
    stdio: "inherit",
  });

  if (ergebnis.error) {
    process.stderr.write(`${ergebnis.error.message}\n`);
    process.exit(1);
  }

  if (ergebnis.signal) {
    process.kill(process.pid, ergebnis.signal);
    return;
  }

  process.exit(ergebnis.status === null ? 1 : ergebnis.status);
}

if (require.main === module) {
  main();
}
