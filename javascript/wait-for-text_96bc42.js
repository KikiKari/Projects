#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "de048122c166343442c1f515cc53d448eb0b86657cb23eb362b46951c8197288", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "javascript"}
// wait-for-text.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import { spawn } from 'child_process';
import { setTimeout } from 'timers/promises';
import { exit } from 'process';

const usage = () => {
  console.log(`Usage: wait-for-text.js -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help`);
};

const args = process.argv.slice(2);
let target = '';
let pattern = '';
let grepFlag = '-E';
let timeout = 15;
let interval = 0.5;
let lines = 1000;

for (let i = 0; i < args.length; i++) {
  const arg = args[i];
  switch (arg) {
    case '-t':
    case '--target':
      target = args[++i] || '';
      break;
    case '-p':
    case '--pattern':
      pattern = args[++i] || '';
      break;
    case '-F':
    case '--fixed':
      grepFlag = '-F';
      break;
    case '-T':
    case '--timeout':
      timeout = parseInt(args[++i] || '0', 10);
      break;
    case '-i':
    case '--interval':
      interval = parseFloat(args[++i] || '0');
      break;
    case '-l':
    case '--lines':
      lines = parseInt(args[++i] || '0', 10);
      break;
    case '-h':
    case '--help':
      usage();
      exit(0);
    default:
      console.error(`Unknown option: ${arg}`);
      usage();
      exit(1);
  }
}

if (!target || !pattern) {
  console.error('target and pattern are required');
  usage();
  exit(1);
}

if (!Number.isInteger(timeout)) {
  console.error('timeout must be an integer number of seconds');
  exit(1);
}

if (!Number.isInteger(lines)) {
  console.error('lines must be an integer');
  exit(1);
}

// Check if tmux is available
const tmuxCheck = spawn('which', ['tmux']);
tmuxCheck.on('close', (code) => {
  if (code !== 0) {
    console.error('tmux not found in PATH');
    exit(1);
  }
  startWaiting();
});

function startWaiting() {
  const startEpoch = Math.floor(Date.now() / 1000);
  const deadline = startEpoch + timeout;

  async function poll() {
    const paneText = await capturePane();

    if (grep(paneText)) {
      exit(0);
    }

    const now = Math.floor(Date.now() / 1000);
    if (now >= deadline) {
      console.error(`Timed out after ${timeout}s waiting for pattern: ${pattern}`);
      console.error(`Last ${lines} lines from ${target}:`);
      console.error(paneText);
      exit(1);
    }

    await setTimeout(interval * 1000);
    poll();
  }

  poll();
}

function capturePane() {
  return new Promise((resolve) => {
    const tmux = spawn('tmux', [
      'capture-pane',
      '-p',
      '-J',
      '-t', target,
      '-S', `-${lines}`
    ]);

    let output = '';
    tmux.stdout.on('data', (data) => {
      output += data.toString();
    });

    tmux.stderr.on('data', () => {
      // Ignore stderr
    });

    tmux.on('close', (code) => {
      // tmux returns non-zero if pane is empty or doesn't exist, but we still want to continue
      resolve(output);
    });
  });
}

function grep(text) {
  const grepProcess = spawn('grep', [grepFlag, '--', pattern]);

  let matched = false;
  grepProcess.stdout.on('data', () => {
    matched = true;
  });

  grepProcess.on('close', (code) => {
    // grep returns 0 if match found, 1 if no match, 2 if error
    // We only care if match was found
    if (code === 0) {
      matched = true;
    }
  });

  grepProcess.stdin.write(text);
  grepProcess.stdin.end();

  // Wait for grep to finish processing
  return new Promise((resolve) => {
    setTimeout(() => {
      resolve(matched);
    }, 100); // Small delay to ensure grep processes input
  });
}
