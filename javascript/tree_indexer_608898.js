#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "a0035765e7734ba0a0ff786a83c58fa1e3b072ca5e115ad9b47ff66e6bfb0ef3", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "javascript"}
// tree_indexer.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

'use strict';

const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const WORKSPACE = '/home/openclaw/.openclaw/workspace';
const DB_DIR = path.join(WORKSPACE, 'db');

const SQLITE_BRIDGE = String.raw`
import json
import sqlite3
import sys

request = json.load(sys.stdin)
conn = sqlite3.connect(request["db_path"])
conn.row_factory = sqlite3.Row
cursor = conn.cursor()
op = request["op"]

if op == "connect":
    result = None
elif op == "save":
    cursor.execute(
        """
        INSERT INTO tree_scans
        (root_path, max_depth, total_files, total_dirs, total_symlinks)
        VALUES (?,?,?,?,?)
        """,
        (
            request["root_path"],
            request["max_depth"],
            request["total_files"],
            request["total_dirs"],
            request["total_symlinks"],
        ),
    )
    scan_id = cursor.lastrowid
    for entry in request["entries"]:
        cursor.execute(
            """
            INSERT INTO tree_entries
            (root_path, relative_path, name, type, depth, parent_path, size)
            VALUES (?,?,?,?,?,?,0)
            """,
            (
                request["root_path"],
                entry["name"],
                entry["name"],
                entry["type"],
                entry["depth"],
                request["root_path"],
            ),
        )
    conn.commit()
    result = {"scan_id": scan_id}
elif op == "query":
    cursor.execute(request["sql"], request.get("params", []))
    result = {
        "columns": [column[0] for column in cursor.description],
        "rows": [list(row) for row in cursor.fetchall()],
    }
else:
    raise ValueError("Unknown operation: " + str(op))

print(json.dumps(result))
conn.close()
`;

function sqliteCall(request) {
  const result = spawnSync('python3', ['-c', SQLITE_BRIDGE], {
    input: JSON.stringify({ db_path: path.join(DB_DIR, 'tree.db'), ...request }),
    encoding: 'utf8',
    maxBuffer: 16 * 1024 * 1024,
  });

  if (result.error) {
    throw result.error;
  }
  if (result.status !== 0) {
    throw new Error((result.stderr || `python3 exited with status ${result.status}`).trim());
  }
  return JSON.parse(result.stdout);
}

