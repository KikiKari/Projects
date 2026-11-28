#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "1df543c30c3b1aa460b42ffe2ef7460ce382b1d312e5bb71ad7efcd9e4c3f2fa", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "javascript"}
// sandbox-setup.sh — portiert nach javascript
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
//   - Node-Dependencies (Frontend, npm)
//   - Python-Dependencies (Backend inkl. pytest)
//   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
//     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
// Idempotent: bereits Vorhandenes wird uebersprunken; der Container-Cache der
// Umgebung macht die apt-Installation zum Einmal-Aufwand.

import { execSync, spawn } from 'child_process';
import { writeFileSync, existsSync, readFileSync } from 'fs';
import { join, dirname } from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const args = process.argv.slice(2);
const SKIP_HEAVY = args.includes('--skip-heavy');

process.chdir(join(__dirname, '..'));

function log(message) {
  console.log(`[sandbox-setup] ${message}`);
}

function runCommand(command, options = {}) {
  try {
    const result = execSync(command, { 
      stdio: ['pipe', 'pipe', 'pipe'], 
      ...options 
    });
    return result.toString().trim();
  } catch (error) {
    throw new Error(error.stderr ? error.stderr.toString() : error.message);
  }
}

function commandExists(command) {
  try {
    execSync(`which ${command}`, { stdio: 'ignore' });
    return true;
  } catch {
    return false;
  }
}

function getVersion(bin) {
  try {
    const output = execSync(`${bin} --version`, { stdio: ['pipe', 'pipe', 'ignore'] });
    return output.toString().split('\n')[0];
  } catch {
    return 'unknown version';
  }
}

log("Node-Dependencies (npm install) …");
try {
  runCommand('npm install --no-audit --no-fund');
} catch (error) {
  log("FEHLER: npm install fehlgeschlagen");
  process.exit(1);
}

log("Python-Dependencies (backend/requirements-dev.txt) …");
try {
  runCommand('pip3 install --quiet -r backend/requirements-dev.txt');
} catch (error) {
  log("FEHLER: pip install fehlgeschlagen");
  process.exit(1);
}

let APT_UPDATED = false;

function aptInstall(pkg, bin) {
  if (commandExists(bin)) {
    log(`${pkg} bereits vorhanden (${getVersion(bin)})`);
    return;
  }
  
  log(`Installiere ${pkg} …`);
  try {
    if (!APT_UPDATED) {
      runCommand('DEBIAN_FRONTEND=noninteractive apt-get update -qq');
      APT_UPDATED = true;
    }
    runCommand(`DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ${pkg}`, { stdio: 'ignore' });
  } catch (error) {
    log(`WARNUNG: ${pkg} konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt`);
  }
}

aptInstall('ffmpeg', 'ffmpeg');
aptInstall('imagemagick', 'convert');

if (!SKIP_HEAVY) {
  aptInstall('gimp', 'gimp');
  aptInstall('blender', 'blender');
}

// Visual QA tools
aptInstall('xvfb', 'Xvfb');
aptInstall('x11-utils', 'xdpyinfo');
aptInstall('libnss3-tools', 'certutil');

if (!commandExists('google-chrome-stable')) {
  log("Installiere Google Chrome Stable …");
  try {
    const tmpDeb = '/tmp/chrome.deb';
    runCommand(`curl -fsSL -o ${tmpDeb} https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb`);
    runCommand(`DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ${tmpDeb}`, { stdio: 'ignore' });
    log(`Chrome installiert: ${runCommand('google-chrome-stable --version')}`);
  } catch (error) {
    log("WARNUNG: Chrome-Installation fehlgeschlagen");
  }
}

// Proxy-CA in Chrome NSS store
if (commandExists('certutil') && existsSync('/root/.ccr/ca-bundle.crt')) {
  const nssdb = `${process.env.HOME}/.pki/nssdb`;
  try {
    runCommand(`mkdir -p ${nssdb}`);
    try {
      runCommand(`certutil -d sql:${nssdb} -N --empty-password`, { stdio: 'ignore' });
    } catch {}
    
    try {
      const certList = runCommand(`certutil -d sql:${nssdb} -L`, { stdio: 'ignore' });
      if (!certList.includes('ccr-proxy-ca')) {
        runCommand(`certutil -d sql:${nssdb} -A -t "C,," -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt`, { stdio: 'ignore' });
        log("Proxy-CA in Chrome-NSS-Store importiert");
      }
    } catch {}
  } catch {}
}

// Playwright installation
if (existsSync('node_modules') && !existsSync('node_modules/playwright')) {
  if (commandExists('npm')) {
    try {
      runCommand('npm install --no-audit --no-fund --no-save playwright', { stdio: 'ignore' });
      log("Playwright (Node) installiert");
    } catch {
      log("WARNUNG: Playwright-npm-Install fehlgeschlagen");
    }
  }
}

// Git push configuration
try {
  if (runCommand('git rev-parse --is-inside-work-tree', { stdio: 'ignore' })) {
    const credentialHelper = `!${process.cwd()}/.claude/git-credential-pat.sh`;
    runCommand(`git config credential."https://x-access-token@github.com".helper "${credentialHelper}"`);
    runCommand('git remote set-url --push origin "https://x-access-token@github.com/KikiKari/Onboarding.git"');
    log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
  }
} catch {}

// Docker daemon setup
if (commandExists('dockerd') && !commandExists('docker')) {
  log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
  try {
    runCommand('mkdir -p /etc/docker');
    if (!existsSync('/etc/docker/daemon.json')) {
      writeFileSync('/etc/docker/daemon.json', JSON.stringify({
        "registry-mirrors": ["https://mirror.gcr.io"]
      }));
    }
    
    const dockerProcess = spawn('dockerd', [], { 
      stdio: 'ignore',
      detached: true 
    });
    dockerProcess.unref();
    
    let dockerStarted = false;
    for (let i = 0; i < 15; i++) {
      try {
        runCommand('docker info', { stdio: 'ignore' });
        dockerStarted = true;
        break;
      } catch {
        // Wait 1 second
        execSync('sleep 1');
      }
    }
    
    if (dockerStarted) {
      log("Docker-Daemon laeuft");
    } else {
      log("WARNUNG: Docker-Daemon nicht gestartet");
    }
  } catch {
    log("WARNUNG: Docker-Daemon nicht gestartet");
  }
}

log("Fertig. Versionen:");
console.log(`[sandbox-setup]   node ${runCommand('node --version')}`);
console.log(`[sandbox-setup]   ${runCommand('python3 --version')}`);

if (commandExists('ffmpeg')) {
  console.log(`[sandbox-setup]   ${runCommand('ffmpeg -version').split('\n')[0]}`);
}
if (commandExists('convert')) {
  console.log(`[sandbox-setup]   ${runCommand('convert -version').split('\n')[0]}`);
}
if (commandExists('gimp')) {
  console.log(`[sandbox-setup]   ${runCommand('gimp --version').split('\n')[0]}`);
}
if (commandExists('blender')) {
  console.log(`[sandbox-setup]   ${runCommand('blender --version').split('\n')[0]}`);
}

process.exit(0);
