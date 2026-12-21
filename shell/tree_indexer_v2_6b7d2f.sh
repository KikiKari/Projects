#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "a8c62929649c5ebbae13b8c227d43aad2b135f75945a4849c9c500321890c19c", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "shell"}
# tree_indexer_v2.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

WORKSPACE="/workspace"
DB_PATH="$WORKSPACE/db/tree.db"

sql_quote() {
    local value=${1-}
    value=${value//\'/\'\'}
    printf "'%s'" "$value"
}

get_file_id() {
    printf '%s' "$1" | md5sum | cut -c1-16
}

get_metadata() {
    local path=$1
    local size mtime iso

    if ! size=$(stat -Lc '%s' -- "$path" 2>/dev/null); then
        printf '0|0|\\N\n'
        return
    fi

    if ! mtime=$(date -r "$path" '+%s.%N' 2>/dev/null); then
        printf '0|0|\\N\n'
        return
    fi

    if ! iso=$(date -d "@$mtime" '+%Y-%m-%dT%H:%M:%S.%6N' 2>/dev/null); then
        printf '%s|%s|\\N\n' "$size" "$mtime"
        return
    fi

    while [[ $iso == *0 ]]; do
        iso=${iso%0}
    done
    if [[ $iso == *. ]]; then
        iso=${iso%.}
    fi

    printf '%s|%s|%s\n' "$size" "$mtime" "$(sql_quote "$iso")"
}

main() {
    printf '%s\n' '============================================================'
    printf '%s\n' 'TREE INDEXER v2 - Erweitertes Tracking'
    printf '%s\n' '============================================================'

    mkdir -p "$WORKSPACE/db"

    sqlite3 "$DB_PATH" <<'SQL'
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
);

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
);

CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);
CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);
CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);
CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);
SQL

    printf '%s\n' '✅ tree.db Schema v2 erstellt/aktualisiert'
    printf '\n%s\n' '--- Scanning Workspace ---'

    local sql_file
    sql_file=$(mktemp)
    trap 'rm -f "$sql_file"' EXIT

    cat >"$sql_file" <<'SQL'