function csvField(value) {
  if (value === null || value === undefined) {
    return '';
  }

  const text = String(value);
  if (/[",\r\n]/.test(text)) {
    return `"${text.replace(/"/g, '""')}"`;
  }
  return text;
}

function writeCsv(csvPath, columns, rows) {
  const lines = [
    columns.map(csvField).join(','),
    ...rows.map((row) => row.map(csvField).join(',')),
  ];
  fs.writeFileSync(csvPath, `${lines.join('\r\n')}\r\n`, 'utf8');
}

class TreeIndexer {
  constructor() {
    this.db_path = path.join(DB_DIR, 'tree.db');
    this.conn = null;
  }

  connect() {
    sqliteCall({ op: 'connect' });
    this.conn = { dbPath: this.db_path };
    return this.conn;
  }

  run_tree(root_path, max_depth) {
    try {
      const result = spawnSync(
        'tree',
        ['-a', '-L', String(max_depth), String(root_path)],
        {
          encoding: 'utf8',
          timeout: 30000,
          maxBuffer: 256 * 1024 * 1024,
        },
      );

      if (result.error) {
        throw result.error;
      }
      return result.stdout || '';
    } catch (error) {
      console.log(`❌ Fehler bei tree ${root_path}: ${error.message}`);
      return null;
    }
  }

  parse_tree_output(tree_output, root_path) {
    const entries = [];
    const lines = tree_output.trim().split('\n');
    const pattern = /^[│ ]*[├└]── (.+)$/;

    for (const line of lines) {
      const match = line.match(pattern);
      if (!match) {
        continue;
      }

      let name = match[1].trim();
      const depth =
        (line.match(/│/g) || []).length +
        (line.match(/    /g) || []).length;

      let entry_type;
      if (name.endsWith('/')) {
        entry_type = 'directory';
        name = name.slice(0, -1);
      } else if (name.includes(' -> ')) {
        entry_type = 'symlink';
        name = name.split(' -> ')[0];
      } else {
        entry_type = 'file';
      }

      entries.push({
        name,
        type: entry_type,
        depth,
        line,
      });
    }

    return entries;
  }

  save_to_db(root_path, max_depth, entries) {
    this.connect();

    const total_files = entries.filter((entry) => entry.type === 'file').length;
    const total_dirs = entries.filter((entry) => entry.type === 'directory').length;
    const total_symlinks = entries.filter((entry) => entry.type === 'symlink').length;

    const result = sqliteCall({
      op: 'save',
      root_path: String(root_path),
      max_depth,
      total_files,
      total_dirs,
      total_symlinks,
      entries,
    });

    console.log(`✅ ${entries.length} Einträge gespeichert für ${root_path}`);
    return result.scan_id;
  }

  index_directory(root_path, max_depth) {
    console.log(`\n--- Indexiere: ${root_path} (Depth: ${max_depth}) ---`);
    const tree_output = this.run_tree(root_path, max_depth);

    if (tree_output) {
      const entries = this.parse_tree_output(tree_output, root_path);
      if (entries.length > 0) {
        return this.save_to_db(root_path, max_depth, entries);
      }
    }
    return null;
  }

  export_csv() {
    this.connect();
    const result = sqliteCall({
      op: 'query',
      sql: 'SELECT * FROM tree_entries ORDER BY root_path, depth, name',
    });
    const { columns, rows } = result;

    if (rows.length === 0) {
      console.log('⚠️ Keine Tree-Daten vorhanden');
      return null;
    }

    const csv_path = path.join(WORKSPACE, 'export_tree_all.csv');
    writeCsv(csv_path, columns, rows);

    console.log(`✅ Tree CSV exportiert: ${csv_path} (${rows.length} Einträge)`);
    return csv_path;
  }

  export_by_root() {
    this.connect();
    const rootsResult = sqliteCall({
      op: 'query',
      sql: 'SELECT DISTINCT root_path FROM tree_entries',
    });

    const exports = [];
    for (const [root_path] of rootsResult.rows) {
      const safe_name = String(root_path).replace(/\//g, '_').replace(/\./g, '');
      const csv_path = path.join(WORKSPACE, `export_tree${safe_name}.csv`);
      const result = sqliteCall({
        op: 'query',
        sql: 'SELECT * FROM tree_entries WHERE root_path = ? ORDER BY depth, name',
        params: [root_path],
      });

      writeCsv(csv_path, result.columns, result.rows);
      exports.push([root_path, csv_path, result.rows.length]);
      console.log(`✅ Export ${root_path}: ${csv_path} (${result.rows.length} Einträge)`);
    }

    return exports;
  }
}

function main() {
  console.log('='.repeat(60));
  console.log('TREE INDEXER');
  console.log('='.repeat(60));

  const indexer = new TreeIndexer();

  // 1. /home/openclaw/ mit depth 3
  indexer.index_directory('/home/openclaw/', 3);

  // 2. Workspace mit depth 6
  indexer.index_directory('/home/openclaw/.openclaw/workspace/', 6);

  // Exporte erstellen
  console.log('\n--- Exporte ---');
  indexer.export_csv();
  indexer.export_by_root();

  console.log('\n' + '='.repeat(60));
  console.log('TREE INDEXIERUNG ABGESCHLOSSEN');
  console.log('='.repeat(60));
}

if (require.main === module) {
  main();
}

module.exports = { TreeIndexer, main };
