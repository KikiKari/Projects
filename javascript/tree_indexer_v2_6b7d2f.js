#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "2f6b7656cba597435be5a9c46244de80e3b19908f507b214e412d676cf6d7382", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "javascript"}
// tree_indexer_v2.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

'use strict';

/**
 * Tree Indexer v2 - Erweitertes Tracking mit Metadaten
 */

const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { execFileSync } = require('node:child_process');

const WORKSPACE = '/workspace';
const DB_DIR = WORKSPACE;

const SQLITE_BRIDGE = String.raw`
import json
import sqlite3
import sys

request = json.load(sys.stdin)
db_path = request["db_path"]
operation = request["operation"]

conn = sqlite3.connect(db_path)
conn.row_factory = sqlite3.Row
cursor = conn.cursor()

if operation == "init":
    cursor.execute("""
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
    """)

    cursor.execute("""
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
    """)

    cursor.execute('CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)')
    cursor.execute('CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)')
    cursor.execute('CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)')
    cursor.execute('CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)')
    conn.commit()
    result = None

elif operation == "update":
    entries = request["entries"]
    now_timestamp = request["now_timestamp"]

    cursor.execute("UPDATE tree_entries_v2 SET change_type = NULL")
    stats = {"new": 0, "modified": 0, "unchanged": 0, "moved": 0}

    for entry in entries:
        cursor.execute(
            "SELECT * FROM tree_entries_v2 WHERE file_id = ?",
            (entry["file_id"],)
        )
        existing = cursor.fetchone()

        if existing:
            old_mtime = existing["mtime_timestamp"] or 0
            old_size = existing["size_bytes"] or 0
            old_path = existing["relative_path"]
            size_change = entry["size_bytes"] - old_size

            if old_path != entry["relative_path"]:
                change_type = "MOVED"
                stats["moved"] += 1
            elif old_mtime != entry["mtime_timestamp"] or old_size != entry["size_bytes"]:
                change_type = "MODIFIED"
                stats["modified"] += 1
            else:
                change_type = "UNCHANGED"
                stats["unchanged"] += 1

            cursor.execute("""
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
            """, (
                entry["size_bytes"],
                old_size,
                size_change,
                entry["mtime_timestamp"],
                entry["mtime_iso"],
                now_timestamp,
                change_type,
                old_path if change_type == "MOVED" else None,
                old_path if change_type == "MOVED" else None,
                entry["file_id"]
            ))

            if change_type in ("MODIFIED", "MOVED"):
                cursor.execute("""
                    INSERT INTO file_history
                    (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                """, (
                    entry["file_id"],
                    now_timestamp,
                    change_type,
                    old_path,
                    entry["relative_path"],
                    old_size,
                    entry["size_bytes"]
                ))
        else:
            stats["new"] += 1
            cursor.execute("""
                INSERT INTO tree_entries_v2
                (file_id, root_path, relative_path, name, type, depth, parent_path,
                 size_bytes, previous_size_bytes, size_change_bytes,
                 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                 change_type, content_hash)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                entry["file_id"],
                entry["root_path"],
                entry["relative_path"],
                entry["name"],
                entry["type"],
                entry["depth"],
                entry["parent_path"],
                entry["size_bytes"],
                entry["size_bytes"],
                0,
                entry["mtime_timestamp"],
                entry["mtime_iso"],
                now_timestamp,
                now_timestamp,
                "NEW",
                None
            ))

    cursor.execute("""
        SELECT * FROM tree_entries_v2
        WHERE change_type IS NULL OR last_seen_timestamp < ?
    """, (now_timestamp - 3600,))

    deleted = cursor.fetchall()
    for item in deleted:
        cursor.execute("""
            UPDATE tree_entries_v2
            SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
            WHERE file_id = ?
        """, (item["file_id"],))

    stats["deleted"] = len(deleted)
    conn.commit()
    result = stats

elif operation == "export":
    since = request["since_timestamp"]
    cursor.execute("""
        SELECT * FROM tree_entries_v2
        WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
        AND last_seen_timestamp > ?
        ORDER BY last_seen_timestamp DESC
    """, (since,))
    result = [dict(row) for row in cursor.fetchall()]

else:
    conn.close()
    raise ValueError("Unbekannte Datenbankoperation: " + operation)

conn.close()
json.dump(result, sys.stdout)
`;

class TreeIndexerV2 {
  constructor() {
    this.db_path = path.join(WORKSPACE, 'db', 'tree.db');
    this.conn = null;
  }

