#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "633ac2d2d8475f0a1ecb340d5cea47610764e7b8c13b4a5c871df06c307893c2", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "shell"}
# tree_indexer_v2.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Tree Indexer v2 - Erweitertes Tracking mit Metadaten
# Portiert von Python nach Bash 5

WORKSPACE="/home/openclaw/.openclaw/workspace"
DB_DIR="$WORKSPACE/db"
DB_PATH="$DB_DIR/tree.db"

# Hilfsfunktionen
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

error() {
    echo "ERROR: $*" >&2
}

# Prüfen ob sqlite3 installiert ist
if ! command -v sqlite3 >/dev/null 2>&1; then
    error "sqlite3 ist nicht installiert. Bitte installieren: apt-get install sqlite3"
    exit 1
fi

# Verzeichnisse erstellen
mkdir -p "$DB_DIR"

# Hilfsfunktion: MD5-Hash aus Pfad (16 Zeichen)
generate_file_id() {
    local path="$1"
    echo -n "$path" | md5sum | cut -c1-16
}

# Hilfsfunktion: Dateimetadaten extrahieren
get_file_metadata() {
    local full_path="$1"
    if [[ -e "$full_path" ]]; then
        local size mtime
        size=$(stat -c '%s' "$full_path" 2>/dev/null || echo "0")
        mtime=$(stat -c '%Y' "$full_path" 2>/dev/null || echo "0")
        echo "$size $mtime"
    else
        echo "0 0"
    fi
}

# Hilfsfunktion: ISO-Format aus Unix-Timestamp
timestamp_to_iso() {
    local ts="$1"
    date -d "@$ts" '+%Y-%m-%dT%H:%M:%S' 2>/dev/null || echo ""
}

# Hilfsfunktion: Aktuellen Timestamp als Float (Bash 5.0+ unterstützt keine Floats direkt)
get_current_timestamp() {
    date +%s
}

# Hilfsfunktion: JSON-String escapen
json_escape() {
    local str="$1"
    # Escape Backslash, Anführungszeichen, Steuerzeichen
    str="${str//\\/\\\\}"
    str="${str//\"/\\\"}"
    str="${str//$'\t'/\\t}"
    str="${str//$'\n'/\\n}"
    str="${str//$'\r'/\\r}"
    echo "$str"
}

# Hilfsfunktion: DB-Verbindung herstellen
connect_db() {
    sqlite3 "$DB_PATH"
}

# Schema initialisieren
init_schema_v2() {
    log "✅ Initialisiere tree.db Schema v2"
    
    connect_db <<'SQL'
-- Haupttabelle mit erweiterten Metadaten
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

-- Historie-Tabelle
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

-- Indizes
CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);
CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);
CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);
CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);
SQL
}

# Verzeichnis scannen
scan_directory_detailed() {
    local root_path="$1"
    local max_depth="${2:-8}"
    local root
    root=$(realpath "$root_path" 2>/dev/null || echo "$root_path")
    
    # Temp-Datei für Einträge
    local tmp_entries
    tmp_entries=$(mktemp)
    trap "rm -f '$tmp_entries'" EXIT
    
    # rglob-Ersatz mit find
    while IFS= read -r -d '' item; do
        # Relative Pfad berechnen
        local rel_path="${item#$root/}"
        # Wenn item == root, dann skip
        if [[ "$item" == "$root" ]]; then
            continue
        fi
        
        # Depth berechnen
        local depth
        depth=$(echo "$rel_path" | tr '/' '\n' | wc -l)
        
        if (( depth > max_depth )); then
            continue
        fi
        
        # Dateiname
        local name
        name=$(basename "$item")
        
        # Typ bestimmen
        local type
        if [[ -L "$item" ]]; then
            type="symlink"
        elif [[ -d "$item" ]]; then
            type="directory"
        else
            type="file"
        fi
        
        # Parent path
        local parent_path
        parent_path=$(dirname "$rel_path")
        if [[ "$parent_path" == "." ]]; then
            parent_path=""
        fi
        
        # Metadaten
        local size mtime mtime_iso
        read -r size mtime <<< "$(get_file_metadata "$item")"
        mtime_iso=$(timestamp_to_iso "$mtime")
        
        # File ID
        local file_id
        file_id=$(generate_file_id "$rel_path")
        
        # Eintrag speichern (CSV-ähnlich mit | als Trenner)
        echo "$file_id|$root|$rel_path|$name|$type|$depth|$parent_path|$size|$mtime|$mtime_iso" >> "$tmp_entries"
        
    done < <(find "$root" -mindepth 1 -print0)
    
    cat "$tmp_entries"
}

