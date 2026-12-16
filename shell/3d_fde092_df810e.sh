#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "a9c1804e139eae10183a6ff74876d1a1a5a132dab60dedd7be005d079dd6fa5f", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "shell"}
# 3d_fde092.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/3d_fde092.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Erzeugt 3d_fde092.css aus nachvollziehbaren Bausteinen.
# Aufruf: ./erzeuge_3d_fde092.sh <zieldatei>

if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <zieldatei>\n' "${0##*/}" >&2
  exit 2
fi

ziel=$1

# --- Bausteine der CSS-Erzeugung ---------------------------------------

einzug=""

# kommentar <text>  — gibt einen CSS-Kommentar in aktueller Einrueckung aus
kommentar() {
  printf '%s/* %s */\n' "$einzug" "$1"
}

# leerzeile — trennt Abschnitte
leerzeile() {
  printf '\n'
}

# rule <selektor> <deklaration>...  — ein Regelblock
rule() {
  local selektor=$1
  shift
  printf '%s%s{\n' "$einzug" "$selektor"
  local deklaration
  for deklaration in "$@"; do
    printf '%s  %s;\n' "$einzug" "$deklaration"
  done
  printf '%s}\n' "$einzug"
}

# media <abfrage> <funktion> [argumente...]  — Medienblock um eine Regelgruppe
media() {
  local abfrage=$1
  shift
  printf '%s@media %s{\n' "$einzug" "$abfrage"
  local vorher=$einzug
  einzug="${einzug}  "
  "$@"
  einzug=$vorher
  printf '%s}\n' "$einzug"
}

# --- Abschnitte des Dokuments ------------------------------------------

kopf() {
  kommentar 'abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}'
  kommentar '3d.html — portiert nach css'
  kommentar 'Quelle: html, Projects@secret-vault-public:public/3d.html'
  kommentar 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
}

farben_hell() {
  rule ':root' \
    '--bg:#fbfaf7' \
    '--panel:#fff' \
    '--line:#e6e3dc' \
    '--text:#16191d' \
    '--muted:#5f6773' \
    '--ac:#5b5bd6' \
    '--buehne:#0e1420' \
    '--buehne-line:#1d2739' \
    'color-scheme: light'
}

farben_dunkel() {
  rule ':root' \
    '--bg:#0f1115' \
    '--panel:#171a21' \
    '--line:#262b36' \
    '--text:#f2f4f8' \
    '--muted:#9aa3b2' \
    'color-scheme: dark'
}

farben() {
  farben_hell
  media '(prefers-color-scheme: dark)' farben_dunkel
}

grundlagen() {
  rule '*' 'box-sizing:border-box'
  rule 'body' \
    'margin:0' \
    'background:var(--bg)' \
    'color:var(--text)' \
    'font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
  rule '.wrap' 'max-width:1240px' 'margin:0 auto' 'padding:34px 22px 60px'
  rule '.technik' \
    'font-size:12px' \
    'font-weight:700' \
    'letter-spacing:.1em' \
    'text-transform:uppercase' \
    'color:var(--ac)' \
    'margin:0 0 10px'
  rule 'h1' \
    'font-size:clamp(30px,5vw,52px)' \
    'line-height:1.05' \
    'margin:0 0 14px' \
    'letter-spacing:-.03em'
  rule '.lede' \
    'font-size:16.5px' \
    'color:var(--muted)' \
    'max-width:62ch' \
    'margin:0 0 26px'
}

raster_schmal() {
  rule '.raster' 'grid-template-columns:1fr'
}

raster() {
  rule '.raster' \
    'display:grid' \
    'grid-template-columns:minmax(0,1fr) 288px' \
    'gap:18px' \
    'align-items:start'
  media '(max-width:880px)' raster_schmal
}

buehne() {
  rule '.buehne' \
    'position:relative' \
    'background:var(--buehne)' \
    'border-radius:14px' \
    'overflow:hidden' \
    'min-height:520px' \
    'aspect-ratio:16/11'
  rule '.buehne canvas' 'display:block' 'width:100%' 'height:100%'
  rule '.knoepfe' \
    'position:absolute' \
    'top:14px' \
    'right:14px' \
    'display:flex' \
    'gap:8px' \
    'z-index:2'
}

knoepfe() {
  rule 'button' \
    'font:inherit' \
    'font-size:14px' \
    'font-weight:650' \
    'padding:9px 14px' \
    'border-radius:9px' \
    'border:1px solid var(--line)' \
    'background:var(--panel)' \
    'color:var(--text)' \
    'cursor:pointer'
  rule 'button:hover' 'border-color:var(--ac)'
  rule 'button[aria-pressed="true"]' \
    'background:var(--ac)' \
    'border-color:var(--ac)' \
    'color:#fff'
}

karte() {
  rule '.karte' \
    'background:var(--panel)' \
    'border:1px solid var(--line)' \
    'border-radius:14px' \
    'padding:20px'
  rule '.karte h2' \
    'font-size:11px' \
    'font-weight:700' \
    'letter-spacing:.09em' \
    'text-transform:uppercase' \
    'color:var(--muted)' \
    'margin:0 0 12px'
  rule '.karte h3' \
    'font-size:23px' \
    'margin:0 0 4px' \
    'letter-spacing:-.02em'
  rule '.karte .sub' \
    'color:var(--muted)' \
    'margin:0 0 18px' \
    'font-size:14.5px'
  rule '.feld' \
    'border-top:1px solid var(--line)' \
    'padding:12px 0 0' \
    'margin:0 0 12px'
  rule '.feld dt' \
    'font-size:11px' \
    'font-weight:700' \
    'letter-spacing:.08em' \
    'text-transform:uppercase' \
    'color:var(--muted)' \
    'margin:0 0 3px'
  rule '.feld dd' 'margin:0' 'font-weight:650'
  rule '.blaettern' 'display:flex' 'gap:8px' 'margin-top:16px'
  rule '.blaettern button' \
    'flex:1' \
    'text-align:center' \
    'line-height:1.25' \
    'padding:11px 8px'
}

legende() {
  rule '.legende' \
    'display:flex' \
    'gap:22px' \
    'flex-wrap:wrap' \
    'margin:16px 0 0' \
    'font-size:13.5px' \
    'color:var(--muted)'
  rule '.legende span' \
    'display:inline-flex' \
    'align-items:center' \
    'gap:9px'
  rule '.strich' \
    'width:30px' \
    'height:0' \
    'border-top-width:3px' \
    'border-top-style:solid' \
    'display:inline-block'
}

fuss() {
  rule '.fuss' \
    'margin:14px 0 0' \
    'font-size:13px' \
    'color:var(--muted)' \
    'max-width:80ch'
  rule '.fehler' \
    'padding:40px' \
    'text-align:center' \
    'color:var(--muted)'
  rule 'a' 'color:var(--ac)'
}

# --- Dokument zusammensetzen und schreiben -----------------------------

{
  kopf
  leerzeile
  farben
  leerzeile
  grundlagen
  leerzeile
  raster
  leerzeile
  buehne
  leerzeile
  knoepfe
  leerzeile
  karte
  leerzeile
  legende
  leerzeile
  fuss
} > "$ziel"
