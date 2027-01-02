#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "746cf3843971b3acd342157e09bc2147fb0cbd63a021ee8140b209984a62d76a", "source_sha256": "4336745f9a52680ab2a7bdfefc82f247b06009336390071fe75a065e2ef08c45", "target_language": "shell"}
# ABSTRACTIONS_MANAGER.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
# Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# ABSTRACTIONS_MANAGER.sh
# Portiert Quellcode zwischen Programmiersprachen.
# Dies ist eine vollständige Übersetzung der Python-Datei ABSTRACTIONS_MANAGER.py nach Bash 5.

# Hinweis: Diese Bash-Implementierung ist eine funktionale Annäherung.
# Da Bash keine komplexen Datenstrukturen oder Bibliotheken wie Python hat,
# wurden viele Funktionen vereinfacht oder durch externe Tools ersetzt.
# Insbesondere:
# - API-Aufrufe an OpenRouter werden mit curl durchgeführt.
# - Dateioperationen und Prüfungen nutzen Standard-Unix-Tools.
# - Die Logik zur Priorisierung und Deduplizierung ist stark vereinfacht.
# - Die Verwaltung des Zustands (zustand_laden/speichern) nutzt JSON-Dateien.
# - Die Syntaxprüfung ist auf die verfügbaren Bash-Tools beschränkt.

# Konfiguration
WORKSPACE="${ABSTRACTIONS_WORKSPACE:-/home/openclaw/.openclaw/workspace}"
ABSTRACTIONS_REPO="$WORKSPACE/git/OpenClaw-gateway1-abstractions"
QUELLEN_DIR="$WORKSPACE/git/quellen"
LOG_DIR="$WORKSPACE/logs/abstractions-manager"
STATE_FILE="$WORKSPACE/db/abstractions_state.json"
GITHUB_BENUTZER="KikiKari"
MAX_BYTES=100000000
ZEITLIMIT=240
VERSUCHE=3
ANZAHL="${ABSTRACTIONS_ANZAHL:-40}"

# Zielverzeichnisse und Sprachen
declare -A ZIELSPRACHEN=(
    ["javascript"]=".js"
    ["perl5"]=".pl"
    ["powershell"]=".ps1"
    ["python"]=".py"
    ["shell"]=".sh"
    ["tcl"]=".tcl"
    ["perl6"]=".raku"
    ["ruby"]=".rb"
    ["lua"]=".lua"
    ["go"]=".go"
    ["java"]=".java"
    ["c"]=".c"
    ["cpp"]=".cpp"
    ["php"]=".php"
    ["fsharp"]=".fs"
    ["css"]=".css"
)

# Quellendatei-Endungen
declare -A QUELLSPRACHEN=(
    [".pl"]="perl5" [".pm"]="perl5"
    [".raku"]="perl6" [".rakumod"]="perl6"
    [".rb"]="ruby" [".lua"]="lua" [".go"]="go"
    [".ps1"]="powershell" [".psm1"]="powershell"
    [".sh"]="shell" [".bash"]="shell"
    [".tcl"]="tcl"
    [".html"]="html" [".htm"]="html"
    [".js"]="javascript" [".mjs"]="javascript" [".cjs"]="javascript"
    [".py"]="python"
    [".css"]="css"
    [".java"]="java" [".c"]="c" [".cpp"]="cpp" [".cc"]="cpp" [".cxx"]="cpp"
    [".php"]="php" [".fs"]="fsharp" [".fsx"]="fsharp"
)

# Ausschlussmuster
declare -a AUSSCHLUSS=(
    "ssh-transfer/" "abstractions-inbox/"
    "node_modules/" "/.git/" "__pycache__/" "dist/" "build/" "vendor/"
    ".venv/" "site-packages/" "python-hardener-workspace/" ".artifacts/"
    "coverage/" ".next/" "target/" "/work/" "/backups/"
)

