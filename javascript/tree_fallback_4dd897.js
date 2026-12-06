#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "3c7c176f2b9f3573bd5ddfcfcfc94a8de5c7c0fabb1f097d4ce575cf4e55d0ea", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "javascript"}
// tree_fallback.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('fs');
const path = require('path');

const WORKSPACE = '/workspace';
const DEPTH = 6;
const SKIP = new Set(['.git', 'node_modules', '__pycache__', 'venv', '.cache', '.npm', '.local']);
const OUT = path.join(WORKSPACE, 'important', 'openclaw-tree.txt');

function localIsoNow() {
  const nowMs = performance.timeOrigin + performance.now();
  const d = new Date(nowMs);
  const pad = (n, w = 2) => String(n).padStart(w, '0');

  const year = d.getFullYear();
  const month = pad(d.getMonth() + 1);
  const day = pad(d.getDate());
  const hour = pad(d.getHours());
  const minute = pad(d.getMinutes());
  const second = pad(d.getSeconds());

  const ms = d.getMilliseconds();
  const micro = Math.floor((nowMs % 1) * 1000);
  const microStr = pad(ms * 1000 + micro, 6);
  const fraction = microStr === '000000' ? '' : `.${microStr}`;

  return `${year}-${month}-${day}T${hour}:${minute}:${second}${fraction}`;
}

function walk(dirPath, prefix = '', depth = 0) {
  const lines = [];
  if (depth >= DEPTH) {
    return lines;
  }

  let dirents;
  try {
    dirents = fs.readdirSync(dirPath, { withFileTypes: true });
  } catch (err) {
    return lines;
  }

  const entries = [];
  for (const dirent of dirents) {
    const name = dirent.name;
    if (SKIP.has(name)) {
      continue;
    }

    const full = path.join(dirPath, name);
    const isSymlink = dirent.isSymbolicLink();
    let isDir;

    if (isSymlink) {
      try {
        isDir = fs.statSync(full).isDirectory();
      } catch (err) {
        isDir = false;
      }
    } else {
      isDir = dirent.isDirectory();
    }

    entries.push({ name, full, isDir, isSymlink });
  }

  entries.sort((a, b) => {
    if (a.isDir !== b.isDir) {
      return a.isDir ? -1 : 1;
    }
    if (a.name < b.name) {
      return -1;
    }
    if (a.name > b.name) {
      return 1;
    }
    return 0;
  });

  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i];
    const last = i === entries.length - 1;
    const connector = last ? '└── ' : '├── ';
    const suffix = entry.isDir ? '/' : '';

    lines.push(`${prefix}${connector}${entry.name}${suffix}`);

    if (entry.isDir && !entry.isSymlink) {
      const extension = last ? '    ' : '│   ';
      const childLines = walk(entry.full, prefix + extension, depth + 1);
      for (const line of childLines) {
        lines.push(line);
      }
    }
  }

  return lines;
}

function main() {
  const lines = [WORKSPACE];
  const walkLines = walk(WORKSPACE);
  for (const line of walkLines) {
    lines.push(line);
  }

  const body = lines.join('\n') + '\n';
  const header =
    `# OpenClaw Workspace Tree\n` +
    `# Generiert: ${localIsoNow()}\n` +
    `# Fallback (tree binary nicht verfuegbar), Tiefe ${DEPTH}\n` +
    `# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n`;

  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  fs.writeFileSync(OUT, header + body);
  console.log(`openclaw-tree.txt aktualisiert (Fallback): ${OUT} (${lines.length} Eintraege)`);
}

if (require.main === module) {
  main();
}
