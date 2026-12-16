#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "aefcd6b831e38a8a74f1b9b0db3ebc180957e5f346c504922bc649dfc769f512", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "shell"}
# 3d_f358b1.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# 3d_f358b1.css — portiert nach Bash 5.
# Das Skript baut das Stylesheet fuer 3d.html strukturiert auf
# (Provenance-Header, Farbschema, Regelwerk, Media-Queries) und
# schreibt das Ergebnis in die als Parameter uebergebene Datei.
set -euo pipefail

# ---------------------------------------------------------------
# Aufrufparameter
# ---------------------------------------------------------------
if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <Zieldatei>\n' "${0##*/}" >&2
  exit 2
fi
ziel=$1

# ---------------------------------------------------------------
# Farbschema
# ---------------------------------------------------------------
# Helles Schema (Standard)
bg='#fbfaf7'
panel='#fff'
linie='#e6e3dc'
text='#16191d'
muted='#5f6773'
akzent='#2481cc'
buehne='#0e1420'
buehne_linie='#1d2739'

# Dunkles Schema (prefers-color-scheme: dark)
bg_dunkel='#0f1115'
panel_dunkel='#171a21'
linie_dunkel='#262b36'
text_dunkel='#f2f4f8'
muted_dunkel='#9aa3b2'

# ---------------------------------------------------------------
# Ausgabepuffer und Hilfsfunktionen
# ---------------------------------------------------------------
css=''

# Haengt eine vollstaendige Zeile an den Puffer an.
zeile() {
  css+="$1"$'\n'
}

# Haengt eine Leerzeile an den Puffer an.
leerzeile() {
  css+=$'\n'
}

# Gibt eine CSS-Regel aus: Selektor, danach je eine eingerueckte
# Deklaration pro Argument, abschliessend die schliessende Klammer.
regel() {
  local selektor=$1
  shift
  zeile "${selektor}{"
  local deklaration
  for deklaration in "$@"; do
    zeile "  ${deklaration};"
  done
  zeile '}'
}

# ---------------------------------------------------------------
# Provenance-Header
# ---------------------------------------------------------------
provenance() {
  zeile '/* abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"} */'
  zeile '/* 3d.html — portiert nach css */'
  zeile '/* Quelle: html, Projects@Telegram-Monitor:public/3d.html */'
  zeile '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */'
}

# ---------------------------------------------------------------
# Wurzelblock und Farbschema-Umschaltung
# ---------------------------------------------------------------
wurzel_hell() {
  zeile ':root{'
  zeile "  --bg:${bg}; --panel:${panel}; --line:${linie}; --text:${text}; --muted:${muted};"
  zeile "  --ac:${akzent}; --buehne:${buehne}; --buehne-line:${buehne_linie};"
  zeile '  color-scheme: light;'
  zeile '}'
}

wurzel_dunkel() {
  zeile '@media (prefers-color-scheme: dark){'
  zeile "  :root{ --bg:${bg_dunkel}; --panel:${panel_dunkel}; --line:${linie_dunkel}; --text:${text_dunkel}; --muted:${muted_dunkel};"
  zeile '         color-scheme: dark; }'
  zeile '}'
}

# ---------------------------------------------------------------
# Media-Query fuer schmale Viewports
# ---------------------------------------------------------------
media_schmal() {
  zeile '@media (max-width:880px){ '
  zeile '  .raster{'
  zeile '    grid-template-columns:1fr;'
  zeile '  }'
  zeile '}'
}

# ---------------------------------------------------------------
# Dokument zusammensetzen
# ---------------------------------------------------------------
provenance
leerzeile

wurzel_hell
leerzeile
wurzel_dunkel
leerze
