#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "be130cbbc7abacc4d93f087cd92d0fca2321d95978dddc25c2a898c48121e3a7", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "shell"}
# tree_indexer.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
# auch in: OpenClaw@gateway2:scripts/tree_indexer.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

WORKSPACE="/home/openclaw/.openclaw/workspace"
DB_DIR="$WORKSPACE/db"
DB_PATH="$DB_DIR/tree.db"
LAST_SCAN_ID=""

TMPFILES=()

cleanup() {
    local file
    for file in "${TMPFILES[@]}"; do
        [[ -e "$file" ]] && rm -f -- "$file"
    done
}
trap cleanup EXIT

sql_quote() {
    local value=$1
    value=${value//\'/\'\'}
    printf "'%s'" "$value"
}

connect() {
    sqlite3 -batch "$DB_PATH" '.databases' >/dev/null
}

run_tree() {
    local root_path=$1
    local max_depth=$2

    if ! command -v tree >/dev/null 2>&1; then
        printf '❌ Fehler bei tree %s: tree command not found\n' "$root_path"
        return 0
    fi

    timeout 30 tree -a -L "$max_depth" "$root_path" 2>/dev/null || true
}

parse_tree_output() {
    local tree_output=$1
    local line name entry_type depth tmp
    local pattern='^[│ ]*[├└]── (.+)$'

    ENTRY_NAMES=()
    ENTRY_TYPES=()
    ENTRY_DEPTHS=()

    while IFS= read -r line; do
        if [[ $line =~ $pattern ]]; then
            name=${BASH_REMATCH[1]}

            name="${name#"${name%%[![:space:]]*}"}"
            name="${name%"${name##*[![:space:]]}"}"

            depth=${line//│/}
            depth=$(( ${#line} - ${#depth} ))

            tmp=$line
            while [[ $tmp == *"    "* ]]; do
                tmp=${tmp/"    "/}
                depth=$((depth + 1))
            done

            if [[ $name == */ ]]; then
                entry_type="directory"
                name=${name%/}
            elif [[ $name == *" -> "* ]]; then
                entry_type="symlink"
                name=${name%% -> *}
            else
                entry_type="file"
            fi

            ENTRY_NAMES+=("$name")
            ENTRY_TYPES+=("$entry_type")
            ENTRY_DEPTHS+=("$depth")
        fi
    done <<< "$tree_output"
}

save_to_db() {
    local root_path=$1
    local max_depth=$2
    local count=${#ENTRY_NAMES[@]}
    local total_files=0
    local total_dirs=0
    local total_symlinks=0
    local sql_file scan_output root_sql name_sql type_sql
    local i

    connect

    for ((i = 0; i < count; i++)); do
        case ${ENTRY_TYPES[i]} in
            file) total_files=$((total_files + 1)) ;;
            directory) total_dirs=$((total_dirs + 1)) ;;
            symlink) total_symlinks=$((total_symlinks + 1)) ;;
        esac
    done

    sql_file=$(mktemp)
    TMPFILES+=("$sql_file")

    root_sql=$(sql_quote "$root_path")

    {
        printf '.bail on\n'
        printf 'BEGIN;\n'
        printf 'INSERT INTO tree_scans (root_path, max_depth, total_files, total_dirs, total_symlinks) VALUES (%s, %s, %s, %s, %s);\n' \
            "$root_sql" "$max_depth" "$total_files" "$total_dirs" "$total_symlinks"
        printf 'SELECT last_insert_rowid();\n'

        for ((i = 0; i < count; i++)); do
            name_sql=$(sql_quote "${ENTRY_NAMES[i]}")
            type_sql=$(sql_quote "${ENTRY_TYPES[i]}")
            printf 'INSERT INTO tree_entries (root_path, relative_path, name, type, depth, parent_path, size) VALUES (%s, %s, %s, %s, %s, %s, 0);\n' \
                "$root_sql" "$name_sql" "$name_sql" "$type_sql" "${ENTRY_DEPTHS[i]}" "$root_sql"
        done

        printf 'COMMIT;\n'
    } > "$sql_file"

    scan_output=$(sqlite3 -batch -noheader "$DB_PATH" < "$sql_file")
    LAST_SCAN_ID=${scan_output%%$'\n'*}

    printf '✅ %s Einträge gespeichert für %s\n' "$count" "$root_path"
}

index_directory() {
    local root_path=$1
    local max_depth=$2
    local tree_output

    printf '\n--- Indexiere: %s (Depth: %s) ---\n' "$root_path" "$max_depth"
    tree_output=$(run_tree "$root_path" "$max_depth")

    if [[ -n $tree_output ]]; then
        parse_tree_output "$tree_output"
        if (( ${#ENTRY_NAMES[@]} > 0 )); then
            save_to_db "$root_path" "$max_depth"
            return
        fi
    fi

    LAST_SCAN_ID=""
}

export_csv() {
    local count csv_path

    connect
    count=$(sqlite3 -batch -noheader "$DB_PATH" 'SELECT COUNT(*) FROM tree_entries;')

    if [[ $count == 0 ]]; then
        printf '⚠️ Keine Tree-Daten vorhanden\n'
        return
    fi

    csv_path="$WORKSPACE/export_tree_all.csv"
    sqlite3 -batch -csv -header "$DB_PATH" \
        'SELECT * FROM tree_entries ORDER BY root_path, depth, name' > "$csv_path"

    printf '✅ Tree CSV exportiert: %s (%s Einträge)\n' "$csv_path" "$count"
}

export_by_root() {
    local roots_file hex root_path safe_name csv_path root_sql count
    local i decoded byte

    connect

    roots_file=$(mktemp)
    TMPFILES+=("$roots_file")
    sqlite3 -batch -noheader "$DB_PATH" \
        'SELECT DISTINCT hex(root_path) FROM tree_entries' > "$roots_file"

    while IFS= read -r hex || [[ -n $hex ]]; do
        root_path=""
        for ((i = 0; i < ${#hex}; i += 2)); do
            byte=${hex:i:2}
            printf -v decoded '%b' "\\x$byte"
            root_path+=$decoded
        done

        safe_name=${root_path//\//_}
        safe_name=${safe_name//./}
        csv_path="$WORKSPACE/export_tree${safe_name}.csv"
        root_sql=$(sql_quote "$root_path")

        count=$(sqlite3 -batch -noheader "$DB_PATH" \
            "SELECT COUNT(*) FROM tree_entries WHERE root_path = $root_sql;")

        sqlite3 -batch -csv -header "$DB_PATH" \
            "SELECT * FROM tree_entries WHERE root_path = $root_sql ORDER BY depth, name" > "$csv_path"

        printf '✅ Export %s: %s (%s Einträge)\n' "$root_path" "$csv_path" "$count"
    done < "$roots_file"
}

main() {
    printf '%s\n' '============================================================'
    printf '%s\n' 'TREE INDEXER'
    printf '%s\n' '============================================================'

    index_directory '/home/openclaw/' 3
    index_directory '/home/openclaw/.openclaw/workspace/' 6

    printf '\n--- Exporte ---\n'
    export_csv
    export_by_root

    printf '\n%s\n' '============================================================'
    printf '%s\n' 'TREE INDEXIERUNG ABGESCHLOSSEN'
    printf '%s\n' '============================================================'
}

main "$@"