BEGIN;
CREATE TEMP TABLE scan_entries (
    file_id TEXT,
    root_path TEXT,
    relative_path TEXT,
    name TEXT,
    type TEXT,
    depth INTEGER,
    parent_path TEXT,
    size_bytes INTEGER,
    mtime_timestamp REAL,
    mtime_iso TEXT
);
SQL

    local entries_count=0
    local item relative file_id name type depth parent_path
    local metadata size mtime mtime_iso
    local now_timestamp

    while IFS= read -r -d '' item; do
        relative=${item#"$WORKSPACE"/}
        file_id=$(get_file_id "$relative")
        name=${item##*/}

        if [[ -d $item ]]; then
            type="directory"
        elif [[ -L $item ]]; then
            type="symlink"
        else
            type="file"
        fi

        depth=1
        local remainder=$relative
        while [[ $remainder == */* ]]; do
            depth=$((depth + 1))
            remainder=${remainder#*/}
        done

        if [[ $relative == */* ]]; then
            parent_path=${relative%/*}
        else
            parent_path=""
        fi

        metadata=$(get_metadata "$item")
        IFS='|' read -r size mtime mtime_iso <<<"$metadata"

        printf 'INSERT INTO scan_entries VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s);\n' \
            "$(sql_quote "$file_id")" \
            "$(sql_quote "$WORKSPACE")" \
            "$(sql_quote "$relative")" \
            "$(sql_quote "$name")" \
            "$(sql_quote "$type")" \
            "$depth" \
            "$(sql_quote "$parent_path")" \
            "$size" \
            "$mtime" \
            "$mtime_iso" >>"$sql_file"

        entries_count=$((entries_count + 1))
    done < <(find "$WORKSPACE" -mindepth 1 -maxdepth 8 -print0)

    printf 'Gefunden: %s Einträge\n' "$entries_count"
    printf '\n%s\n' '--- Aktualisiere Datenbank ---'

    now_timestamp=$(date '+%s.%N')

    cat >>"$sql_file" <<SQL
UPDATE tree_entries_v2 SET change_type = NULL;

CREATE TEMP TABLE scan_existing AS
SELECT
    s.*,
    e.size_bytes AS old_size_raw,
    e.mtime_timestamp AS old_mtime_raw,
    e.relative_path AS old_path,
    COALESCE(e.size_bytes, 0) AS old_size,
    COALESCE(e.mtime_timestamp, 0) AS old_mtime,
    CASE
        WHEN e.relative_path != s.relative_path THEN 'MOVED'
        WHEN COALESCE(e.mtime_timestamp, 0) != s.mtime_timestamp
          OR COALESCE(e.size_bytes, 0) != s.size_bytes THEN 'MODIFIED'
        ELSE 'UNCHANGED'
    END AS detected_change
FROM scan_entries AS s
JOIN tree_entries_v2 AS e ON e.file_id = s.file_id;

UPDATE tree_entries_v2 AS e
SET
    size_bytes = v.size_bytes,
    previous_size_bytes = v.old_size,
    size_change_bytes = v.size_bytes - v.old_size,
    mtime_timestamp = v.mtime_timestamp,
    mtime_iso = v.mtime_iso,
    last_seen_timestamp = $now_timestamp,
    change_type = v.detected_change,
    previous_path = CASE WHEN v.detected_change = 'MOVED' THEN v.old_path ELSE NULL END,
    original_path = CASE
        WHEN v.detected_change = 'MOVED' THEN COALESCE(e.original_path, v.old_path)
        ELSE e.original_path
    END,
    updated_at = CURRENT_TIMESTAMP
FROM scan_existing AS v
WHERE e.file_id = v.file_id;

INSERT INTO file_history
    (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
SELECT
    file_id, $now_timestamp, detected_change, old_path, relative_path, old_size, size_bytes
FROM scan_existing
WHERE detected_change IN ('MODIFIED', 'MOVED');

INSERT INTO tree_entries_v2
    (file_id, root_path, relative_path, name, type, depth, parent_path,
     size_bytes, previous_size_bytes, size_change_bytes,
     mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
     change_type, content_hash)
SELECT
    s.file_id, s.root_path, s.relative_path, s.name, s.type, s.depth, s.parent_path,
    s.size_bytes, s.size_bytes, 0,
    s.mtime_timestamp, s.mtime_iso, $now_timestamp, $now_timestamp,
    'NEW', NULL
FROM scan_entries AS s
LEFT JOIN tree_entries_v2 AS e ON e.file_id = s.file_id
WHERE e.file_id IS NULL;

CREATE TEMP TABLE deleted_entries AS
SELECT file_id
FROM tree_entries_v2
WHERE change_type IS NULL OR last_seen_timestamp < ($now_timestamp - 3600);

UPDATE tree_entries_v2
SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
WHERE file_id IN (SELECT file_id FROM deleted_entries);

COMMIT;
SQL

    sqlite3 "$DB_PATH" <"$sql_file"

    local stats
    stats=$(sqlite3 "$DB_PATH" \
        "SELECT
            COALESCE(SUM(change_type = 'NEW'), 0),
            COALESCE(SUM(change_type = 'MODIFIED'), 0),
            COALESCE(SUM(change_type = 'MOVED'), 0),
            COALESCE(SUM(change_type = 'UNCHANGED'), 0),
            (SELECT COUNT(*) FROM deleted_entries)
         FROM tree_entries_v2;")

    local stat_new stat_modified stat_moved stat_unchanged stat_deleted
    IFS='|' read -r stat_new stat_modified stat_moved stat_unchanged stat_deleted <<<"$stats"

    printf '%s\n' 'Statistiken:'
    printf '  NEU:        %s\n' "$stat_new"
    printf '  MODIFIED:   %s\n' "$stat_modified"
    printf '  MOVED:      %s\n' "$stat_moved"
    printf '  UNCHANGED:  %s\n' "$stat_unchanged"
    printf '  DELETED:    %s\n' "$stat_deleted"

    printf '\n%s\n' '--- Exportiere Änderungen (24h) ---'
    local since export_file
    since=$(awk -v now="$now_timestamp" 'BEGIN { printf "%.9f", now - 86400 }')
    export_file="$WORKSPACE/tree_changes_last_24h.json"

    {
        printf '.mode json\n'
        printf "SELECT * FROM tree_entries_v2 WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') AND last_seen_timestamp > %s ORDER BY last_seen_timestamp DESC;\n" "$since"
    } | sqlite3 "$DB_PATH" >"$export_file"

    local export_count
    export_count=$(sqlite3 "$DB_PATH" \
        "SELECT COUNT(*) FROM tree_entries_v2 WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') AND last_seen_timestamp > $since;")
    printf '✅ Änderungen exportiert: %s (%s Einträge)\n' "$export_file" "$export_count"

    printf '\n%s\n' '============================================================'
    printf '%s\n' 'TREE INDEXING ABGESCHLOSSEN'
    printf '%s\n' '============================================================'
}

main "$@"
