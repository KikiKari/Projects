#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "d39779383d32ac5fdcc481e40f71d6be1d6622ddc931a87c45cb4d361c05ae2e", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "shell"}
# update_docs_db.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Dokumentationsdateien durchsuchen und docs.db für den eingebundenen Workspace aktualisieren.
set -euo pipefail

WORKSPACE=/workspace
DB_PATH="$WORKSPACE/db/docs.db"

for command in sqlite3 md5sum iconv wc jq find; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Fehlender Befehl: %s\n' "$command" >&2
        exit 1
    }
done

sql_quote() {
    local value=$1
    value=${value//\'/\'\'}
    printf "'%s'" "$value"
}

file_hash() {
    md5sum < "$1" | awk '{print $1}'
}

word_count() {
    local count
    count=$(
        (iconv -f UTF-8 -t UTF-8 -c "$1" 2>/dev/null || true) |
            wc -w
    )
    printf '%s' "$count" | tr -d '[:space:]'
}

build_rows() {
    local indexed file rel hash words
    indexed=$(date +%s.%N)

    local sql_file
    sql_file=$(mktemp)
    trap 'rm -f "$sql_file"' EXIT

    cat > "$sql_file" <<'SQL'
CREATE TABLE IF NOT EXISTS documents (
    path TEXT PRIMARY KEY,
    content_hash TEXT,
    last_indexed REAL,
    word_count INTEGER
);
CREATE TABLE IF NOT EXISTS tags (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    path TEXT,
    tag TEXT
);
BEGIN;
DELETE FROM documents;
SQL

    local -a files=()
    mapfile -d '' -t files < <(
        find "$WORKSPACE" \
            \( -type d \( -name node_modules -o -name .git -o -name backups \) -prune \) -o \
            \( -type f -name '*.md' -print0 \)
    )

    for file in "${files[@]}"; do
        rel=${file#"$WORKSPACE"/}
        hash=$(file_hash "$file")
        words=$(word_count "$file")
        printf 'INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (%s, %s, %s, %s);\n' \
            "$(sql_quote "$rel")" \
            "$(sql_quote "$hash")" \
            "$indexed" \
            "$words" >> "$sql_file"
    done

    printf 'COMMIT;\n' >> "$sql_file"
    sqlite3 -bail "$DB_PATH" < "$sql_file"
    printf '%s\n' "${#files[@]}"
}

export_table() {
    local table=$1
    local count json

    count=$(sqlite3 -bail "$DB_PATH" "SELECT COUNT(*) FROM \"$table\";")
    if (( count == 0 )); then
        printf '\r\n' > "$WORKSPACE/db_${table}.csv"
    else
        sqlite3 -bail -header -csv "$DB_PATH" "SELECT * FROM \"$table\";" \
            > "$WORKSPACE/db_${table}.csv"
    fi

    json=$(sqlite3 -bail "$DB_PATH" ".mode json" "SELECT * FROM \"$table\";" | jq '.')
    printf '%s' "$json" > "$WORKSPACE/db_${table}.json"
}

main() {
    printf '%s\n' '============================================================'
    printf '%s\n' 'DOCS.DB UPDATER'
    printf '%s\n' '============================================================'

    local count
    count=$(build_rows)
    printf 'Gefunden: %s Dokumente\n' "$count"
    printf '✅ %s Dokumente in docs.db aktualisiert\n' "$count"

    export_table documents
    export_table tags

    printf '%s\n' '✅ Exporte aktualisiert'
    printf '\n============================================================\n'
    printf '%s\n' 'DOCS.DB AKTUALISIERT'
    printf '%s\n' '============================================================'
}

main "$@"
