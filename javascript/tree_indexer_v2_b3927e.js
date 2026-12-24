#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "14b7dd16282024815c219d3eaebd0363045554293dd02ce23dc445a5dd808ea9", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "javascript"}
// tree_indexer_v2.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');
const posix = require('node:path').posix;
const crypto = require('node:crypto');
const { spawnSync } = require('node:child_process');

const WORKSPACE = '/home/openclaw/.openclaw/workspace';
const DB_DIR = path.join(WORKSPACE, 'db');

const SQLITE_BRIDGE = String.raw`
import json
import sqlite3
import sys

request = json.load(sys.stdin)
connection = sqlite3.connect(request["db_path"])
connection.row_factory = sqlite3.Row

try:
    result = None
    query = request.get("query")
    if query is not None:
        cursor = connection.execute(query["sql"], query.get("params", []))
        result = [dict(row) for row in cursor.fetchall()]

    for statement in request.get("statements", []):
        connection.execute(statement["sql"], statement.get("params", []))

    connection.commit()
    json.dump(result, sys.stdout, ensure_ascii=False)
finally:
    connection.close()
`;

class TreeIndexerV2 {
    constructor() {
        this.db_path = path.join(DB_DIR, 'tree.db');
        this.conn = null;
    }

    connect() {
        this.conn = { db_path: this.db_path };
        return this.conn;
    }

    runDatabase({ query = null, statements = [] } = {}) {
        const request = {
            db_path: this.db_path,
            query,
            statements,
        };

        const result = spawnSync('python3', ['-c', SQLITE_BRIDGE], {
            input: JSON.stringify(request),
            encoding: 'utf8',
            maxBuffer: 64 * 1024 * 1024,
        });

        if (result.error) {
            throw result.error;
        }
        if (result.status !== 0) {
            throw new Error((result.stderr || 'SQLite-Aufruf fehlgeschlagen').trim());
        }

        return JSON.parse(result.stdout);
    }

    init_schema_v2() {
        this.connect();

        this.runDatabase({
            statements: [
                {
                    sql: `
                        CREATE TABLE IF NOT EXISTS tree_entries_v2 (
                            id INTEGER PRIMARY KEY AUTOINCREMENT,
                            file_id TEXT UNIQUE,
                            root_path TEXT NOT NULL,
                            relative_path TEXT NOT NULL,
                            name TEXT NOT NULL,
                            type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
                            depth INTEGER,
                            parent_path TEXT,
                            size_bytes INTEGER,
                            previous_size_bytes INTEGER,
                            size_change_bytes INTEGER,
                            mtime_timestamp REAL,
                            mtime_iso TEXT,
                            first_seen_timestamp REAL,
                            last_seen_timestamp REAL,
                            change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),
                            original_name TEXT,
                            original_path TEXT,
                            previous_path TEXT,
                            content_hash TEXT,
                            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                        )
                    `,
                },
                {
                    sql: `
                        CREATE TABLE IF NOT EXISTS file_history (
                            id INTEGER PRIMARY KEY AUTOINCREMENT,
                            file_id TEXT NOT NULL,
                            timestamp REAL NOT NULL,
                            change_type TEXT NOT NULL,
                            old_path TEXT,
                            new_path TEXT,
                            old_size INTEGER,
                            new_size INTEGER,
                            FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
                        )
                    `,
                },
                { sql: 'CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)' },
                { sql: 'CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)' },
                { sql: 'CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)' },
                { sql: 'CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)' },
            ],
        });

        console.log('✅ tree.db Schema v2 erstellt/aktualisiert');
        return this;
    }

    get_file_metadata(fullPath) {
        try {
            const stat = fs.statSync(fullPath);
            return {
                size: stat.size,
                mtime: stat.mtimeMs / 1000,
                mtime_iso: this.datetimeFromTimestamp(stat.mtimeMs / 1000),
            };
        } catch {
            return { size: 0, mtime: 0, mtime_iso: null };
        }
    }

