#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "ed21f33544afd5a97721dff8e6ed4ece5328d1a1dda18bcadb5ee38b8e9259a4", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "shell"}
# viewer.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Erzeugt viewer.css — nachvollziehbarer Aufbau der Struktur
# (Regeln, Deklarationen, verschachtelte At-Rules) statt einer rohen Zeichenkette.

if [ "$#" -ne 1 ]; then
  printf 'Aufruf: %s <ausgabedatei>\n' "${0##*/}" >&2
  exit 2
fi

OUTPUT=$1
if [ -z "$OUTPUT" ]; then
  printf 'Fehler: Ausgabedatei darf nicht leer sein\n' >&2
  exit 2
fi

LINES=()
INDENT=0

# Einrueckung als Leerzeichenkette erzeugen
pad() {
  local n=$INDENT s=''
  while [ "$n" -gt 0 ]; do
    s+=' '
    n=$((n - 1))
  done
  printf '%s' "$s"
}

# Eine Zeile mit aktueller Einrueckung ablegen
emit() {
  LINES+=("$(pad)$1")
}

# Leerzeile zwischen Bloecken
blank() {
  LINES+=("")
}

open_block() {
  emit "$1 {"
  INDENT=$((INDENT + 2))
}

close_block() {
  INDENT=$((INDENT - 2))
  emit "}"
}

# rule <selektor> <deklaration>...
rule() {
  local selector=$1
  shift
  open_block "$selector"
  local decl
  for decl in "$@"; do
    emit "$decl;"
  done
  close_block
}

# --- Kopfdokumentation -------------------------------------------------------

emit '/* abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"} */'
emit '/* viewer.html — portiert nach css */'
emit '/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */'
emit '/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */'
blank

# --- Farbvariablen -----------------------------------------------------------

rule ':root' \
  '--bg: #0f1115' \
  '--card: #171a21' \
  '--line: #262b36' \
  '--text: #f2f4f8' \
  '--muted: #9aa3b2' \
  '--tt: #fe2c55' \
  '--ok: #22c55e' \
  '--warn: #f59e0b' \
  'color-scheme: dark'
blank

open_block '@media (prefers-color-scheme: light)'
rule ':root' \
  '--bg: #f6f7f9' \
  '--card: #fff' \
  '--line: #e3e6ea' \
  '--text: #16191d' \
  '--muted: #6b7280'
close_block
blank

# --- Grundlayout -------------------------------------------------------------

rule '*' \
  'box-sizing: border-box'
blank

rule 'body' \
  'margin: 0' \
  'background: var(--bg)' \
  'color: var(--text)' \
  'font: 15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
blank

rule '.wrap' \
  'max-width: 1180px' \
  'margin: 0 auto' \
  'padding: 16px'
blank

rule 'header' \
  'display: flex' \
  'gap: 12px' \
  'align-items: center' \
  'flex-wrap: wrap' \
  'margin-bottom: 12px'
blank

rule 'h1' \
  'font-size: 17px' \
  'margin: 0' \
  'font-weight: 650'
blank

# --- Statusabzeichen ---------------------------------------------------------

rule '.badge' \
  'display: inline-flex' \
  'align-items: center' \
  'gap: 6px' \
  'font-size: 11.5px' \
  'font-weight: 700' \
  'padding: 3px 10px' \
  'border-radius: 99px' \
  'background: #2a2f3a' \
  'color: var(--muted)'
blank

rule '.badge.live' \
  'background: var(--tt)' \
  'color: #fff'
blank

rule '.badge .dot' \
  'width: 6px' \
  'height: 6px' \
  'border-radius: 50%' \
  'background: currentColor'
blank

rule '.badge.live .dot' \
  'animation: pulse 1.6s infinite'
blank

open_block '@keyframes pulse'
rule '0%, 100%' \
  'opacity: 1'
rule '50%' \
  'opacity: .25'
close_block
blank

# --- Formularelemente --------------------------------------------------------

