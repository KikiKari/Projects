#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "5d31790ffb5755f30bd3e32a119c52604c23690e14f8d7764c4cfb9f7ab97360", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "shell"}
# visual-qa.mjs — portiert nach shell
# Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail
#
# Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
# bei mehreren Auflösungen und legt Screenshots ab, damit Claude das Ergebnis
# SELBST betrachten kann, bevor es weiterverwendet wird.
#
# Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietären
# Codecs (H.264/AAC) → Videos bleiben schwarz. Google Chrome Stable
# dekodiert die MP4-Hero-Videos korrekt. Deshalb fährt dieses Skript die
# Browser direkt über ihre Headless-CLI statt über den Playwright-Node-Bundle.
#
# Nutzung:
#   xvfb-run -a scripts/visual-qa.sh [URL] [--engines chrome,firefox,webkit]
#     [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]
#
# Auflösungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
#              Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).

# ---------------------------------------------------------------- Konstanten

CHROME_PATHS=(/usr/bin/google-chrome-stable /usr/bin/google-chrome)
FIREFOX_PATHS=(/usr/bin/firefox /usr/bin/firefox-esr /usr/bin/nightly)
WEBKIT_PATHS=(/usr/bin/wkhtmltoimage /usr/local/bin/wkhtmltoimage)

RESOLUTIONS=(
  "desktop-1920 1920 1080"
  "desktop-1366 1366 768"
  "laptop-1440  1440 900"
  "tablet-1024  1024 768"
  "mobile-390   390  844"
)

# ---------------------------------------------------------------- Hilfsfunktionen

# Wert eines Flags "--name wert" liefern (wert darf nicht mit "--" beginnen),
# sonst Default — analog zur flag()-Hilfsfunktion des Originals.
get_flag() {
  local name="$1" def="$2" i next
  for ((i = 0; i < ${#ARGS[@]}; i++)); do
    if [[ "${ARGS[i]}" == "--${name}" ]]; then
      next="${ARGS[i + 1]:-}"
      if [[ -n "$next" && "$next" != --* ]]; then
        printf '%s' "$next"
        return
      fi
    fi
  done
  printf '%s' "$def"
}

# Existiert das Flag "--name"? (analog has())
has_flag() {
  local a
  for a in "${ARGS[@]}"; do
    [[ "$a" == "--$1" ]] && return 0
  done
  return 1
}

# Erstes vorhandenes Binary aus einer Liste finden (Original:
# CHROME_PATHS.find(...) — das erste nutzbare executablePath).
first_existing() {
  local p
  for p in "$@"; do
    if [[ -x "$p" ]]; then
      printf '%s' "$p"
      return 0
    fi
  done
  return 1
}

# ---------------------------------------------------------------- Argumente

ARGS=("$@")
POSITIONAL=()
for a in "${ARGS[@]}"; do
  [[ "$a" == --* ]] || POSITIONAL+=("$a")
done

URL="${POSITIONAL[0]:-http://localhost:3000}"
OUT="$(get_flag out /tmp/visual-qa)"
WAIT="$(get_flag wait 3500)"
CLICK="$(get_flag click "")"
FULL=0
has_flag full && FULL=1

# Proxy: HTTPS_PROXY bzw. https_proxy (Klein-/Großschreibung wie im Original)
PROXY="${HTTPS_PROXY:-${https_proxy:-}}"

# Engine-Liste: Komma-separiert, Whitespace getrimmt
ENGINES=()
IFS=',' read -r -a _raw_engines <<< "$(printf '%s' "$(get_flag engines chrome)" | tr -s '[:space:]' ' ')"
for _e in "${_raw_engines[@]}"; do
  _e="${_e#"${_e%%[![:space:]]*}"}"
  _e="${_e%"${_e##*[![:space:]]}"}"
  ENGINES+=("$_e")
done

# ---------------------------------------------------------------- Browser-Steuerung

# Chrome Stable headless: dekodiert H.264/AAC → Hero-Videos werden sichtbar.
# --virtual-time-budget  ≙ page.waitForTimeout(WAIT)
# --window-size           ≙
