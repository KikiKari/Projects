#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "f1c6ee6c3ba8c9f599c3d103a9e47ac880f0284124c11a794b213f0d972a021e", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "javascript"}
// update_docs_db.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

'use strict';

/**
 * Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db
 */

const fs = require('node:fs');
const path = require('node:path');
const Database = require('better-sqlite3');

const WORKSPACE = '/home/openclaw/.openclaw/workspace';
const DB_PATH = path.join(WORKSPACE, 'db', 'docs.db');

function markdownFiles(directory) {
  return fs.readdirSync(directory)
    .filter((name) => name.endsWith('.md'))
    .map((name) => path.join(directory, name));
}

function getDescription(mdFile) {
  /** Extrahiert erste Zeile als Beschreibung */
  try {
    const contents = fs.readFileSync(mdFile, 'utf8');
    const firstLine = (contents.split(/\r\n|\n|\r/, 1)[0] ?? '').trim();
    if (firstLine.startsWith('#')) {
      return firstLine.replace(/^#+/, '').trim();
    }
    return firstLine.length > 50 ? `${firstLine.slice(0, 50)}...` : firstLine;
  } catch {
    return 'Dokumentation';
  }
}

function getMtime(mdFile) {
  /** Gibt letzte Änderung zurück */
  try {
    const date = fs.statSync(mdFile).mtime;
    const year = String(date.getFullYear()).padStart(4, '0');
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  } catch {
    return '2026-04-18';
  }
}

function scanDocumentations() {
  /** Scannt alle .md Dateien im Workspace */
  const docs = [];

  // Hauptverzeichnis
  for (const mdFile of markdownFiles(WORKSPACE)) {
    try {
      if (fs.statSync(mdFile).isFile() && !fs.lstatSync(mdFile).isSymbolicLink()) {
        docs.push({
          name: path.basename(mdFile),
          path: '/',
          category: 'main',
          description: getDescription(mdFile),
          type: 'doc',
          has_symlink: false,
          symlink_path: null,
          last_update: getMtime(mdFile),
        });
      }
    } catch {
      // Nicht zugängliche oder nicht mehr vorhandene Einträge überspringen.
    }
  }

  // WebSearch Verzeichnis
  const websearchDir = path.join(WORKSPACE, 'websearch');
  if (fs.existsSync(websearchDir)) {
    for (const mdFile of markdownFiles(websearchDir)) {
      const name = path.basename(mdFile);
      docs.push({
        name,
        path: 'websearch/',
        category: 'websearch',
        description: getDescription(mdFile),
        type: name.includes('GUIDE') ? 'guide' : 'config',
        has_symlink: true,
        symlink_path: `websearch/${name}`,
        last_update: getMtime(mdFile),
      });
    }
  }

  // MCP Verzeichnis
  const mcpDir = path.join(WORKSPACE, 'mcp');
  if (fs.existsSync(mcpDir)) {
    for (const mdFile of markdownFiles(mcpDir)) {
      const isSymlink = fs.lstatSync(mdFile).isSymbolicLink();
      docs.push({
        name: path.basename(mdFile),
        path: 'mcp/',
        category: 'mcp',
        description: getDescription(mdFile),
        type: isSymlink ? 'symlink' : 'guide',
        has_symlink: isSymlink,
        symlink_path: isSymlink ? fs.readlinkSync(mdFile).toString() : null,
        last_update: getMtime(mdFile),
      });
    }
  }

  // Docs-Unterverzeichnisse
  const docsDir = path.join(WORKSPACE, 'docs');
  if (fs.existsSync(docsDir)) {
    for (const entry of fs.readdirSync(docsDir, { withFileTypes: true })) {
      const subdir = path.join(docsDir, entry.name);
      if (fs.statSync(subdir).isDirectory()) {
        for (const mdFile of markdownFiles(subdir)) {
          docs.push({
            name: path.basename(mdFile),
            path: `docs/${entry.name}/`,
            category: entry.name,
            description: getDescription(mdFile),
            type: 'doc',
            has_symlink: false,
            symlink_path: null,
            last_update: getMtime(mdFile),
          });
        }
      }
    }
  }

  // Cluster, Memory, Reports, Skills
  for (const category of ['cluster', 'memory', 'reports', 'skills']) {
    const catDir = path.join(WORKSPACE, category);
    if (fs.existsSync(catDir)) {
      for (const mdFile of markdownFiles(catDir)) {
        docs.push({
          name: path.basename(mdFile),
          path: `${category}/`,
          category,
          description: getDescription(mdFile),
          type: 'doc',
          has_symlink: false,
          symlink_path: null,
          last_update: getMtime(mdFile),
        });
      }
    }
  }

  return docs;
}

function updateDatabase(docs) {
  /** Aktualisiert docs.db mit allen gefundenen Dokumenten */
  const db = new Database(DB_PATH);

  try {
    const insert = db.prepare(`
      INSERT INTO documents
      (name, path, category, description, type, has_symlink, symlink_path, last_update)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `);

    let inserted = 0;
    db.transaction(() => {
      db.prepare("DELETE FROM documents WHERE category != 'config'").run();

      for (const doc of docs) {
        insert.run(
          doc.name,
          doc.path,
          doc.category,
          doc.description,
          doc.type,
          doc.has_symlink,
          doc.symlink_path,
          doc.last_update,
        );
        inserted += 1;
      }
    })();

    return inserted;
  } finally {
    db.close();
  }
}

function escapeNonAscii(json) {
  let escaped = '';
  for (let i = 0; i < json.length; i += 1) {
    const code = json.charCodeAt(i);
    if (code > 0x7e) {
      escaped += `\\u${code.toString(16).padStart(4, '0')}`;
    } else {
      escaped += json[i];
    }
  }
  return escaped;
}

function csvValue(value) {
  if (value === null || value === undefined) {
    return '';
  }
  if (typeof value === 'boolean') {
    return value ? 'True' : 'False';
  }
  if (Buffer.isBuffer(value)) {
    return `b'${value.toString('utf8').replaceAll('\\', '\\\\').replaceAll("'", "\\'")}'`;
  }
  return String(value);
}

function writeCsvRow(stream, values) {
  const row = values.map((value) => {
    const text = csvValue(value);
    return /[",\r\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;
  }).join(',');
  stream.write(`${row}\r\n`);
}

function exportAll() {
  /** Erstellt alle Exporte */
  const db = new Database(DB_PATH, { readonly: true });

  try {
    const tables = ['documents', 'skills', 'symlinks'];

    for (const table of tables) {
      const rows = db.prepare(`SELECT * FROM ${table}`).all();
      const jsonPath = path.join(WORKSPACE, `db_${table}.json`);
      const json = `${escapeNonAscii(JSON.stringify(rows, null, 2))}\n`;
      fs.writeFileSync(jsonPath, json, 'utf8');
      console.log(`✅ ${jsonPath}`);

      const csvPath = path.join(WORKSPACE, `db_${table}.csv`);
      const columns = db.prepare(`SELECT * FROM ${table} LIMIT 0`).columns().map((column) => column.name);
      const stream = fs.createWriteStream(csvPath, { encoding: 'utf8' });
      writeCsvRow(stream, columns);
      for (const row of rows) {
        writeCsvRow(stream, columns.map((column) => row[column]));
      }
      stream.end();
      console.log(`✅ ${csvPath}`);
    }
  } finally {
    db.close();
  }
}

function main() {
  console.log('='.repeat(60));
  console.log('DOCS.DB UPDATER');
  console.log('='.repeat(60));

  console.log('\n--- Scanne Dokumentationen ---');
  const docs = scanDocumentations();
  console.log(`Gefunden: ${docs.length} Dokumente`);

  console.log('\n--- Aktualisiere docs.db ---');
  const inserted = updateDatabase(docs);
  console.log(`✅ ${inserted} Dokumente in docs.db aktualisiert`);

  console.log('\n--- Erstelle Exporte ---');
  exportAll();

  console.log('\n' + '='.repeat(60));
  console.log('DOCS.DB AKTUALISIERT');
  console.log('='.repeat(60));
}

if (require.main === module) {
  main();
}

module.exports = {
  scanDocumentations,
  getDescription,
  getMtime,
  updateDatabase,
  exportAll,
  main,
};
