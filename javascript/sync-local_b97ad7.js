#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "f22fc06a437c5421949111f26ba3396e2903904427bebdabd28cadc65f5b4c91", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "javascript"}
// sync-local.ps1 — portiert nach javascript
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/*
.SYNOPSIS
  Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.

.DESCRIPTION
  Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
  der Diff, was nötig ist:
    - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
    - package.json / package-lock.json  -> Frontend-Container neu starten
                                           (Entrypoint installiert Dependencies nur
                                           bei geändertem Lockfile-Hash nach)
    - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
    - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
  Es wird nie „blind" der ganze Branch neu gebaut.

.EXAMPLE
  node scripts/sync-local.js                // Dauerbetrieb, 20-s-Intervall
  node scripts/sync-local.js --once         // genau ein Sync-Durchlauf
  node scripts/sync-local.js --branch main  // anderen Branch verfolgen
*/

const { spawnSync, execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

// Parameterverarbeitung
const args = process.argv.slice(2);
let branch = "claude/onboarding-persistent-sandbox-vjfmcx";
let intervalSeconds = 20;
let composeFile = "docker-compose.dev.yml";
let once = false;

for (let i = 0; i < args.length; i++) {
  switch (args[i]) {
    case '--branch':
      branch = args[++i];
      break;
    case '--interval':
      intervalSeconds = parseInt(args[++i]);
      break;
    case '--compose-file':
      composeFile = args[++i];
      break;
    case '--once':
      once = true;
      break;
  }
}

const repoRoot = path.resolve(__dirname, '..');
process.chdir(repoRoot);

function log(msg) {
  const now = new Date().toLocaleTimeString('de-DE', { hour12: false });
  console.log(`[${now}] ${msg}`);
}

function invokeCompose(composeArgs) {
  const result = spawnSync('docker', ['compose', '-f', composeFile, ...composeArgs], { stdio: 'inherit' });
  if (result.status !== 0) {
    log(`WARNUNG: docker compose ${composeArgs.join(' ')} fehlgeschlagen (Exit ${result.status})`);
  }
}

// Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
let current;
try {
  current = execSync('git rev-parse --abbrev-ref HEAD', { encoding: 'utf8' }).trim();
} catch (error) {
  throw new Error("Konnte aktuellen Branch nicht ermitteln.");
}

if (current !== branch) {
  log(`Wechsle von '${current}' auf '${branch}' …`);
  execSync(`git fetch origin ${branch}`, { stdio: 'inherit' });
  
  try {
    execSync(`git switch ${branch}`, { stdio: 'pipe' });
  } catch (error) {
    try {
      execSync(`git switch -c ${branch} --track "origin/${branch}"`, { stdio: 'inherit' });
    } catch (createError) {
      throw new Error(`Branch '${branch}' konnte nicht ausgecheckt werden.`);
    }
  }
}

log(`Sync aktiv: origin/${branch} -> ${repoRoot} (Intervall ${intervalSeconds}s, Compose: ${composeFile})`);

async function syncLoop() {
  while (true) {
    try {
      execSync(`git fetch origin ${branch} --quiet`, { stdio: 'ignore' });
      
      const local = execSync('git rev-parse HEAD', { encoding: 'utf8' }).trim();
      const remote = execSync(`git rev-parse "origin/${branch}"`, { encoding: 'utf8' }).trim();

      if (local !== remote) {
        // Prüfen, ob lokaler Stand Vorfahre des Remotes ist
        const mergeBaseResult = spawnSync('git', ['merge-base', '--is-ancestor', local, remote]);
        
        if (mergeBaseResult.status !== 0) {
          log(`ACHTUNG: Lokaler Stand ist von origin/${branch} abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.`);
        } else {
          const changedOutput = execSync(`git diff --name-only "${local}..${remote}"`, { encoding: 'utf8' });
          const changed = changedOutput.trim().split('\n').filter(line => line.length > 0);
          
          execSync(`git merge --ff-only ${remote} --quiet`, { stdio: 'inherit' });
          log(`Aktualisiert ${local.substring(0, 7)} -> ${remote.substring(0, 7)} (${changed.length} Datei(en))`);

          const frontendDeps = changed.some(file => ["package.json", "package-lock.json"].includes(file));
          const backendImage = changed.some(file => /^backend\/(Dockerfile|requirements.*\.txt)$/.test(file));
          const composeChanged = changed.includes(composeFile);

          if (composeChanged) {
            log("Compose-Datei geändert — erzeuge Dev-Stack neu …");
            invokeCompose(["up", "-d"]);
          }
          if (backendImage) {
            log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
            invokeCompose(["up", "-d", "--build", "backend"]);
          }
          if (frontendDeps) {
            log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
            invokeCompose(["restart", "frontend"]);
          }
          if (!(composeChanged || backendImage || frontendDeps)) {
            log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
          }
        }
      }
    } catch (error) {
      log(`Fehler beim Sync: ${error.message} — nächster Versuch in ${intervalSeconds}s`);
    }

    if (once) break;
    
    await new Promise(resolve => setTimeout(resolve, intervalSeconds * 1000));
  }
}

syncLoop().catch(console.error);
