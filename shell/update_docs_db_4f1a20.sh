#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "94a226f6133f52c21d380a2803a628d054b9a7fc96207cc0010874a45faee8e9", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "shell"}
# update_docs_db.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

"""
Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db
"""

WORKSPACE="/home/openclaw/.openclaw/workspace"
DB_PATH="$WORKSPACE/db/docs.db"

shopt -s nullglob dotglob extglob

SQL_FILE=""
DOCS_COUNT=0
DESCRIPTION=""
LAST_UPDATE=""
REPLY=""

cleanup() {
    if [[ -n "$SQL_FILE" ]]; then
        rm -f -- "$SQL_FILE"
    fi
}

trim_whitespace() {
    local value=$1
    value="${value##+([[:space:]])}"
    value="${value%%+([[:space:]])}"
    REPLY=$value
}

get_description() {
    local file=$1
    local first_line=""

    if [[ ! -r "$file" ]]; then
        DESCRIPTION="Dokumentation"
        return
    fi

    local fd
    if ! exec {fd}<"$file" 2>/dev/null; then
        DESCRIPTION="Dokumentation"
        return
    fi

    IFS= read -r first_line <&"$fd" || true
    exec {fd}<&-

    if [[ "$first_line" == \#* ]]; then
        first_line="${first_line##+(#)}"
        trim_whitespace "$first_line"
        DESCRIPTION=$REPLY
    else
        trim_whitespace "$first_line"
        first_line=$REPLY
        if ((${#first_line} > 50)); then
            DESCRIPTION="${first_line:0:50}..."
        else
            DESCRIPTION=$first_line
        fi
    fi
}

get_mtime() {
    local file=$1
    local timestamp

    if timestamp=$(stat -c '%Y' -- "$file" 2>/dev/null) &&
        LAST_UPDATE=$(date -d "@$timestamp" '+%Y-%m-%d' 2>/dev/null); then
        return
    fi

    LAST_UPDATE="2026-04-18"
}

sql_literal() {
    local value=$1
    value=${value//\'/\'\'}
    REPLY="'$value'"
}

append_sql_literal() {
    sql_literal "$1"
    printf '%s' "$REPLY" >>"$SQL_FILE"
}

append_sql_nullable() {
    local value=$1
    local is_null=$2

    if [[ "$is_null" == "1" ]]; then
        printf 'NULL' >>"$SQL_FILE"
    else
        append_sql_literal "$value"
    fi
}

append_document() {
    local name=$1
    local path=$2
    local category=$3
    local description=$4
    local type=$5
    local has_symlink=$6
    local symlink_is_null=$7
    local symlink_path=$8
    local last_update=$9

    printf 'INSERT INTO documents ' >>"$SQL_FILE"
    printf '(name, path, category, description, type, has_symlink, symlink_path, last_update) VALUES (' >>"$SQL_FILE"

    append_sql_literal "$name"
    printf ',' >>"$SQL_FILE"
    append_sql_literal "$path"
    printf ',' >>"$SQL_FILE"
    append_sql_literal "$category"
    printf ',' >>"$SQL_FILE"
    append_sql_literal "$description"
    printf ',' >>"$SQL_FILE"
    append_sql_literal "$type"
    printf ',%s,' "$has_symlink" >>"$SQL_FILE"
    append_sql_nullable "$symlink_path" "$symlink_is_null"
    printf ',' >>"$SQL_FILE"
    append_sql_literal "$last_update"
    printf ');\n' >>"$SQL_FILE"

    ((DOCS_COUNT += 1))
}

scan_file() {
    local file=$1
    local path=$2
    local category=$3
    local type=$4
    local has_symlink=$5
    local symlink_is_null=$6
    local symlink_path=$7

    get_description "$file"
    local description=$DESCRIPTION
    get_mtime "$file"

    append_document \
        "${file##*/}" "$path" "$category" "$description" "$type" \
        "$has_symlink" "$symlink_is_null" "$symlink_path" "$LAST_UPDATE"
}

scan_documentations() {
    local md_file
    local subdir
    local category
    local symlink_target

    # Hauptverzeichnis
    for md_file in "$WORKSPACE"/*.md; do
        if [[ -f "$md_file" && ! -L "$md_file" ]]; then
            scan_file "$md_file" "/" "main" "doc" 0 1 "" 
        fi
    done

    # WebSearch Verzeichnis
    local websearch_dir="$WORKSPACE/websearch"
    if [[ -e "$websearch_dir" ]]; then
        for md_file in "$websearch_dir"/*.md; do
            local type="config"
            if [[ "${md_file##*/}" == *GUIDE* ]]; then
                type="guide"
            fi
            scan_file "$md_file" "websearch/" "websearch" "$type" 1 0 "websearch/${md_file##*/}"
        done
    fi

    # MCP Verzeichnis
    local mcp_dir="$WORKSPACE/mcp"
    if [[ -e "$mcp_dir" ]]; then
        for md_file in "$mcp_dir"/*.md; do
            if [[ -L "$md_file" ]]; then
                symlink_target=""
                IFS= read -r -d '' symlink_target < <(readlink -z -- "$md_file") || true
                scan_file "$md_file" "mcp/" "mcp" "symlink" 1 0 "$symlink_target"
            else
                scan_file "$md_file" "mcp/" "mcp" "guide" 0 1 ""
            fi
        done
    fi

    # Docs-Unterverzeichnisse
    local docs_dir="$WORKSPACE/docs"
    if [[ -e "$docs_dir" ]]; then
        for subdir in "$docs_dir"/*; do
            if [[ -d "$subdir" ]]; then
                for md_file in "$subdir"/*.md; do
                    scan_file "$md_file" "docs/${subdir##*/}/" "${subdir##*/}" "doc" 0 1 ""
                done
            fi
        done
    fi

    # Cluster, Memory, Reports, Skills
    for category in cluster memory reports skills; do
        local cat_dir="$WORKSPACE/$category"
        if [[ -e "$cat_dir" ]]; then
            for md_file in "$cat_dir"/*.md; do
                scan_file "$md_file" "$category/" "$category" "doc" 0 1 ""
            done
        fi
    done
}

update_database() {
    SQL_FILE=$(mktemp)
    trap cleanup EXIT

    printf "BEGIN IMMEDIATE;\nDELETE FROM documents WHERE category != 'config';\n" >"$SQL_FILE"
    scan_documentations
    printf 'COMMIT;\n' >>"$SQL_FILE"

    sqlite3 -bail "$DB_PATH" <"$SQL_FILE"
}

export_all() {
    local table
    local json_path
    local csv_path

    for table in documents skills symlinks; do
        json_path="$WORKSPACE/db_${table}.json"
        sqlite3 -json "$DB_PATH" "SELECT * FROM \"$table\";" | jq '.' >"$json_path"
        printf '✅ %s\n' "$json_path"

        csv_path="$WORKSPACE/db_${table}.csv"
        sqlite3 -header -csv "$DB_PATH" "SELECT * FROM \"$table\";" >"$csv_path"
        printf '✅ %s\n' "$csv_path"
    done
}

main() {
    printf '%s\n' '============================================================'
    printf '%s\n' 'DOCS.DB UPDATER'
    printf '%s\n' '============================================================'

    printf '\n%s\n' '--- Scanne Dokumentationen ---'
    update_database
    printf 'Gefunden: %s Dokumente\n' "$DOCS_COUNT"

    printf '\n%s\n' '--- Aktualisiere docs.db ---'
    printf '✅ %s Dokumente in docs.db aktualisiert\n' "$DOCS_COUNT"

    printf '\n%s\n' '--- Erstelle Exporte ---'
    export_all

    printf '\n%s\n' '============================================================'
    printf '%s\n' 'DOCS.DB AKTUALISIERT'
    printf '%s\n' '============================================================'
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