  connect() {
    // Die SQLite-Verbindung wird für jede Operation über die Python-Standardbibliothek geöffnet.
    this.conn = this.db_path;
    return this.conn;
  }

  runDatabase(operation, values = {}) {
    this.connect();
    const output = execFileSync('python3', ['-c', SQLITE_BRIDGE], {
      input: JSON.stringify({
        db_path: this.db_path,
        operation,
        ...values,
      }),
      encoding: 'utf8',
    });
    return JSON.parse(output);
  }

  init_schema_v2() {
    this.runDatabase('init');
    console.log('✅ tree.db Schema v2 erstellt/aktualisiert');
    return this;
  }

  get_file_metadata(full_path) {
    try {
      const stat = fs.statSync(full_path, { bigint: true });
      const timestamp = Number(stat.mtimeNs) / 1e9;
      return {
        size: Number(stat.size),
        mtime: timestamp,
        mtime_iso: this.timestampToIso(stat.mtimeNs),
      };
    } catch {
      return { size: 0, mtime: 0, mtime_iso: null };
    }
  }

  timestampToIso(timestampNs) {
    const milliseconds = Number(timestampNs / 1000000n);
    const date = new Date(milliseconds);
    const fractionNs = ((timestampNs % 1000000000n) + 1000000000n) % 1000000000n;
    const microseconds = Number(fractionNs / 1000n);

    const pad = (value, length = 2) => String(value).padStart(length, '0');
    const fraction = pad(microseconds, 6).replace(/0+$/, '');

    return `${pad(date.getFullYear(), 4)}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}` +
      `T${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}` +
      (fraction ? `.${fraction}` : '');
  }

  generate_file_id(relative_path) {
    return crypto.createHash('md5').update(String(relative_path)).digest('hex').slice(0, 16);
  }

  scan_directory_detailed(root_path, max_depth = 8) {
    const entries = [];
    const root = path.resolve(String(root_path));

    const visit = (directory) => {
      const children = fs.readdirSync(directory, { withFileTypes: true });

      for (const child of children) {
        const fullPath = path.join(directory, child.name);
        const relativePath = path.relative(root, fullPath);
        const depth = relativePath.split(path.sep).length;

        if (depth > max_depth) {
          continue;
        }

        let stat;
        try {
          stat = fs.statSync(fullPath, { bigint: true });
        } catch {
          stat = null;
        }

        let type;
        if (stat && stat.isDirectory()) {
          type = 'directory';
        } else if (child.isSymbolicLink()) {
          type = 'symlink';
        } else {
          type = 'file';
        }

        const metadata = this.get_file_metadata(fullPath);
        const parentPath = path.dirname(relativePath);

        entries.push({
          file_id: this.generate_file_id(relativePath),
          root_path: String(root_path),
          relative_path: relativePath,
          name: child.name,
          type,
          depth,
          parent_path: parentPath === '.' ? '' : parentPath,
          size_bytes: metadata.size,
          mtime_timestamp: metadata.mtime,
          mtime_iso: metadata.mtime_iso,
        });

        // Wie pathlib.rglob werden Verzeichnisse, auf die Symlinks zeigen, nicht rekursiv durchlaufen.
        if (child.isDirectory() && !child.isSymbolicLink() && depth < max_depth) {
          visit(fullPath);
        }
      }
    };

    visit(root);
    return entries;
  }

  update_database(entries) {
    const now_timestamp = Date.now() / 1000;
    return this.runDatabase('update', { entries, now_timestamp });
  }

  export_changes(since_hours = 24) {
    const since = Date.now() / 1000 - since_hours * 3600;
    const changes = this.runDatabase('export', { since_timestamp: since });
    const export_file = path.join(WORKSPACE, `tree_changes_last_${since_hours}h.json`);

    fs.writeFileSync(export_file, JSON.stringify(changes, null, 2), 'utf8');

    console.log(`✅ Änderungen exportiert: ${export_file} (${changes.length} Einträge)`);
    return export_file;
  }
}

function main() {
  console.log('='.repeat(60));
  console.log('TREE INDEXER v2 - Erweitertes Tracking');
  console.log('='.repeat(60));

  const indexer = new TreeIndexerV2();
  indexer.init_schema_v2();

  console.log('\n--- Scanning Workspace ---');
  const entries = indexer.scan_directory_detailed(String(WORKSPACE), 8);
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

module.exports = { TreeIndexerV2, WORKSPACE, DB_DIR };
