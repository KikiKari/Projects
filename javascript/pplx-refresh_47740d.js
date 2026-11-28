#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "16e8588f8fe59ac766eb8d1d70639272b0ad820aac065313ea2e1176654652d3", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "javascript"}
// pplx-refresh.sh — portiert nach javascript
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Refresh the codespace Perplexity session from a locally-exported cookie.
//
// Usage:
//   ./pplx-refresh.js [cookie-file]
//
// cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
// __Secure-next-auth.session-token value (raw), or the whole Cookie header,
// or a JSON cookie export, into that file first.
//
// Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
//        -> trigger reinit -> verify authenticated.

import { execSync, spawnSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import os from 'os';

const here = path.dirname(new URL(import.meta.url).pathname);
const cfg = process.env.PERPLEXITY_CONFIG_DIR || path.join(os.homedir(), '.perplexity-mcp');
const profile = process.env.PERPLEXITY_PROFILE || 'codespace';
const cookieFile = process.argv[2] || path.join(os.homedir(), 'pplx-cookies.txt');

if (!fs.existsSync(cookieFile) || fs.statSync(cookieFile).size === 0) {
  console.error(`✗ Cookie file empty/missing: ${cookieFile}`);
  console.error("  Export __Secure-next-auth.session-token from your local browser");
  console.error("  (DevTools → Application → Cookies → www.perplexity.ai) into that file.");
  process.exit(1);
}

// 1. ensure the extension daemon has a usable browser (idempotent)
execSync(`${here}/pplx-setup.sh`, { stdio: 'inherit' });

// 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
const lockPath = path.join(cfg, 'daemon.lock');
if (!fs.existsSync(lockPath)) {
  console.error(`✗ no daemon.lock at ${lockPath} — is the extension running?`);
  process.exit(1);
}

const lockContent = JSON.parse(fs.readFileSync(lockPath, 'utf8'));
const pid = lockContent.pid;

try {
  process.kill(pid, 0); // Check if process exists
} catch (err) {
  console.error(`✗ daemon pid ${pid} not running`);
  process.exit(1);
}

let pass = '';
try {
  const environPath = `/proc/${pid}/environ`;
  const environ = fs.readFileSync(environPath, 'utf8');
  const vars = environ.split('\0');
  for (const v of vars) {
    if (v.startsWith('PERPLEXITY_VAULT_PASSPHRASE=')) {
      pass = v.substring('PERPLEXITY_VAULT_PASSPHRASE='.length);
      break;
    }
  }
} catch (err) {
  console.error(`✗ failed to read daemon environment: ${err.message}`);
  process.exit(1);
}

if (!pass) {
  console.error("✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env");
  process.exit(1);
}

// 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
let dist = '';
const npxDir = path.join(os.homedir(), '.npm', '_npx');
try {
  const findResult = spawnSync('find', [npxDir, '-type', 'd', '-path', '*perplexity-user-mcp/dist'], { encoding: 'utf8' });
  if (findResult.stdout) {
    dist = findResult.stdout.trim().split('\n')[0];
  }
} catch (err) {
  // ignore error and try npx install
}

if (!dist) {
  try {
    execSync('npx -y perplexity-user-mcp --version', { stdio: 'ignore' });
    const findResult = spawnSync('find', [npxDir, '-type', 'd', '-path', '*perplexity-user-mcp/dist'], { encoding: 'utf8' });
    if (findResult.stdout) {
      dist = findResult.stdout.trim().split('\n')[0];
    }
  } catch (err) {
    // ignore error
  }
}

// 4. inject
const env = {
  ...process.env,
  PERPLEXITY_VAULT_PASSPHRASE: pass,
  PERPLEXITY_CONFIG_DIR: cfg,
  PERPLEXITY_PROFILE: profile,
  PPLX_DIST: dist
};

const injectScript = path.join(here, 'pplx-inject.mjs');
const injectResult = spawnSync('node', [injectScript, cookieFile], { env, stdio: 'inherit' });
if (injectResult.status !== 0) {
  process.exit(injectResult.status || 1);
}

// 5. trigger daemon reinit
const reinitPath = path.join(cfg, 'profiles', profile, '.reinit');
fs.writeFileSync(reinitPath, Math.floor(Date.now() / 1000).toString());
console.log("→ reinit triggered, waiting for daemon...");

// 6. verify
const statPath = path.join(cfg, 'profiles', profile, 'daemon-status.json');
for (let i = 1; i <= 20; i++) {
  await new Promise(resolve => setTimeout(resolve, 1500));
  
  try {
    if (fs.existsSync(statPath)) {
      const status = JSON.parse(fs.readFileSync(statPath, 'utf8'));
      const auth = status.authenticated;
      const tier = status.tier;
      
      if (auth === true) {
        console.log(`✅ authenticated — tier: ${tier}`);
        process.exit(0);
      }
    }
  } catch (err) {
    // ignore parse errors and continue polling
  }
}

console.error(`⚠️  not authenticated yet. Check: tail -20 ${path.join(cfg, 'daemon.log')}`);
process.exit(1);
