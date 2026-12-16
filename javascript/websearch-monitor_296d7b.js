#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "16d0761f56a45ac4e9d66db88279c27a82a557bef31001beba01bdf19c8cbe9d", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "javascript"}
// websearch-monitor.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

// Web Search Script: Server-Monitoring mit Tavily
// Verwendung: ./websearch-monitor.sh [TOPIC]

const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const TOPIC = process.argv[2] || 'Linux kernel security updates';

console.log(`Prüfe: ${TOPIC}`);

function commandExists(cmd) {
  const pathEnv = process.env.PATH || '';
  for (const dir of pathEnv.split(path.delimiter)) {
    if (!dir) continue;
    const full = path.join(dir, cmd);
    try {
      fs.accessSync(full, fs.constants.X_OK);
      return true;
    } catch {
      // weiter suchen
    }
  }
  return false;
}

function jqRaw(value) {
  if (typeof value === 'string') return value;
  if (value === undefined) return 'null';
  if (value === null || typeof value === 'number' || typeof value === 'boolean') {
    return JSON.stringify(value);
  }
  return JSON.stringify(value, null, 2);
}

function jqInterpolate(value) {
  if (value === null || value === undefined) return 'null';
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  return JSON.stringify(value);
}

async function main() {
  if (commandExists('tvly')) {
    const res = spawnSync('tvly', [
      'search',
      TOPIC,
      '--topic', 'news',
      '--time-range', 'week',
      '--max-results', '5',
      '--include-answer', 'advanced'
    ], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore']
    });

    if (res.error) {
      process.exitCode = 1;
      return;
    }

    let data;
    try {
      data = JSON.parse(res.stdout || '');
    } catch {
      // jq würde bei ungültigem JSON mit einem Fehler abbrechen
      process.exitCode = 1;
      return;
    }

    const answer = (data.answer === null || data.answer === false || data.answer === undefined)
      ? 'Keine Zusammenfassung verfügbar'
      : data.answer;
    console.log(jqRaw(answer));
  } else {
    const q = TOPIC.replace(/ /g, '+');
    const url = `http://localhost:8888/search?q=${q}&format=json`;
    try {
      const response = await fetch(url);
      const text = await response.text();
      let data;
      try {
        data = JSON.parse(text);
      } catch {
        console.log('SearXNG nicht verfügbar');
        return;
      }
      if (!data || !Array.isArray(data.results)) {
        console.log('SearXNG nicht verfügbar');
        return;
      }
      for (const item of data.results.slice(0, 3)) {
        console.log(`${jqInterpolate(item.title)}\n${jqInterpolate(item.url)}`);
      }
    } catch {
      console.log('SearXNG nicht verfügbar');
    }
  }
}

main();