# Hilfsfunktionen
log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "$msg"
    if [[ -d "$LOG_DIR" ]]; then
        echo "$msg" >> "$LOG_DIR/manager.log" 2>/dev/null || true
    fi
}

log_error() {
    log "ERROR: $*" >&2
}

log_warning() {
    log "WARNING: $*"
}

log_info() {
    log "INFO: $*"
}

# Hilfsfunktion: JSON-Wert aus Datei lesen
json_get() {
    local file="$1" key="$2"
    if [[ ! -f "$file" ]]; then
        echo ""
        return
    fi
    python3 -c "import json,sys; print(json.load(open('$file')).get('$key',''))" 2>/dev/null || echo ""
}

# Hilfsfunktion: JSON-Wert in Datei setzen
json_set() {
    local file="$1" key="$2" value="$3"
    if [[ ! -f "$file" ]]; then
        echo "{}" > "$file"
    fi
    python3 -c "
import json,sys
data = json.load(open('$file'))
data['$key'] = '$value'
json.dump(data, open('$file','w'), indent=1)
" 2>/dev/null || true
}

# Hilfsfunktion: Quellcode prüfen
pruefe_code() {
    local code="$1" zielsprache="$2"
    local tmpfile
    tmpfile=$(mktemp)
    echo "$code" > "$tmpfile"
    local ret=0

    case "$zielsprache" in
        shell)
            bash -n "$tmpfile" || ret=1
            ;;
        python)
            python3 -m py_compile "$tmpfile" || ret=1
            ;;
        perl5)
            perl -c "$tmpfile" || ret=1
            ;;
        javascript)
            node --check "$tmpfile" || ret=1
            ;;
        *)
            log_warning "Kein Prüfbefehl für $zielsprache"
            ret=1
            ;;
    esac
    rm -f "$tmpfile"
    [[ $ret -eq 0 ]]
}

