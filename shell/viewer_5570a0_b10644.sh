#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "d464fe1daf35978e12beb83f2a53f15b96e9cbb9ecf4c559094dfc0ba358f905", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "shell"}
# viewer_5570a0.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# viewer.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:public/viewer.html
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

readonly PROG="${0##*/}"

usage() {
  printf 'Aufruf: %s [AUSGABEDATEI]\n' "$PROG" >&2
  printf 'Erzeugt das Stylesheet viewer_5570a0.css (Standard: ./viewer_5570a0.css).\n' >&2
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  --) shift ;;
esac

out="${1:-viewer_5570a0.css}"

# --- Farbpalette -----------------------------------------------------------
# Dunkles Schema (Standard)
BG='#0f1115'; CARD='#171a21'; LINE='#262b36'; TEXT='#f2f4f8'; MUTED='#9aa3b2'
TT='#fe2c55'; OK='#22c55e'; WARN='#f59e0b'
# Helles Schema
L_BG='#f6f7f9'; L_CARD='#fff'; L_LINE='#e3e6ea'; L_TEXT='#16191d'; L_MUTED='#6b7280'

# Aktuelle Einrueckungstiefe fuer verschachtelte Bloecke (@media)
indent=''

# Gibt eine Regel aus, jede Deklaration auf einer eigenen Zeile.
rule() {
  local selector="$1"; shift
  printf '%s%s{\n' "$indent" "$selector"
  local decl
  for decl in "$@"; do
    printf '%s  %s;\n' "$indent" "$decl"
  done
  printf '%s}\n' "$indent"
}

# Gibt eine Regel aus, deren Deklarationen in einer Zeile stehen.
rule_inline() {
  local selector="$1"; shift
  local IFS=';'
  printf '%s%s{%s}\n' "$indent" "$selector" "$*"
}

# Umschliesst einen Block mit einer @media-Abfrage und vertieft die Einrueckung.
media() {
  local query="$1"; shift
  local prev="$indent"
  printf '%s@media %s{\n' "$prev" "$query"
  indent="$prev  "
  "$@"
  indent="$prev"
  printf '%s}\n' "$prev"
}

# --- Bausteine -------------------------------------------------------------

root_dark() {
  rule ':root' \
    "--bg:$BG" "--card:$CARD" "--line:$LINE" "--text:$TEXT" "--muted:$MUTED" \
    "--tt:$TT" "--ok:$OK" "--warn:$WARN" \
    'color-scheme: dark'
}

root_light() {
  rule ':root' \
    "--bg:$L_BG" "--card:$L_CARD" "--line:$L_LINE" "--text:$L_TEXT" "--muted:$L_MUTED"
}

grid_narrow() {
  rule '.grid' 'grid-template-columns:1fr'
}

keyframes_pulse() {
  printf '%s@keyframes pulse{\n' "$indent"
  printf '%s  0%%,100%%{opacity:1}\n' "$indent"
  printf '%s  50%%{opacity:.25}\n' "$indent"
  printf '%s}\n' "$indent"
}

# --- Dokument erzeugen -----------------------------------------------------

{
  printf '/* abstraction-provenance: {"artifact_sha256": "c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "css"} */\n'
  printf '/* viewer.html — portiert nach css */\n'
  printf '/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */\n'
  printf '/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n'
  printf '\n'

  root_dark
  media '(prefers-color-scheme: light)' root_light
  printf '\n'

  rule_inline '*' 'box-sizing:border-box'

  rule 'body' \
    'margin:0' 'background:var(--bg)' 'color:var(--text)' \
    'font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'

  rule '.wrap' 'max-width:1180px' 'margin:0 auto' 'padding:16px'

  rule 'header' \
    'display:flex' 'gap:12px' 'align-items:center' 'flex-wrap:wrap' 'margin-bottom:12px'

  rule 'h1' 'font-size:17px' 'margin:0' 'font-weight:650'

  rule '.badge' \
    'display:inline-flex' 'align-items:center' 'gap:6px' 'font-size:11.5px' 'font-weight:700' \
    'padding:3px 10px' 'border-radius:99px' 'background:#2a2f3a' 'color:var(--muted)'

  rule '.badge.live' 'background:var(--tt)' 'color:#fff'
  rule '.badge .dot' 'width:6px' 'height:6px' 'border-radius:50%' 'background:currentColor'
  rule '.badge.live .dot' 'animation:pulse 1.6s infinite'

  keyframes_pulse

  rule 'input,select,button' \
    'font:inherit' 'border-radius:8px' 'border:1px solid var(--line)' \
    'background:var(--card)' 'color:var(--text)' 'padding:9px 12px'

  rule 'input' 'min-width:220px'
  rule 'button' 'cursor:pointer' 'font-weight:600'
  rule 'button.primary' 'background:var(--tt)' 'border-color:var(--tt)' 'color:#fff'

  rule '.row' \
    'display:flex' 'gap:8px' 'flex-wrap:wrap' 'align-items:center' 'margin-bottom:10px'

  rule '.grid' \
    'display:grid' 'grid-template-columns:minmax(0,2fr) minmax(280px,1fr)' 'gap:14px'

  media '(max-width:900px)' grid_narrow

  rule '.card' \
    'background:var(--card)' 'border:1px solid var(--line)' 'border-radius:12px' 'padding:14px'

  rule '.player' \
    'position:relative' 'width:100%' 'aspect-ratio:9/16' 'max-height:80vh' 'background:#000' \
    'border-radius:12px' 'overflow:hidden' 'border:1px solid var(--line)'

  rule '.player iframe' \
    'position:absolute' 'inset:0' 'width:100%' 'height:100%' 'border:0'

  rule '.ph' \
    'position:absolute' 'inset:0' 'display:flex' 'flex-direction:column' 'gap:10px' \
    'align-items:center' 'justify-content:center' 'color:var(--muted)' \
    'text-align:center' 'padding:26px'

  rule 'h2' \
    'font-size:11.5px' 'text-transform:uppercase' 'letter-spacing:.05em' 'color:var(--muted)' \
    'margin:0 0 8px' 'font-weight:650'

  rule '.meta' 'color:var(--muted)' 'font-size:13px'
  rule '.strong' 'color:var(--text)' 'font-weight:600'

  rule '.stream' \
    'display:flex' 'gap:10px' 'padding:6px 0' 'border-bottom:1px solid var(--line)' 'font-size:13px'

  rule '.stream:last-child' 'border-bottom:0'

  rule '.stream .when' \
    'color:var(--muted)' 'white-space:nowrap' 'font-variant-numeric:tabular-nums'

  rule '.stream .t' \
    'flex:1' 'min-width:0' 'overflow:hidden' 'text-overflow:ellipsis' 'white-space:nowrap'

  rule '.stream.now' 'color:var(--tt)' 'font-weight:650'

  rule '.hint' \
    'font-size:12.5px' 'color:var(--muted)' 'line-height:1.45' 'margin-top:10px'

  rule 'a' 'color:var(--tt)'
  rule 'a:hover' 'text-decoration:underline'

  rule 'code' \
    'background:rgba(127,127,127,.15)' 'padding:1px 5px' 'border-radius:4px' 'font-size:12.5px' \
    'font-family:ui-monospace,SFMono-Regular,Menlo,monospace'
} > "$out"

printf '%s: %s geschrieben\n' "$PROG" "$out" >&2
