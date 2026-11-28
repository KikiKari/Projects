#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "3e219a9c40ff45a75c311dc786c3d62ebd0bd3b20740ed6f3fc75cd01e64cc58", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "javascript"}
// pplx-status.sh — portiert nach javascript
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Quick status of the codespace Perplexity daemon session.
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const CFG = process.env.PERPLEXITY_CONFIG_DIR || path.join(process.env.HOME, '.perplexity-mcp');
const PROFILE = process.env.PERPLEXITY_PROFILE || 'codespace';
const STAT = path.join(CFG, 'profiles', PROFILE, 'daemon-status.json');

if (fs.existsSync(STAT)) {
  const content = fs.readFileSync(STAT, 'utf8');
  try {
    const parsed = JSON.parse(content);
    console.log(JSON.stringify(parsed, null, 2));
  } catch (e) {
    console.log(content);
  }
} else {
  console.log(`no daemon-status.json at ${STAT}`);
}

console.log('--- recent auth lines ---');
const logPath = path.join(CFG, 'daemon.log');
if (fs.existsSync(logPath)) {
  const tail = spawn('tail', ['-6'], { stdio: ['pipe', 'inherit', 'inherit'] });
  const grep = spawn('grep', ['-iE', 'Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in'], {
    stdio: ['pipe', 'pipe', 'inherit']
  });
  
  grep.stdout.pipe(tail.stdin);
  tail.stdout.pipe(process.stdout);
  
  const logStream = fs.createReadStream(logPath);
  logStream.pipe(grep.stdin);
  
  logStream.on('error', () => {});
  grep.on('error', () => {});
  tail.on('error', () => {});
}
