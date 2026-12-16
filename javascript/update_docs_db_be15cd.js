#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "cf4cd8ea830197109698d263a1deded762067cfdf6e09fb2c32c531c874e0609", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "javascript"}
// update_docs_db.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

/**
 * Scan documentation files and refresh docs.db for the mounted workspace.
 */

import fs from 'fs/promises';
import path from 'path';
import sqlite3 from 'sqlite3';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const WORKSPACE = path.resolve('/workspace');
const DB_PATH = path.join(WORKSPACE, 'db', 'docs.db');

// Helper to compute MD5 hash of a file
async function fileHash(filePath) {
    const crypto = await import('crypto');
    const hash = crypto.createHash('md5');
    const stream = fs.createReadStream(filePath);
    for await (const chunk of stream) {
        hash.update(chunk);
    }
    return hash.digest('hex');
}

// Simple word count (split by whitespace)
function wordCount(text) {
    try {
        return text.trim().split(/\s+/).length;
    } catch {
        return 0;
    }
}

// Recursively find .md files, excluding node_modules, .git, backups
async function* iterDocs() {
    const excludeDirs = new Set(['node_modules', '.git', 'backups']);
    
    async function* walk(dir) {
        const entries = await fs.readdir(dir, { withFileTypes: true });
        for (const entry of entries) {
            const fullPath = path.join(dir, entry.name);
            if (entry.isDirectory()) {
                if (!excludeDirs.has(entry.name)) {
                    yield* walk(fullPath);
                }
            } else if (entry.isFile() && entry.name.endsWith('.md')) {
                yield fullPath;
            }
        }
    }
    
    yield* walk(WORKSPACE);
}

async function buildRows() {
    const indexed = Date.now() / 1000; // current time in seconds (float)
    const rows = [];
    
    for await (const mdFile of iterDocs()) {
        const relPath = path.relative(WORKSPACE, mdFile);
        const contentHash = await fileHash(mdFile);
        let wordCountValue = 0;
        
        try {
            const content = await fs.readFile(mdFile, 'utf8');
            wordCountValue = wordCount(content);
        } catch {
            wordCountValue = 0;
        }
        
        rows.push({
            path: relPath,
            content_hash: contentHash,
            last_indexed: indexed,
            word_count: wordCountValue
        });
    }
    
    return rows;
}

async function ensureSchema(db) {
    await db.run(`
        CREATE TABLE IF NOT EXISTS documents (
            path TEXT PRIMARY KEY,
            content_hash TEXT,
            last_indexed REAL,
            word_count INTEGER
        )
    `);
    
    await db.run(`
        CREATE TABLE IF NOT EXISTS tags (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            tag TEXT
        )
    `);
}

async function updateDatabase(rows) {
    const db = new sqlite3.Database(DB_PATH);
    try {
        await ensureSchema(db);
        await db.run('DELETE FROM documents');
        
        const stmt = await db.prepare(
            'INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)'
        );
        
        for (const row of rows) {
            await stmt.run(row.path, row.content_hash, row.last_indexed, row.word_count);
        }
        
        await stmt.finalize();
        await db.run('COMMIT');
    } finally {
        db.close();
    }
}

async function exportTable(tableName) {
    const db = new sqlite3.Database(DB_PATH);
    try {
        const rows = await new Promise((resolve, reject) => {
            db.all(`SELECT * FROM ${tableName}`, (err, rows) => {
                if (err) reject(err);
                else resolve(rows);
            });
        });
        
        const jsonPath = path.join(WORKSPACE, `db_${tableName}.json`);
        const csvPath = path.join(WORKSPACE, `db_${tableName}.csv`);
        
        // JSON export
        await fs.writeFile(jsonPath, JSON.stringify(rows, null, 2));
        
        // CSV export
        if (rows.length > 0) {
            const headers = Object.keys(rows[0]);
            const csvLines = [
                headers.join(','),
                ...rows.map(row => headers.map(h => {
                    const val = row[h];
                    const str = val === null || val === undefined ? '' : String(val);
                    // Escape quotes and wrap in quotes if needed
                    if (str.includes(',') || str.includes('"') || str.includes('\n')) {
                        return `"${str.replace(/"/g, '""')}"`;
                    }
                    return str;
                }).join(','))
            ];
            await fs.writeFile(csvPath, csvLines.join('\n'));
        } else {
            await fs.writeFile(csvPath, '');
        }
    } finally {
        db.close();
    }
}

async function main() {
    console.log('='.repeat(60));
    console.log('DOCS.DB UPDATER');
    console.log('='.repeat(60));
    
    const rows = await buildRows();
    console.log(`Gefunden: ${rows.length} Dokumente`);
    
    await updateDatabase(rows);
    console.log(`✅ ${rows.length} Dokumente in docs.db aktualisiert`);
    
    await exportTable('documents');
    await exportTable('tags');
    console.log('✅ Exporte aktualisiert');
    
    console.log('\n' + '='.repeat(60));
    console.log('DOCS.DB AKTUALISIERT');
    console.log('='.repeat(60));
}

await main();