# Datenbank aktualisieren
update_database() {
    local entries_file="$1"
    local now_timestamp
    now_timestamp=$(get_current_timestamp)
    local now_iso
    now_iso=$(date '+%Y-%m-%dT%H:%M:%S')
    
    # Temp-Datei für Statistiken
    local stats_file
    stats_file=$(mktemp)
    echo "new=0" > "$stats_file"
    echo "modified=0" >> "$stats_file"
    echo "moved=0" >> "$stats_file"
    echo "unchanged=0" >> "$stats_file"
    echo "deleted=0" >> "$stats_file"
    
    # Alle bestehenden Einträge als "potentiell gelöscht" markieren
    connect_db <<SQL
UPDATE tree_entries_v2 SET change_type = NULL;
SQL
    
    # Einträge verarbeiten
    while IFS='|' read -r file_id root_path relative_path name type depth parent_path size_bytes mtime_timestamp mtime_iso; do
        # Prüfen ob Eintrag existiert
        local existing
        existing=$(connect_db <<SQL
SELECT file_id, relative_path, mtime_timestamp, size_bytes, previous_size_bytes
FROM tree_entries_v2 WHERE file_id = '$file_id';
SQL
)
        
        if [[ -n "$existing" ]]; then
            # Bestehenden Eintrag verarbeiten
            local old_path old_mtime old_size
            old_path=$(echo "$existing" | cut -d'|' -f2)
            old_mtime=$(echo "$existing" | cut -d'|' -f3)
            old_size=$(echo "$existing" | cut -d'|' -f4)
            
            # Größenänderung berechnen
            local size_change=$((size_bytes - old_size))
            
            # Änderungstyp bestimmen
            local change_type="UNCHANGED"
            if [[ "$old_path" != "$relative_path" ]]; then
                change_type="MOVED"
            elif (( mtime_timestamp != old_mtime || size_bytes != old_size )); then
                change_type="MODIFIED"
            fi
            
            # Update ausführen
            local old_path_escaped new_path_escaped
            old_path_escaped=$(json_escape "$old_path")
            new_path_escaped=$(json_escape "$relative_path")
            
            local prev_path_sql
            if [[ "$change_type" == "MOVED" ]]; then
                prev_path_sql="'$old_path_escaped'"
            else
                prev_path_sql="NULL"
            fi
            
            local orig_path_sql
            if [[ "$change_type" == "MOVED" ]]; then
                orig_path_sql="'$old_path_escaped'"
            else
                orig_path_sql="COALESCE(original_path, '$old_path_escaped')"
            fi
            
            connect_db <<SQL
UPDATE tree_entries_v2 SET
    size_bytes = $size_bytes,
    previous_size_bytes = $old_size,
    size_change_bytes = $size_change,
    mtime_timestamp = $mtime_timestamp,
    mtime_iso = '$(json_escape "$mtime_iso")',
    last_seen_timestamp = $now_timestamp,
    change_type = '$change_type',
    previous_path = $prev_path_sql,
    original_path = $orig_path_sql,
    updated_at = CURRENT_TIMESTAMP
WHERE file_id = '$file_id';
SQL
            
            # Historie loggen
            if [[ "$change_type" == "MODIFIED" || "$change_type" == "MOVED" ]]; then
                connect_db <<SQL
INSERT INTO file_history
(file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
VALUES ('$file_id', $now_timestamp, '$change_type', '$old_path_escaped', '$new_path_escaped', $old_size, $size_bytes);
SQL
            fi
            
            # Statistik aktualisieren
            case "$change_type" in
                NEW)         sed -i 's/^new=.*/new=0/' "$stats_file" ;;
                MODIFIED)    sed -i 's/^modified=.*/modified=1/' "$stats_file" ;;
                MOVED)       sed -i 's/^moved=.*/moved=1/' "$stats_file" ;;
                UNCHANGED)   sed -i 's/^unchanged=.*/unchanged=1/' "$stats_file" ;;
            esac
        else
            # Neue Datei einfügen
            connect_db <<SQL
INSERT INTO tree_entries_v2
(file_id, root_path, relative_path, name, type, depth, parent_path,
 size_bytes, previous_size_bytes, size_change_bytes,
 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
 change_type, content_hash)
VALUES ('$file_id', '$(json_escape "$root_path")', '$(json_escape "$relative_path")', '$(json_escape "$name")', '$type', $depth, '$(json_escape "$parent_path")',
 $size_bytes, $size_bytes, 0,
 $mtime_timestamp, '$(json_escape "$mtime_iso")', $now_timestamp, $now_timestamp,
 'NEW', NULL);