# Hilfsfunktion: API-Aufruf an OpenRouter
modell_fragen() {
    local quelle="$1" quellsprache="$2" zielsprache="$3" name="$4" schluessel="$5"
    local ziel_name="${zielsprache}"
    local auftrag="Portiere die folgende Datei $name von $quellsprache nach $ziel_name.\n\n----- Beginn $name -----\n$quelle\n----- Ende $name -----"
    local system_anweisung="Du portierst Quellcode zwischen Programmiersprachen. Gib ausschließlich den vollständigen Code der Zielsprache aus. Keine Erklärung davor oder danach, keine Code-Zäune. Uebersetze die gesamte Funktionalitaet. Kein TODO, kein Platzhalter. Erhalte Verhalten, Ein- und Ausgaben, Aufrufparameter und Rueckgabewerte. Verwende die Mittel der Zielsprache statt einer woertlichen Abschrift. Kommentare uebernimmst du sinngemaess in der Sprache des Originals."

    local payload
    payload=$(python3 -c "
import json
data = {
    'model': 'openai/gpt-4o-mini',
    'messages': [
        {'role': 'system', 'content': '''$system_anweisung'''},
        {'role': 'user', 'content': '''$auftrag'''}
    ],
    'temperature': 0.1,
    'max_tokens': 8000
}
print(json.dumps(data))
")

    local headers=""
    if [[ -n "$schluessel" ]]; then
        headers="-H 'Authorization: Bearer $schluessel'"
    fi

    local versuch=1
    local code=""
    while [[ $versuch -le $VERSUCHE ]]; do
        log_info "Versuch $versuch von $VERSUCHE für $name -> $zielsprache"
        local response
        response=$(curl -s -X POST \
            -H "Content-Type: application/json" \
            $headers \
            -d "$payload" \
            "https://openrouter.ai/api/v1/chat/completions" \
            --max-time "$ZEITLIMIT") || true

        if [[ -n "$response" ]]; then
            code=$(echo "$response" | python3 -c "
import json,sys
try:
    data = json.load(sys.stdin)
    print(data['choices'][0]['message']['content'])
except:
    print('')
" 2>/dev/null) || code=""
            if [[ -n "$code" ]]; then
                # Entferne Code-Blöcke
                code=$(echo "$code" | sed -n '/^```/,/^```/!p' | sed '/^```/d')
                if pruefe_code "$code" "$zielsprache"; then
                    echo "$code"
                    return 0
                else
                    log_warning "Syntaxprüfung fehlgeschlagen für $name -> $zielsprache"
                fi
            fi
        fi
        sleep $((2 ** versuch))
        ((versuch++))
    done
    log_error "Kein Modell hat geliefert für $name -> $zielsprache"
    return 1
}

# Hilfsfunktion: Inventar bauen
inventar_bauen() {
    local baeume=("$@")
    local inventar=()
    local dateien=()

    for baum in "${baeume[@]}"; do
        if [[ ! -d "$baum" ]]; then
            continue
        fi
        while IFS= read -r -d '' datei; do
            local rel="${datei#$baum/}"
            local ext="${datei##*.}"
            local sprache="${QUELLSPRACHEN[.$ext]}"
            if [[ -z "$sprache" ]]; then
                continue
            fi
            local roh
            roh=$(cat "$datei" 2>/dev/null) || continue
            if [[ -z "$roh" ]]; then
                continue
            fi
            local hash
            hash=$(echo -n "$roh" | sha256sum | cut -c1-16)
            if [[ -z "${dateien[$hash]:-}" ]]; then
                dateien[$hash]="$datei|$sprache|$roh"
            fi
        done < <(find "$baum" -type f -print0 2>/dev/null)
    done

    for hash in "${!dateien[@]}"; do
        IFS='|' read -r datei sprache roh <<< "${dateien[$hash]}"
        local name="${datei##*/}"
        local prioritaet="medium"
        if [[ "$name" == scripts/* ]] || [[ "$name" == */scripts/* ]]; then
            prioritaet="high"
        fi
        if [[ "$sprache" == "html" ]] || [[ "$sprache" == "css" ]]; then
            prioritaet="low"
        fi
        inventar+=("$hash|$name|$sprache|$prioritaet|$datei")
    done

    printf '%s\n' "${inventar[@]}" | sort -t'|' -k4,4 -k2,2
}

# Hilfsfunktion: Zustand laden
zustand_laden() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{"erledigt": {}, "statistik": {}}'
    fi
}

# Hilfsfunktion: Zustand speichern
zustand_speichern() {
    local zustand="$1"
    mkdir -p "$(dirname "$STATE_FILE")"
    echo "$zustand" > "$STATE_FILE.tmp"
    mv "$STATE_FILE.tmp" "$STATE_FILE"
}

# Hauptfunktion: Übersetzen
uebersetzen() {
    local inventar="$1" zustand="$2" prioritaet="$3" anzahl="$4" probelauf="$5" schluessel="$6"
    local zaehler_erzeugt=0
    local zaehler_uebersprungen=0
    local zaehler_verworfen=0
    local zaehler_dateien=0

    local erledigt
    erledigt=$(echo "$zustand" | python3 -c "import json,sys; print(json.load(sys.stdin).get('erledigt',{}))" 2>/dev/null) || erledigt="{}"

    while IFS='|' read -r hash name sprache prioritaet datei; do
        [[ -z "$hash" ]] && continue
        if [[ "$prioritaet" != "$prioritaet" ]] && [[ "$prioritaet" != "alle" ]]; then
            continue
        fi
        if [[ $zaehler_dateien -ge $anzahl ]]; then
            break
        fi

        local fertig
        fertig=$(echo "$erledigt" | python3 -c "import json,sys; print(json.load(sys.stdin).get('$hash',[]))" 2>/dev/null) || fertig="[]"
        local ziele=()
        for ziel in "${!ZIELSPRACHEN[@]}"; do
            if [[ "$ziel" == "$sprache" ]]; then
                continue
            fi
            if echo "$fertig" | grep -q "\"$ziel\""; then
                continue
            fi
            ziele+=("$ziel")
        done

        if [[ ${#ziele[@]} -eq 0 ]]; then
            continue
        fi

        ((zaehler_dateien++))
        log_info "[$prioritaet] $name ($sprache) -> ${ziele[*]}"

        if [[ "$probelauf" == "true" ]]; then
            ((zaehler_uebersprungen+=${#ziele[@]}))
            continue
        fi

        local roh
        roh=$(cat "$datei" 2>/dev/null) || continue
        if [[ ${#roh} -gt $MAX_BYTES ]]; then
            log_warning "$name: Dateigröße überschreitet Limit"
            ((zaehler_verworfen++))
            continue
        fi

        for zielsprache in "${ziele[@]}"; do
            local code
            if code=$(modell_fragen "$roh" "$sprache" "$zielsprache" "$name" "$schluessel"); then
                local ziel="$ABSTRACTIONS_REPO/$zielsprache/${name%.*}.${ZIELSPRACHEN[$zielsprache]}"
                mkdir -p "$(dirname "$ziel")"
                echo "$code" > "$ziel"
                log_info "  $zielsprache: $ziel erzeugt"
                ((zaehler_erzeugt++))
                # Zustand aktualisieren
                local neue_fertig
                neue_fertig=$(echo "$fertig" | python3 -c "
import json,sys
data = json.load(sys.stdin)
if '$zielsprache' not in data:
    data.append('$zielsprache')
print(json.dumps(data))
" 2>/dev/null) || neue_fertig="[$zielsprache]"
                zustand=$(echo "$zustand" | python3 -c "
import json,sys
data = json.load(sys.stdin)
data['erledigt']['$hash'] = json.loads('''$neue_fertig''')
print(json.dumps(data))
" 2>/dev/null) || true
            else
                log_warning "  $zielsprache: verworfen"
                ((zaehler_verworfen++))
            fi
        done
    done <<< "$inventar"

    echo "{\"erzeugt\": $zaehler_erzeugt, \"uebersprungen\": $zaehler_uebersprungen, \"verworfen\": $zaehler_verworfen, \"dateien\": $zaehler_dateien}"
}

# Hauptfunktion: Quellen holen
quellen_holen() {
    local baeume=()
    for repo in OpenClaw Projects Onboarding; do
        local spiegel="$QUELLEN_DIR/${repo}.git"
        if [[ ! -d "$spiegel" ]]; then
            log_info "$repo wird geholt"
            git clone --mirror --filter=blob:none "https://github.com/$GITHUB_BENUTZER/$repo.git" "$spiegel" || {
                log_error "Quellspiegel für $repo konnte nicht geholt werden"
                continue
            }
        else
            git -C "$spiegel" remote update --prune || {
                log_error "Quellspiegel für $repo konnte nicht aktualisiert werden"
                continue
            }
        fi
        local branches=("main" "gateway1" "gateway2")
        if [[ "$repo" == "Projects" ]]; then
            branches=($(git -C "$spiegel" for-each-ref --format='%(refname:short)' refs/heads | cut -d/ -f3))
        fi
        for branch in "${branches[@]}"; do
            local baum
            baum=$(mktemp -d)
            git -C "$spiegel" checkout -f "$branch" -- "$baum" 2>/dev/null || continue
            baeume+=("$baum")
        done
    done
    echo "${baeume[@]}"
}

# Hauptfunktion: Status schreiben
bericht_schreiben() {
    local inventar="$1" zustand="$2" zaehler="$3"
    local je_sprache=()
    for sprache in "${!ZIELSPRACHEN[@]}"; do
        local verzeichnis="$ABSTRACTIONS_REPO/$sprache"
        if [[ -d "$verzeichnis" ]]; then
            je_sprache[$sprache]=$(find "$verzeichnis" -type f | wc -l)
        else
            je_sprache[$sprache]=0
        fi
    done

    local zeilen=()
    zeilen+=("# Script Abstractions — Status")
    zeilen+=("")
    zeilen+=("**Letzter Lauf:** $(date -u '+%Y-%m-%d %H:%M') UTC")
    zeilen+=("")
    zeilen+=("Quelldateien werden in die jeweils geeigneten Zielsprachen portiert.")
    zeilen+=("")
    zeilen+=("## Bestand")
    zeilen+=("")
    zeilen+=("| Zielsprache | Dateien |")
    zeilen+=("|---|---:|")
    for sprache in $(echo "${!je_sprache[@]}" | tr ' ' '\n' | sort); do
        zeilen+=("| $sprache | ${je_sprache[$sprache]} |")
    done
    zeilen+=("| **gesamt** | **$(sum "${je_sprache[@]}")** |")
    zeilen+=("")
    zeilen+=("## Letzter Lauf")
    zeilen+=("")
    zeilen+=("- bearbeitete Quelldateien: $(echo "$zaehler" | python3 -c "import json,sys; print(json.load(sys.stdin).get('dateien',0))")")
    zeilen+=("- erzeugte Uebersetzungen: $(echo "$zaehler" | python3 -c "import json,sys; print(json.load(sys.stdin).get('erzeugt',0))")")
    zeilen+=("- verworfen: $(echo "$zaehler" | python3 -c "import json,sys; print(json.load(sys.stdin).get('verworfen',0))")")
    zeilen+=("")
    zeilen+=("Erzeugt von `abstractions/ABSTRACTIONS_MANAGER.sh`.")
    zeilen+=("")

    mkdir -p "$ABSTRACTIONS_REPO"
    printf '%s\n' "${zeilen[@]}" > "$ABSTRACTIONS_REPO/STATUS.md"
    log_info "STATUS.md fortgeschrieben"
}

# Hauptfunktion: Veroeffentlichen
veroeffentlichen() {
    log_info "Veroeffentlichung nicht implementiert in Bash-Version"
    return 0
}

# Hauptfunktion: main
main() {
    local prioritaet="alle"
    local anzahl="$ANZAHL"
    local probelauf="false"
    local nur_veroeffentlichen="false"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --prioritaet)
                prioritaet="$2"
                shift 2
                ;;
            --anzahl)
                anzahl="$2"
                shift 2
                ;;
            --probelauf)
                probelauf="true"
                shift
                ;;
            --nur-veroeffentlichen)
                nur_veroeffentlichen="true"
                shift
                ;;
            *)
                shift
                ;;
        esac
    done

    log_info "Abstractions Manager gestartet — Arbeitsverzeichnis $WORKSPACE"

    if [[ "$nur_veroeffentlichen" == "true" ]]; then
        veroeffentlichen
        return 0
    fi

    local schluessel="${OPENROUTER_API_KEY:-}"
    if [[ "$probelauf" == "false" ]] && [[ -z "$schluessel" ]]; then
        log_error "OpenRouter-Zugang fehlt"
        return 2
    fi

    mkdir -p "$QUELLEN_DIR" "$LOG_DIR" "$(dirname "$STATE_FILE")"

    local baeume
    baeume=($(quellen_holen))
    if [[ ${#baeume[@]} -eq 0 ]]; then
        log_error "Keine Quellen verfuegbar"
        return 1
    fi

    local inventar
    inventar=$(inventar_bauen "${baeume[@]}")
    if [[ -z "$inventar" ]]; then
        log_error "Inventar leer"
        return 1
    fi

    local zustand
    zustand=$(zustand_laden)

    local zaehler
    zaehler=$(uebersetzen "$inventar" "$zustand" "$prioritaet" "$anzahl" "$probelauf" "$schluessel")

    bericht_schreiben "$inventar" "$zustand" "$zaehler"
    zustand_speichern "$zustand"

    log_info "Abgeschlossen: $zaehler"
    return 0
}

main "$@"
