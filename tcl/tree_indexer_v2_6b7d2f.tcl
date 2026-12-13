# abstraction-provenance: {"artifact_sha256": "44e08ab826bebc45b77b129e34c9c09fb499eef080712e7ea5e29ec6808edb07", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "tcl"}
# tree_indexer_v2.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

last_seen=now, change_type, previous_path = old_path if MOVED else NULL, original_path = COALESCE(original_path, old_path if MOVED else NULL) — wait: `original_path = COALESCE(original_path, ?)` with param `old_path if change_type == 'MOVED' else None`. So if MOVED and original_path is NULL, set original_path = old_path. If not MOVED, param is None → COALESCE(original_path, NULL) = original_path (unchanged). updated_at = CURRENT_TIMESTAMP.
     If change_type in (MODIFIED, MOVED): INSERT into file_history (file_id, timestamp, change_type, old_path, new_path, old_size, new_size).
  6. Else (new): INSERT into tree_entries_v2 with first_seen=last_seen=now, change_type='NEW', previous_size_bytes = size, size_change = 0, content_hash NULL.
  7. Then: SELECT * WHERE change_type IS NULL OR last_seen_timestamp < now - 3600 → mark those as DELETED (update change_type='DELETED', updated_at=CURRENT_TIMESTAMP). stats['deleted'] = count.
  8. commit; return stats.

Note: rows marked DELETED keep change_type='DELETED' persistently until next run (next run sets change_type=NULL for all, then re-evaluates). Also note: entries whose change_type was set to NULL and not re-seen get DELETED. Also rows with last_seen older than 1h get DELETED even if... wait, all rows got change_type=NULL at start; rows seen this run got change_type set; rows not seen remain NULL → DELETED. Also rows seen this run but with last_seen < now-3600? Can't happen since last_seen=now. So effectively: not-seen rows → DELETED. The `last_seen_timestamp < now-3600` clause is redundant-ish but included.

Hmm wait, there's a subtlety: rows that were previously DELETED and are still absent: they get change_type=NULL at start, then not matched → DELETED again. OK.

Also note: the Python code has a bug-ish behavior: `existing['mtime_timestamp'] or 0` — if mtime is 0 → 0. Fine.

Also `old_path != entry['relative_path']` → MOVED. But file_id is hash of relative path! So if path changes, file_id changes → it's a NEW entry, not MOVED. So MOVED never triggers... whatever, preserve logic as-is.

  8. commit → in our store: write db file to disk.

- `export_changes since_hours=24`: connect; since = now - hours*3600; SELECT * WHERE change_type IN (NEW, MODIFIED, MOVED, DELETED) AND last_seen_timestamp > since ORDER BY last_seen DESC. Export as JSON with indent=2 to `/workspace/tree_changes_last_24h.json`. Print "✅ Änderungen exportiert: {file} ({n} Einträge)". Return export_file.

JSON: Tcl 8.6 core has NO JSON. tcllib has `json` package. Rule: use built-ins → implement JSON encoding manually. Need to produce `json.dump(data, indent=2)` equivalent: a JSON array of objects, each object with the row's keys/values, indent 2. Python json.dump with indent=2 produces:

```
[
  {
    "key": "value",
    ...
  },
  ...
]
```

With indent=2, separators become (',', ': ') by default when indent is not None. So format:

```
[
  {
    "file_id": "abc",
    "root_path": "/workspace"
  },
  {
    ...
  }
]
```

Empty list → `[]`. Python: `json.dump([], indent=2)` → `[]`? Let me think: json.dumps([], indent=2) → "[]"? Actually with indent, empty list renders as "[]" (no newline inside). Let me verify: `json.dumps([], indent=2)` → `'[]'`. Yes, empty containers render compactly as `[]` and `{}`. Non-empty list with indent:

```
[
  {
    "a": 1
  }
]
```

Each item on its own line, nested indent. For a list of dicts: `[\n  {\n    "k": v,\n    ...\n  },\n  {...}\n]`. Keys in insertion order (dict order = column order from sqlite row). In our Tcl store, we need to preserve field order for output. I'll keep each row as a list of {key value} pairs (an ordered dict) or store rows as dicts plus a canonical column order list.
