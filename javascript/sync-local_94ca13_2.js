#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "1ec30a6bd00ad11b0caa8e5ca6cbd3e3fe5e5240595441deb60021cefd49fd54", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "javascript"}
// sync-local.sh — portiert nach javascript
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// JavaScript-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
// Nutzung: scripts/sync-local.js [--branch <name>] [--interval <s>] [--once]

const { execSync, spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

let BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx";
let INTERVAL = 20;
const COMPOSE_FILE = "docker-compose.dev.yml";
let ONCE = false;

const args = process.argv.slice(2);
for (let i = 0; i < args.length; i++) {
  switch (args[i]) {
    case "--branch":
      BRANCH = args[++i];
      break;
    case "--interval":
      INTERVAL = parseInt(args[++i]);
      break;
    case "--once":
      ONCE = true;
      break;
    default:
      console.error(`Unbekannte Option: ${args[i]}`);
      process.exit(1);
  }
}

process.chdir(path.join(__dirname, ".."));

const log = (...msg) => {
  const time = new Date().toLocaleTimeString('de-DE', { hour12: false });
  console.log(`[${time}]`, ...msg);
};

const compose = (...cmd) => {
  try {
    execSync(`docker compose -f "${COMPOSE_FILE}" ${cmd.join(' ')}`, { stdio: 'inherit' });
  } catch (err) {
    log("WARNUNG: docker compose", ...cmd, "fehlgeschlagen");
  }
};

const git = (cmd, opts = {}) => {
  return execSync(`git ${cmd}`, { encoding: 'utf8', ...opts }).trim();
};

const current = git('rev-parse --abbrev-ref HEAD');
if (current !== BRANCH) {
  log(`Wechsle von '${current}' auf '${BRANCH}' …`);
  git(`fetch origin "${BRANCH}"`);
  try {
    git(`switch "${BRANCH}"`);
  } catch {
    git(`switch -c "${BRANCH}" --track "origin/${BRANCH}"`);
  }
}

log(`Sync aktiv: origin/${BRANCH} -> ${process.cwd()} (Intervall ${INTERVAL}s, Compose: ${COMPOSE_FILE})`);

function checkAndSync() {
  try {
    git(`fetch origin "${BRANCH}" --quiet`);
  } catch (err) {
    log(`Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${INTERVAL}s`);
    return;
  }

  const local_rev = git('rev-parse HEAD');
  const remote_rev = git(`rev-parse "origin/${BRANCH}"`);

  if (local_rev !== remote_rev) {
    try {
      git(`merge-base --is-ancestor "${local_rev}" "${remote_rev}"`);
    } catch (err) {
      log("ACHTUNG: Lokaler Stand von origin/" + BRANCH + " abgewichen — kein automatischer Merge, bitte manuell auflösen.");
      return;
    }

    const changedOutput = git(`diff --name-only "${local_rev}..${remote_rev}"`);
    const changed = changedOutput ? changedOutput.split('\n').filter(Boolean) : [];
    
    git(`merge --ff-only "${remote_rev}" --quiet`);
    log(`Aktualisiert ${local_rev.substring(0, 7)} -> ${remote_rev.substring(0, 7)} (${changed.length} Datei(en))`);

    let needs_none = true;
    
    if (changed.includes(COMPOSE_FILE)) {
      log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
      compose("up", "-d");
      needs_none = false;
    }
    
    if (changed.some(f => /^backend\/(Dockerfile|requirements.*\.txt)$/.test(f))) {
      log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
      compose("up", "-d", "--build", "backend");
      needs_none = false;
    }
    
    if (changed.some(f => /^(package\.json|package-lock\.json)$/.test(f))) {
      log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
      compose("restart", "frontend");
      needs_none = false;
    }
    
    if (needs_none) {
      log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
    }
  }
}

if (ONCE) {
  checkAndSync();
} else {
  setInterval(checkAndSync, INTERVAL * 1000);
}
