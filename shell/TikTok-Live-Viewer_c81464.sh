#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "4d3623c3702fe6d6877b883e00722851c832e24cc01cc3a1d726224b11f43fdb", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "shell"}
# TikTok-Live-Viewer.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# TikTok-Live-Viewer.css — Erzeuger
# Quelle: css, Projects@Telegram-Monitor:TikTok-Live-Viewer.css
# Baut das Stylesheet Block fuer Block auf und schreibt es in eine Datei.

if [ "$#" -ne 1 ]; then
  printf 'Aufruf: %s <ausgabedatei>\n' "${0##*/}" >&2
  exit 2
fi

ziel=$1

declare -a zeilen=()
indent=0

pad() { printf '%*s' "$1" ''; }
emit() { zeilen+=("$1"); }
leer() { zeilen+=(""); }
kommentar() { emit "/* $1 */"; }

# Oeffnet einen Block (Regel oder At-Rule) und vertieft die Einrueckung.
block_auf() {
  emit "$(pad "$indent")$1 {"
  indent=$((indent + 2))
}

# Schliesst den aktuellen Block und hebt die Einrueckung wieder auf.
block_zu() {
  indent=$((indent - 2))
  emit "$(pad "$indent")}"
}

# Eine Deklaration innerhalb des aktuellen Blocks.
dekl() {
  emit "$(pad "$indent")$1: $2;"
}

kommentar 'abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}'
kommentar 'TikTok-Live-Viewer.html — portiert nach css'
kommentar 'Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html'
kommentar 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
leer

block_auf ':root'
dekl '--bg' '#0f1115'
dekl '--card' '#171a21'
dekl '--line' '#262b36'
dekl '--text' '#f2f4f8'
dekl '--muted' '#9aa3b2'
dekl '--tt' '#fe2c55'
dekl '--ok' '#22c55e'
dekl '--warn' '#f59e0b'
dekl 'color-scheme' 'dark'
block_zu
leer

block_auf '@media (prefers-color-scheme: light)'
block_auf ':root'
dekl '--bg' '#f6f7f9'
dekl '--card' '#fff'
dekl '--line' '#e3e6ea'
dekl '--text' '#16191d'
dekl '--muted' '#6b7280'
block_zu
block_zu
leer

block_auf '*'
dekl 'box-sizing' 'border-box'
block_zu
leer

block_auf 'body'
dekl 'margin' '0'
dekl 'background' 'var(--bg)'
dekl 'color' 'var(--text)'
dekl 'font' '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
block_zu
leer

block_auf '.wrap'
dekl 'max-width' '1180px'
dekl 'margin' '0 auto'
dekl 'padding' '16px'
block_zu
leer

block_auf 'header'
dekl 'display' 'flex'
dekl 'gap' '12px'
dekl 'align-items' 'center'
dekl 'flex-wrap' 'wrap'
dekl 'margin-bottom' '12px'
block_zu
leer

block_auf 'h1'
dekl 'font-size' '17px'
dekl 'margin' '0'
dekl 'font-weight' '650'
block_zu
leer

block_auf '.badge'
dekl 'display' 'inline-flex'
dekl 'align-items' 'center'
dekl 'gap' '6px'
dekl 'font-size' '11.5px'
dekl 'font-weight' '700'
dekl 'padding' '3px 10px'
dekl 'border-radius' '99px'
dekl 'background' '#2a2f3a'
dekl 'color' 'var(--muted)'
block_zu
leer

block_auf '.badge.live'
dekl 'background' 'var(--tt)'
dekl 'color' '#fff'
block_zu
leer

block_auf '.badge .dot'
dekl 'width' '6px'
dekl 'height' '6px'
dekl 'border-radius' '50%'
dekl 'background' 'currentColor'
block_zu
leer

block_auf '.badge.live .dot'
dekl 'animation' 'pulse 1.6s infinite'
block_zu
leer

block_auf '@keyframes pulse'
block_auf '0%, 100%'
dekl 'opacity' '1'
block_zu
block_auf '50%'
dekl 'opacity' '.25'
block_zu
block_zu
leer

block_auf 'input, select, button'
dekl 'font' 'inherit'
dekl 'border-radius' '8px'
dekl 'border' '1px solid var(--line)'
dekl 'background' 'var(--card)'
dekl 'color' 'var(--text)'
dekl 'padding' '9px 12px'
block_zu
leer

