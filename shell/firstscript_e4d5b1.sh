#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "6e56c680a0d5046147dc928ccc5e06d55b51824c2aa96b57b0680b42f226d616", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "shell"}
# firstscript.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Erzeugt firstscript.css und schreibt das Ergebnis in die uebergebene Datei.

if [[ $# -lt 1 ]]; then
  printf 'Aufruf: %s <zieldatei>\n' "${0##*/}" >&2
  exit 1
fi

ziel="$1"

# Zaehlt die bereits ausgegebenen Regeln, damit zwischen den Bloecken
# genau eine Leerzeile steht.
_regel_nr=0

# Gibt eine CSS-Regel aus: Selektor gefolgt von den Deklarationen.
regel() {
  local selektor="$1"
  shift
  if (( _regel_nr > 0 )); then
    printf '\n'
  fi
  printf '%s {\n' "$selektor"
  local deklaration
  for deklaration in "$@"; do
    printf '  %s;\n' "$deklaration"
  done
  printf '}\n'
  _regel_nr=$((_regel_nr + 1))
}

# Gibt einen CSS-Kommentar aus.
kommentar() {
  printf '/* %s */\n' "$1"
}

{
  kommentar 'abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"}'
  kommentar 'firstscript.html — portiert nach css'
  kommentar 'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html'
  kommentar 'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html'
  kommentar 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
  printf '\n'

  regel 'body' \
    'margin: 0' \
    'padding: 0' \
    'font-family: sans-serif'

  regel '.header-wrapper' \
    'role: banner'

  regel '.header' \
    'display: flex' \
    'justify-content: space-between' \
    'align-items: center' \
    'padding: 10px'

  regel '.headertitle a' \
    'text-decoration: none' \
    'color: inherit'

  regel '.rel' \
    'role: navigation' \
    'aria-label: related navigation'

  regel '.content-wrapper' \
    'display: flex'

  regel '.content' \
    'display: flex'

  regel '.sidebar' \
    'width: 250px' \
    'padding: 20px'

  regel '.sidebar h3' \
    'margin-top: 1.5em'

  regel '.sidebar ul' \
    'list-style-type: none' \
    'padding-left: 0'

  regel '.sidebar li' \
    'margin-bottom: 5px'

  regel '.sidebar .toctree-l1 a' \
    'text-decoration: none'

  regel '.sidebar .toctree-l1.current a' \
    'font-weight: bold'

  regel '.sidebar .caption' \
    'role: heading' \
    'font-weight: bold' \
    'margin-top: 20px'

  regel '.search' \
    'margin-top: 10px'

  regel '.search input[type="text"]' \
    'width: 100%' \
    'box-sizing: border-box'

  regel '.document' \
    'flex-grow: 1' \
    'padding: 20px'

  regel '.documentwrapper' \
    'display: flex'

  regel '.bodywrapper' \
    'flex-grow: 1'

  regel '.body' \
    'role: main'

  regel '.section' \
    'margin-bottom: 30px'

  regel '.section h1' \
    'border-bottom: 1px solid #ccc' \
    'padding-bottom: 10px'

  regel '.highlight-default' \
    'background-color: #f5f5f5' \
    'padding: 10px' \
    'overflow-x: auto'

  regel '.highlight pre' \
    'margin: 0' \
    'white-space: pre'

  regel '.footer-wrapper' \
    'clear: both'

  regel '.footer' \
    'display: flex' \
    'justify-content: space-between' \
    'align-items: center' \
    'padding: 10px' \
    'border-top: 1px solid #ccc'

  regel '.footer .left' \
    'flex: 1'

  regel '.footer .right' \
    'flex: 1' \
    'text-align: right'

  regel '.clearer' \
    'clear: both'
} > "$ziel"