    datetimeFromTimestamp(timestamp) {
        const date = new Date(timestamp * 1000);
        const pad = (value, width = 2) => String(value).padStart(width, '0');

        const wholeSeconds = Math.floor(timestamp);
        const fraction = timestamp - wholeSeconds;
        let fractionalPart = '';
        if (fraction !== 0) {
            fractionalPart = fraction.toFixed(6).slice(2).replace(/0+$/, '');
            if (fractionalPart) fractionalPart = `.${fractionalPart}`;
        }

        return (
            `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}` +
            `T${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}${fractionalPart}`
        );
    }

    generate_file_id(relativePath) {
        return crypto
            .createHash('md5')
            .update(String(relativePath), 'utf8')
            .digest('hex')
            .slice(0, 16);
    }

    scan_directory_detailed(rootPath, max_depth = 8) {
        const entries = [];
        const root = path.resolve(String(rootPath));

        const walk = (directory) => {
            let items;
            try {
                items = fs.readdirSync(directory, { withFileTypes: true });
            } catch (error) {
                if (error.code === 'ENOENT' || error.code === 'ENOTDIR' || error.code === 'EACCES') {
                    return;
                }
                throw error;
            }

            for (const item of items) {
                const fullPath = path.join(directory, item.name);
                const relativePath = path.relative(root, fullPath).split(path.sep).join('/');
                const depth = relativePath.split('/').length;

                if (depth > max_depth) {
                    continue;
                }

                const metadata = this.get_file_metadata(fullPath);
                let isDirectory = false;
                let isSymlink = false;

                try {
                    isDirectory = fs.statSync(fullPath).isDirectory();
                } catch {
                    // Nicht erreichbare Einträge werden wie Dateien behandelt.
                }

                try {
                    isSymlink = fs.lstatSync(fullPath).isSymbolicLink();
                } catch {
                    // Nicht erreichbare Einträge sind keine erkannten Symlinks.
                }

                const parentPath = posix.dirname(relativePath);
                entries.push({
                    file_id: this.generate_file_id(relativePath),
                    root_path: String(rootPath),
                    relative_path: relativePath,
                    name: item.name,
                    type: isDirectory ? 'directory' : (isSymlink ? 'symlink' : 'file'),
                    depth,
                    parent_path: parentPath === '.' ? '' : parentPath,
                    size_bytes: metadata.size,
                    mtime_timestamp: metadata.mtime,
                    mtime_iso: metadata.mtime_iso,
                });

                // Rekursive Symlinks werden wie bei Path.rglob nicht verfolgt.
                if (isDirectory && !isSymlink && depth < max_depth) {
                    walk(fullPath);
                }
            }
        };

        walk(root);
        return entries;
    }