SQL
            
            sed -i 's/^new=.*/new=1/' "$stats_file"
        fi
        
    done < "$entries_file"
    
    # Markiere nicht aktualisierte Einträge als DELETED (älter als 1 Stunde)
    local cutoff_timestamp=$((now_timestamp - 3600))
    
    local deleted_count
    deleted_count=$(connect_db <<SQL
UPDATE tree_entries_v2 
SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
WHERE change_type IS NULL OR last_seen_timestamp < $cutoff_timestamp;
SELECT changes();
SQL
)
    
    sed -i "s/^deleted=.*/deleted=$deleted_count/" "$stats_file"
    
    # Statistiken ausgeben
    local new modified moved unchanged deleted
    new=$(grep '^new=' "$stats_file" | cut -d= -f2)
    modified=$(grep '^modified=' "$stats_file" | cut -d= -f2)
    moved=$(grep '^moved=' "$stats_file" | cut -d= -f2)
    unchanged=$(grep '^unchanged=' "$stats_file" | cut -d= -f2)
    deleted=$(grep '^deleted=' "$stats_file" | cut -d= -f2)
    
    echo "new=$new"
    echo "modified=$modified"
    echo "moved=$moved"
    echo "unchanged=$unchanged"
    echo "deleted=$deleted"
}

# Änderungen exportieren
export_changes() {
    local since_hours="${1:-24}"
    local since_timestamp
    since_timestamp=$(($(get_current_timestamp) - since_hours * 3600))
    
    local export_file="$WORKSPACE/tree_changes_last_${since_hours}h.json"
    
    # JSON-Header
    echo "[" > "$export_file"
    
    local first=true
    connect_db <<SQL | while IFS='|' read -r file_id root_path relative_path name type depth parent_path size_bytes mtime_timestamp mtime_iso first_seen last_seen change_type original_name original_path previous_path content_hash created_at updated_at; do
SELECT 
    file_id, root_path, relative_path, name, type, depth, parent_path,
    size_bytes, mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
    change_type, original_name, original_path, previous_path, content_hash,
    created_at, updated_at
FROM tree_entries_v2 
WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
AND last_seen_timestamp > $since_timestamp
ORDER BY last_seen_timestamp DESC;
SQL
        if [[ "$first" == "true" ]]; then
            first=false
        else
            echo ","
        fi
        
        # JSON-Objekt erzeugen
        cat <<JSONENTRY
  {
    "file_id": "$(json_escape "$file_id")",
    "root_path": "$(json_escape "$root_path")",
    "relative_path": "$(json_escape "$relative_path")",
    "name": "$(json_escape "$name")",
    "type": "$type",
    "depth": $depth,
    "parent_path": "$(json_escape "$parent_path")",
    "size_bytes": $size_bytes,
    "mtime_timestamp": $mtime_timestamp,
    "mtime_iso": "$(json_escape "$mtime_iso")",
    "first_seen_timestamp": $first_seen,
    "last_seen_timestamp": $last_seen,
    "change_type": "$change_type",
    "original_name": "$(json_escape "$original_name")",
    "original_path": "$(json_escape "$original_path")",
    "previous_path": "$(json_escape "$previous_path")",
    "content_hash": "$(json_escape "$content_hash")",
    "created_at": "$(json_escape "$created_at")",
    "updated_at": "$(json_escape "$updated_at")"
  }
JSONENTRY
    done
    
    echo "]" >> "$export_file"
    
    local count
    count=$(connect_db <<SQL
SELECT COUNT(*) FROM tree_entries_v2 
WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
AND last_seen_timestamp > $since_timestamp;
SQL
)
    
    log "✅ Änderungen exportiert: $export_file ($count Einträge)"
}

# Hauptfunktion
main() {
    log "============================================================"
    log "TREE INDEXER v2 - Erweitertes Tracking"
    log "============================================================"
    
    # Schema initialisieren
    init_schema_v2
    
    log "--- Scanning Workspace ---"
    local entries_file
    entries_file=$(mktemp)
    scan_directory_detailed "/home/openclaw/.openclaw/workspace/" 8 > "$entries_file"
    local entry_count
    entry_count=$(wc -l < "$entries_file")
    log "Gefunden: $entry_count Einträge"
    
    log "--- Aktualisiere Datenbank ---"
    local stats
    stats=$(update_database "$entries_file")
    
    # Stats parsen
    local new modified moved unchanged deleted
    new=$(echo "$stats" | grep '^new=' | cut -d= -f2)
    modified=$(echo "$stats" | grep '^modified=' | cut -d= -f2)
    moved=$(echo "$stats" | grep '^moved=' | cut -d= -f2)
    unchanged=$(echo "$stats" | grep '^unchanged=' | cut -d= -f2)
    deleted=$(echo "$stats" | grep '^deleted=' | cut -d= -f2)
    
    log "Statistiken:"
    log "  NEU:        $new"
    log "  MODIFIED:   $modified"
    log "  MOVED:      $moved"
    log "  UNCHANGED:  $unchanged"
    log "  DELETED:    $deleted"
    
    log "--- Exportiere Änderungen (24h) ---"
    export_changes 24
    
    log "============================================================"
    log "TREE INDEXING ABGESCHLOSSEN"
    log "============================================================"
}

# Aufruf
main "$@"
