#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "3befc6c24078b15be9089fe4b458189e54d20a14c60d86d7e8c83fd1a1406867", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "shell"}
# artifact_template.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/artifact_template.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# artifact_template.css — portiert nach Bash 5
# Quelle: css, Projects@Telegram-Monitor:web/artifact_template.css
# Erzeugt das Stylesheet strukturell und schreibt es in die Zieldatei.

if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <ausgabedatei.css>\n' "${0##*/}" >&2
  exit 2
fi

ziel=$1

declare -a zeilen=()

# Haengt eine Zeile an den Ausgabepuffer an.
zeile() { zeilen+=("$*"); }

# Schreibt eine Regel: Selektor plus Deklarationen.
regel() {
  local selektor=$1
  shift
  zeile "${selektor}{"
  local dekl
  for dekl in "$@"; do
    zeile "  ${dekl};"
  done
  zeile "}"
}

# Schreibt eine @keyframes-Regel; Schritte im Format "selektor|deklaration".
keyframes() {
  local name=$1
  shift
  zeile "@keyframes ${name}{"
  local schritt selektor dekl
  for schritt in "$@"; do
    selektor=${schritt%%|*}
    dekl=${schritt#*|}
    zeile "  ${selektor}{${dekl}}"
  done
  zeile "}"
}

# --- Kopfkommentare -------------------------------------------------------

zeile '/* abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"} */'
zeile '/* artifact_template.html — portiert nach css */'
zeile '/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */'
zeile '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */'
zeile ''

# --- Design-Token ---------------------------------------------------------

declare -a root_vars=(
  '--bg:#ffffff'
  '--soft:#f6f7f9'
  '--line:#e3e6ea'
  '--text:#16191d'
  '--muted:#6b7280'
  '--accent:#2481cc'
  '--accent-soft:#e8f2fb'
  '--discord:#5865f2'
  '--discord-soft:#eceefe'
  '--ok:#15803d'
  '--ok-soft:#e7f6ec'
  '--err:#b91c1c'
  '--err-soft:#fdeceb'
  '--warn:#b45309'
  '--warn-soft:#fdf3e3'
)

regel ':root' "${root_vars[@]}" 'color-scheme: light'
zeile ''

# --- Grundlayout ----------------------------------------------------------

regel '*' 'box-sizing:border-box'

regel 'body' \
  'margin:0' \
  'background:var(--bg)' \
  'color:var(--text)' \
  'font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'

regel '.wrap' 'max-width:940px' 'margin:0 auto' 'padding:4px 2px 40px'

regel 'h1' 'font-size:20px' 'margin:0 0 4px'

regel 'h2' \
  'font-size:14px' \
  'margin:26px 0 10px' \
  'text-transform:uppercase' \
  'letter-spacing:.05em' \
  'color:var(--muted)' \
  'font-weight:650'

regel '.sub' 'color:var(--muted)' 'font-size:13px' 'margin:0 0 12px'

# --- Steuerleiste ---------------------------------------------------------

regel '.bar' \
  'display:flex' \
  'gap:8px' \
  'flex-wrap:wrap' \
  'align-items:center' \
  'margin:12px 0 6px'

regel 'select,input' \
  'font:inherit' \
  'border:1px solid var(--line)' \
  'border-radius:8px' \
  'padding:7px 10px' \
  'background:var(--bg)' \
  'color:var(--text)'

regel 'button' \
  'font:inherit' \
  'font-weight:600' \
  'border:1px solid var(--line)' \
  'background:var(--bg)' \
  'color:var(--text)' \
  'border-radius:8px' \
  'padding:7px 13px' \
  'cursor:pointer'

regel 'button.primary' \
  'background:var(--accent)' \
  'border-color:var(--accent)' \
  'color:#fff'

regel 'button:disabled' 'opacity:.55' 'cursor:default'

# --- Live-Anzeige ---------------------------------------------------------

regel '.live' \
  'display:inline-flex' \
  'align-items:center' \
  'gap:7px' \
  'font-size:12.5px' \
  'color:var(--muted)' \
  'font-weight:600'

regel '.dot' \
  'width:9px' \
  'height:9px' \
  'border-radius:50%' \
  'background:var(--ok)' \
  'animation:pulse 1.8s infinite'

regel '.dot.paused' 'background:var(--muted)' 'animation:none'
regel '.dot.err' 'background:var(--err)' 'animation:none'

keyframes 'pulse' '0%,100%|opacity:1' '50%|opacity:.3'
zeile ''

# --- Chips ----------------------------------------------------------------

regel '.chips' 'display:flex' 'gap:6px' 'flex-wrap:wrap' 'margin:8px 0 4px'

regel '.chip' \
  'font-size:11.5px' \
  'padding:3px 9px' \
  'border-radius:99px' \
  'background:var(--ok-soft)' \
  'color:var(--ok)' \
  'font-weight:650'

regel '.chip.off' 'background:var(--soft)' 'color:var(--muted)'
regel '.chip.mode' 'background:var(--accent-soft)' 'color:var(--accent)'
regel '.chip.warn' 'background:var(--warn-soft)' 'color:var(--warn)'

# --- Karten ---------------------------------------------------------------

regel '.card' \
  'border:1px solid var(--line)' \
  'border-radius:12px' \
  'padding:14px 16px' \
  'margin-bottom:10px'

regel '.head' 'display:flex' 'gap:11px' 'align-items:flex-start'

regel '.avatar' \
  'width:38px' \
  'height:38px' \
  'border-radius:50%' \
  'object-fit:cover' \
  'background:var(--soft)' \
  'flex:none'

regel '.title' \
  'font-weight:650' \
  'font-size:15px' \
  'display:flex' \
  'gap:7px' \
  'align-items:center' \
  'flex-wrap:wrap'

regel '.meta' 'color:var(--muted)' 'font-size:12.5px' 'margin-top:2px'

regel '.desc' 'font-size:13.5px' 'margin-top:7px' 'white-space:pre-wrap'

# --- Tags und Bewertung ---------------------------------------------------

regel '.tag' \
  'font-size:11px' \
  'padding:2px 7px' \
  'border-radius:5px' \
  'background:var(--soft)' \
  'color:var(--muted)' \
  'font-weight:650'

regel '.tag.tg' 'background:var(--accent-soft)' 'color:var(--accent)'
regel '.tag.dc' 'background:var(--discord-soft)' 'color:var(--discord)'
regel '.tag.ok' 'background:var(--ok-soft)' 'color:var(--ok)'
regel '.tag.no' 'background:var(--err-soft)' 'color:var(--err)'

regel '.score' \
  'font-variant-numeric:tabular-nums' \
  'font-size:11.5px' \
  'color:var(--muted)' \
  'border:1px solid var(--line)' \
  'border-radius:5px' \
  'padding:1px 6px'

# --- Nachrichtenstrom -----------------------------------------------------

regel '.stream' \
  'max-height:430px' \
  'overflow:auto' \
  'border:1px solid var(--line)' \
  'border-radius:10px' \
  'padding:4px 12px' \
  'margin-top:11px' \
  'background:var(--soft)'

regel '.post' \
  'border-left:3px solid var(--accent-soft)' \
  'padding:6px 0 6px 11px' \
  'margin:9px 0' \
  'background:var(--bg)' \
  'border-radius:0 6px 6px 0' \
  'padding-right:8px'

regel '.post.fresh' 'border-left-color:var(--ok)' 'background:#f3fbf5'

regel '.when' 'color:var(--muted)' 'font-size:12px'

regel '.txt' \
  'font-size:13.5px' \
  'white-space:pre-wrap' \
  'margin-top:3px' \
  'word-break:break-word'

regel '.reac' 'font-size:12px' 'color:var(--muted)' 'margin-top:4px'

regel '.new-badge' \
  'background:var(--ok)' \
  'color:#fff' \
  'font-size:10.5px' \
  'font-weight:700' \
  'padding:1px 6px' \
  'border-radius:4px' \
  'margin-left:6px'

# --- Zustaende und Hinweise -----------------------------------------------

regel '.empty' \
  'color:var(--muted)' \
  'border:1px dashed var(--line)' \
  'border-radius:10px' \
  'padding:16px' \
  'text-align:center' \
  'font-size:13.5px'

regel '.errbox' \
  'background:var(--err-soft)' \
  'border:1px solid #f5c6c2' \
  'color:var(--err)' \
  'padding:9px 12px' \
  'border-radius:8px' \
  'font-size:13px' \
  'margin-top:8px'

regel '.note' \
  'background:var(--soft)' \
  'border:1px solid var(--line)' \
  'border-radius:10px' \
  'padding:12px 14px' \
  'font-size:13.5px' \
  'color:var(--muted)' \
  'margin-top:18px'

regel '.note b' 'color:var(--text)'

regel 'code' \
  'background:var(--soft)' \
  'padding:1px 5px' \
  'border-radius:4px' \
  'font-size:12.5px' \
  'font-family:ui-monospace,SFMono-Regular,Menlo,monospace'

regel 'a' 'color:var(--accent)' 'text-decoration:none'
regel 'a:hover' 'text-decoration:underline'

regel 'details' \
  'margin-top:20px' \
  'border:1px solid var(--line)' \
  'border-radius:12px' \
  'padding:12px 14px'

regel 'summary' 'cursor:pointer' 'font-weight:650' 'font-size:14px'

# --- Ausgabe --------------------------------------------------------------

for z in "${zeilen[@]}"; do
  printf '%s\n' "$z"
done > "$ziel"