rule 'input, select, button' \
  'font: inherit' \
  'border-radius: 8px' \
  'border: 1px solid var(--line)' \
  'background: var(--card)' \
  'color: var(--text)' \
  'padding: 9px 12px'
blank

rule 'input' \
  'min-width: 220px'
blank

rule 'button' \
  'cursor: pointer' \
  'font-weight: 600'
blank

rule 'button.primary' \
  'background: var(--tt)' \
  'border-color: var(--tt)' \
  'color: #fff'
blank

rule '.row' \
  'display: flex' \
  'gap: 8px' \
  'flex-wrap: wrap' \
  'align-items: center' \
  'margin-bottom: 10px'
blank

# --- Raster ------------------------------------------------------------------

rule '.grid' \
  'display: grid' \
  'grid-template-columns: minmax(0, 2fr) minmax(280px, 1fr)' \
  'gap: 14px'
blank

open_block '@media (max-width: 900px)'
rule '.grid' \
  'grid-template-columns: 1fr'
close_block
blank

rule '.card' \
  'background: var(--card)' \
  'border: 1px solid var(--line)' \
  'border-radius: 12px' \
  'padding: 14px'
blank

# --- Player ------------------------------------------------------------------

rule '.player' \
  'position: relative' \
  'width: 100%' \
  'aspect-ratio: 9/16' \
  'max-height: 80vh' \
  'background: #000' \
  'border-radius: 12px' \
  'overflow: hidden' \
  'border: 1px solid var(--line)'
blank

rule '.player iframe' \
  'position: absolute' \
  'inset: 0' \
  'width: 100%' \
  'height: 100%' \
  'border: 0'
blank

rule '.ph' \
  'position: absolute' \
  'inset: 0' \
  'display: flex' \
  'flex-direction: column' \
  'gap: 10px' \
  'align-items: center' \
  'justify-content: center' \
  'color: var(--muted)' \
  'text-align: center' \
  'padding: 26px'
blank

# --- Metadaten ---------------------------------------------------------------

rule 'h2' \
  'font-size: 11.5px' \
  'text-transform: uppercase' \
  'letter-spacing: .05em' \
  'color: var(--muted)' \
  'margin: 0 0 8px' \
  'font-weight: 650'
blank

rule '.meta' \
  'color: var(--muted)' \
  'font-size: 13px'
blank

rule '.strong' \
  'color: var(--text)' \
  'font-weight: 600'
blank

# --- Stream-Liste ------------------------------------------------------------

rule '.stream' \
  'display: flex' \
  'gap: 10px' \
  'padding: 6px 0' \
  'border-bottom: 1px solid var(--line)' \
  'font-size: 13px'
blank

rule '.stream:last-child' \
  'border-bottom: 0'
blank

rule '.stream .when' \
  'color: var(--muted)' \
  'white-space: nowrap' \
  'font-variant-numeric: tabular-nums'
blank

rule '.stream .t' \
  'flex: 1' \
  'min-width: 0' \
  'overflow: hidden' \
  'text-overflow: ellipsis' \
  'white-space: nowrap'
blank

rule '.stream.now' \
  'color: var(--tt)' \
  'font-weight: 650'
blank

rule '.hint' \
  'font-size: 12.5px' \
  'color: var(--muted)' \
  'line-height: 1.45' \
  'margin-top: 10px'
blank

# --- Links und Code ----------------------------------------------------------

rule 'a' \
  'color: var(--tt)'
blank

rule 'a:hover' \
  'text-decoration: underline'
blank

rule 'code' \
  'background: rgba(127, 127, 127, .15)' \
  'padding: 1px 5px' \
  'border-radius: 4px' \
  'font-size: 12.5px' \
  'font-family: ui-monospace, SFMono-Regular, Menlo, monospace'

# --- Ausgabe -----------------------------------------------------------------

printf '%s\n' "${LINES[@]}" > "$OUTPUT"
