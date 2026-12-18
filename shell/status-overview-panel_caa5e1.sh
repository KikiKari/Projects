#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "f00020083b22da39d8aa46b2d2835f11a97ab08f565ee61fd824f8f27a84b909", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "shell"}
# status-overview-panel.css — portiert nach shell
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <ausgabedatei>\n' "${0##*/}" >&2
  exit 64
fi

ziel="$1"

# Gibt eine CSS-Regel in einer Zeile aus: Selektor, Deklarationen, schliessende Klammer.
regel() {
  local selektor="$1"
  shift
  local deklaration
  printf '%s {' "$selektor"
  for deklaration in "$@"; do
    printf ' %s;' "$deklaration"
  done
  printf ' }\n'
}

leerzeile() {
  printf '\n'
}

{
  regel '.overview-row' \
    'display:grid' \
    'grid-template-columns:24px minmax(0,1fr) 11px 22px auto' \
    'gap:7px' \
    'align-items:center' \
    'margin:6px 0'

  regel '.overview-row input' \
    'min-width:0' \
    'width:100%'

  regel '.overview-state' \
    'width:11px' \
    'height:11px' \
    'border-radius:50%' \
    'background:#888'

  regel '.overview-state.online' \
    'background:var(--good)' \
    'box-shadow:0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)'

  regel '.overview-state.offline' \
    'background:var(--bad)' \
    'box-shadow:0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)'

  regel '.overview-state.checking' \
    'background:var(--warn)'

  regel '.overview-state.error' \
    'background:#e6c200'

  regel '.overview-count' \
    'font-size:11px' \
    'text-align:center' \
    'font-variant-numeric:tabular-nums'

  regel '.overview-actions' \
    'display:grid' \
    'grid-template-columns:44px repeat(2,minmax(0,1fr))' \
    'gap:6px' \
    'align-items:stretch'

  regel '.overview-actions button' \
    'min-width:0' \
    'padding:8px 2px' \
    'font-size:11px' \
    'white-space:nowrap'

  leerzeile

  regel '#overview-rows' \
    'display:flex' \
    'flex-direction:column'

  regel '.monitor-settings > label:not(.option-row)' \
    'display:block' \
    'margin:12px 0'

  regel '.monitor-settings .option-row input' \
    'appearance:auto' \
    'width:13px' \
    'height:13px' \
    'min-width:13px' \
    'background:none'

  regel '.overview-link' \
    'padding:8px 0' \
    'border-bottom:1px solid #bbb' \
    'overflow-wrap:anywhere'

  regel '.overview-link p' \
    'margin:4px 0'

  leerzeile

  regel '.overview-row .overview-retry' \
    'width:24px' \
    'min-width:24px' \
    'height:26px' \
    'min-height:26px' \
    'padding:0' \
    'background-image:var(--icon-reset)' \
    'background-size:20px' \
    'background-position:center' \
    'background-repeat:no-repeat'

  leerzeile

  regel '.top-setting input' \
    'appearance:auto' \
    '-webkit-appearance:checkbox' \
    'width:13px' \
    'height:13px' \
    'min-width:13px' \
    'background:none'

  leerzeile

  regel '.overview-visually-hidden' \
    'position:absolute' \
    'width:1px' \
    'height:1px' \
    'padding:0' \
    'margin:-1px' \
    'overflow:hidden' \
    'clip:rect(0,0,0,0)' \
    'white-space:nowrap' \
    'border:0'

  regel '.overview-row[hidden]' \
    'display:none'
} > "$ziel"