block_auf 'input'
dekl 'min-width' '220px'
block_zu
leer

block_auf 'button'
dekl 'cursor' 'pointer'
dekl 'font-weight' '600'
block_zu
leer

block_auf 'button.primary'
dekl 'background' 'var(--tt)'
dekl 'border-color' 'var(--tt)'
dekl 'color' '#fff'
block_zu
leer

block_auf '.row'
dekl 'display' 'flex'
dekl 'gap' '8px'
dekl 'flex-wrap' 'wrap'
dekl 'align-items' 'center'
dekl 'margin-bottom' '10px'
block_zu
leer

block_auf '.grid'
dekl 'display' 'grid'
dekl 'grid-template-columns' 'minmax(0, 2fr) minmax(280px, 1fr)'
dekl 'gap' '14px'
block_zu
leer

block_auf '@media (max-width: 900px)'
block_auf '.grid'
dekl 'grid-template-columns' '1fr'
block_zu
block_zu
leer

block_auf '.card'
dekl 'background' 'var(--card)'
dekl 'border' '1px solid var(--line)'
dekl 'border-radius' '12px'
dekl 'padding' '14px'
block_zu
leer

block_auf '.player'
dekl 'position' 'relative'
dekl 'width' '100%'
dekl 'aspect-ratio' '9/16'
dekl 'max-height' '80vh'
dekl 'background' '#000'
dekl 'border-radius' '12px'
dekl 'overflow' 'hidden'
dekl 'border' '1px solid var(--line)'
block_zu
leer

block_auf '.player iframe'
dekl 'position' 'absolute'
dekl 'inset' '0'
dekl 'width' '100%'
dekl 'height' '100%'
dekl 'border' '0'
block_zu
leer

block_auf '.ph'
dekl 'position' 'absolute'
dekl 'inset' '0'
dekl 'display' 'flex'
dekl 'flex-direction' 'column'
dekl 'gap' '10px'
dekl 'align-items' 'center'
dekl 'justify-content' 'center'
dekl 'color' 'var(--muted)'
dekl 'text-align' 'center'
dekl 'padding' '26px'
block_zu
leer

block_auf 'h2'
dekl 'font-size' '11.5px'
dekl 'text-transform' 'uppercase'
dekl 'letter-spacing' '.05em'
dekl 'color' 'var(--muted)'
dekl 'margin' '0 0 8px'
dekl 'font-weight' '650'
block_zu
leer

block_auf '.meta'
dekl 'color' 'var(--muted)'
dekl 'font-size' '13px'
block_zu
leer

block_auf '.strong'
dekl 'color' 'var(--text)'
dekl 'font-weight' '600'
block_zu
leer

block_auf '.stream'
dekl 'display' 'flex'
dekl 'gap' '10px'
dekl 'padding' '6px 0'
dekl 'border-bottom' '1px solid var(--line)'
dekl 'font-size' '13px'
block_zu
leer

block_auf '.stream:last-child'
dekl 'border-bottom' '0'
block_zu
leer

block_auf '.stream .when'
dekl 'color' 'var(--muted)'
dekl 'white-space' 'nowrap'
dekl 'font-variant-numeric' 'tabular-nums'
block_zu
leer

block_auf '.stream .t'
dekl 'flex' '1'
dekl 'min-width' '0'
dekl 'overflow' 'hidden'
dekl 'text-overflow' 'ellipsis'
dekl 'white-space' 'nowrap'
block_zu
leer

block_auf '.stream.now'
dekl 'color' 'var(--tt)'
dekl 'font-weight' '650'
block_zu
leer

block_auf '.hint'
dekl 'font-size' '12.5px'
dekl 'color' 'var(--muted)'
dekl 'line-height' '1.45'
dekl 'margin-top' '10px'
block_zu
leer

block_auf 'a'
dekl 'color' 'var(--tt)'
block_zu
leer

block_auf 'a:hover'
dekl 'text-decoration' 'underline'
block_zu
leer

block_auf 'code'
dekl 'background' 'rgba(127, 127, 127, .15)'
dekl 'padding' '1px 5px'
dekl 'border-radius' '4px'
dekl 'font-size' '12.5px'
dekl 'font-family' 'ui-monospace, SFMono-Regular, Menlo, monospace'
block_zu

printf '%s\n' "${zeilen[@]}" >"$ziel"