    update_database(entries) {
        this.connect();

        const nowTimestamp = Date.now() / 1000;
        const existingRows = this.runDatabase({
            query: { sql: 'SELECT * FROM tree_entries_v2' },
        }) || [];
        const existingById = new Map(existingRows.map((row) => [row.file_id, row]));

        const statements = [
            { sql: 'UPDATE tree_entries_v2 SET change_type = NULL' },
        ];
        const stats = { new: 0, modified: 0, unchanged: 0, moved: 0 };

        for (const entry of entries) {
            const existing = existingById.get(entry.file_id);

            if (existing) {
                const oldMtime = existing.mtime_timestamp || 0;
                const oldSize = existing.size_bytes || 0;
                const oldPath = existing.relative_path;
                const sizeChange = entry.size_bytes - oldSize;

                let changeType;
                if (oldPath !== entry.relative_path) {
                    changeType = 'MOVED';
                    stats.moved += 1;
                } else if (oldMtime !== entry.mtime_timestamp || oldSize !== entry.size_bytes) {
                    changeType = 'MODIFIED';
                    stats.modified += 1;
                } else {
                    changeType = 'UNCHANGED';
                    stats.unchanged += 1;
                }

                statements.push({
                    sql: `
                        UPDATE tree_entries_v2 SET
                            size_bytes = ?,
                            previous_size_bytes = ?,
                            size_change_bytes = ?,
                            mtime_timestamp = ?,
                            mtime_iso = ?,
                            last_seen_timestamp = ?,
                            change_type = ?,
                            previous_path = ?,
                            original_path = COALESCE(original_path, ?),
                            updated_at = CURRENT_TIMESTAMP
                        WHERE file_id = ?
                    `,
                    params: [
                        entry.size_bytes,
                        oldSize,
                        sizeChange,
                        entry.mtime_timestamp,
                        entry.mtime_iso,
                        nowTimestamp,
                        changeType,
                        changeType === 'MOVED' ? oldPath : null,
                        changeType === 'MOVED' ? oldPath : null,
                        entry.file_id,
                    ],
                });

                if (changeType === 'MODIFIED' || changeType === 'MOVED') {
                    statements.push({
                        sql: `
                            INSERT INTO file_history
                            (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                            VALUES (?, ?, ?, ?, ?, ?, ?)
                        `,
                        params: [
                            entry.file_id,
                            nowTimestamp,
                            changeType,
                            oldPath,
                            entry.relative_path,
                            oldSize,
                            entry.size_bytes,
                        ],
                    });
                }
            } else {
                stats.new += 1;
                statements.push({
                    sql: `
                        INSERT INTO tree_entries_v2
                        (file_id, root_path, relative_path, name, type, depth, parent_path,
                         size_bytes, previous_size_bytes, size_change_bytes,
                         mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                         change_type, content_hash)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    `,
                    params: [
                        entry.file_id,
                        entry.root_path,
                        entry.relative_path,
                        entry.name,
                        entry.type,
                        entry.depth,
                        entry.parent_path,
                        entry.size_bytes,
                        entry.size_bytes,
                        0,
                        entry.mtime_timestamp,
                        entry.mtime_iso,
                        nowTimestamp,
                        nowTimestamp,
                        'NEW',
                        null,
                    ],
                });
            }
        }

        const deleted = existingRows.filter(
            (item) =>
                !entries.some((entry) => entry.file_id === item.file_id) ||
                (item.last_seen_timestamp !== null &&
                    item.last_seen_timestamp !== undefined &&
                    item.last_seen_timestamp < nowTimestamp - 3600),
        );

        for (const item of deleted) {
            statements.push({
                sql: `
                    UPDATE tree_entries_v2
                    SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
                    WHERE file_id = ?
                `,
                params: [item.file_id],
            });
        }

        this.runDatabase({ statements });
        stats.deleted = deleted.length;
        return stats;
    }

    export_changes(since_hours = 24) {
        this.connect();

        const since = Date.now() / 1000 - since_hours * 3600;
        const changes = this.runDatabase({
            query: {
                sql: `
                    SELECT * FROM tree_entries_v2
                    WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
                    AND last_seen_timestamp > ?
                    ORDER BY last_seen_timestamp DESC
                `,
                params: [since],
            },
        }) || [];

        const exportFile = path.join(WORKSPACE, `tree_changes_last_${since_hours}h.json`);
        fs.writeFileSync(exportFile, JSON.stringify(changes, null, 2), 'utf8');

        console.log(`✅ Änderungen exportiert: ${exportFile} (${changes.length} Einträge)`);
        return exportFile;
    }
}

function main() {
    console.log('='.repeat(60));
    console.log('TREE INDEXER v2 - Erweitertes Tracking');
    console.log('='.repeat(60));

    const indexer = new TreeIndexerV2();
    indexer.init_schema_v2();

    console.log('\n--- Scanning Workspace ---');
    const entries = indexer.scan_directory_detailed(
        '/home/openclaw/.openclaw/workspace/',
        8,
    );
    console.log(`Gefunden: ${entries.length} Einträge`);

    console.log('\n--- Aktualisiere Datenbank ---');
    const stats = indexer.update_database(entries);
    console.log('Statistiken:');
    console.log(`  NEU:        ${stats.new ?? 0}`);
    console.log(`  MODIFIED:   ${stats.modified ?? 0}`);
    console.log(`  MOVED:      ${stats.moved ?? 0}`);
    console.log(`  UNCHANGED:  ${stats.unchanged ?? 0}`);
    console.log(`  DELETED:    ${stats.deleted ?? 0}`);

    console.log('\n--- Exportiere Änderungen (24h) ---');
    indexer.export_changes(24);

    console.log('\n' + '='.repeat(60));
    console.log('TREE INDEXING ABGESCHLOSSEN');
    console.log('='.repeat(60));
}

if (require.main === module) {
    main();
}

module.exports = { TreeIndexerV2, main };
