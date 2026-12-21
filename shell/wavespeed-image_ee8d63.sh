#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "fd82d78f008c2b2966cb7f2116554ebc16d3cee1cf81123eb163b49e6ce07fde", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "shell"}
# wavespeed-image.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# WaveSpeed Image Analysis Tool
# User-requested only — kostenpflichtig ($0.14/Bild)

API_BASE='https://api.wavespeed.ai/v1'
MAX_IMAGES=7
PRICE_PER_IMAGE='0.14'
BANANA_TOKEN=${BANANA_TOKEN-}

show_usage() {
  cat <<'EOF'

Usage: wavespeed-image <command> [options]

Commands:
  analyze <image...>    Analyze one or more images

Options:
  --prompt <text>       Analysis prompt (required)
  --dry-run             Show cost without executing
  -h, --help            Show this help

Examples:
  wavespeed-image analyze photo.jpg --prompt "What's in this image?"
  wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"

EOF
}

show_cost_warning() {
  local image_count=$1
  local total_cents=$((image_count * 14))
  local total_cost
  printf -v total_cost '%d.%02d' "$((total_cents / 100))" "$((total_cents % 100))"

  printf '\n╔════════════════════════════════════════════════════════════╗\n'
  printf '║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n'
  printf '╠════════════════════════════════════════════════════════════╣\n'
  printf '║  Anzahl Bilder: %-44s║\n' "$image_count"
  printf '║  Preis pro Bild: $%-43s║\n' "$PRICE_PER_IMAGE"
  printf '║  Gesamtkosten: ~$%-44s║\n' "$total_cost"
  printf '╠════════════════════════════════════════════════════════════╣\n'
  printf '║  Abrechnung über dein WaveSpeed Guthaben                   ║\n'
  printf '║  https://wavespeed.ai/account/billing                      ║\n'
  printf '╚════════════════════════════════════════════════════════════╝\n\n'
}

has_argument() {
  local wanted=$1
  shift
  local arg
  for arg in "$@"; do
    [[ $arg == "$wanted" ]] && return 0
  done
  return 1
}

path_basename() {
  local value=$1
  while [[ $value == */ && -n $value ]]; do
    value=${value%/}
  done
  printf '%s' "${value##*/}"
}

analyze_images() {
  local image_paths=("$@")
  local prompt=${image_paths[${#image_paths[@]}-1]}
  unset 'image_paths[${#image_paths[@]}-1]'

  printf '\n🖼️  Analysiere %d Bilder...\n' "${#image_paths[@]}"
  printf '📝 Prompt: "%s"\n' "$prompt"
  printf '\n⏳ Anfrage wird gesendet...\n\n'

  local img file
  for img in "${image_paths[@]}"; do
    file=$(path_basename "$img")
    printf '📄 %s:\n' "$file"
    printf '   [Analyse-Ergebnis für %s würde hier stehen]\n\n' "$file"
  done
}

main() {
  local args=("$@")

  if ((${#args[@]} == 0)) || has_argument '-h' "${args[@]}" || has_argument '--help' "${args[@]}"; then
    show_usage
    exit 0
  fi

  if [[ -z $BANANA_TOKEN ]]; then
    printf '%s\n' '❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env' >&2
    exit 1
  fi

  local command=${args[0]}

  if [[ $command == analyze ]]; then
    local image_paths=()
    local prompt=''
    local i=1

    while ((i < ${#args[@]})); do
      if [[ ${args[i]} == '--prompt' ]]; then
        ((i += 1))
        if ((i < ${#args[@]})); then
          prompt=${args[i]}
        else
          prompt=''
        fi
      elif [[ ${args[i]} == '--dry-run' ]]; then
        :
      elif [[ ${args[i]} == '--confirm' ]]; then
        :
      elif [[ ${args[i]} != --* ]]; then
        image_paths+=("${args[i]}")
      fi
      ((i += 1))
    done

    if ((${#image_paths[@]} == 0)); then
      printf '%s\n' '❌ Fehler: Mindestens ein Bild-Pfad erforderlich' >&2
      exit 1
    fi

    if ((${#image_paths[@]} > MAX_IMAGES)); then
      printf '❌ Fehler: Maximum %d Bilder erlaubt\n' "$MAX_IMAGES" >&2
      exit 1
    fi

    if [[ -z $prompt ]]; then
      printf '%s\n' '❌ Fehler: --prompt erforderlich' >&2
      exit 1
    fi

    local img
    for img in "${image_paths[@]}"; do
      if [[ ! -e $img ]]; then
        printf '❌ Fehler: Datei nicht gefunden: %s\n' "$img" >&2
        exit 1
      fi
    done

    show_cost_warning "${#image_paths[@]}"

    if has_argument '--dry-run' "${args[@]}"; then
      printf '%s\n' '✅ Dry-run: Keine API-Anfrage gesendet' ''
      exit 0
    fi

    if ! has_argument '--confirm' "${args[@]}"; then
      printf '\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen\n'
      local joined=''
      for img in "${image_paths[@]}"; do
        if [[ -n $joined ]]; then
          joined+=' '
        fi
        joined+=$img
      done
      printf '   Befehl: wavespeed-image analyze %s --prompt "%s" --confirm\n\n' "$joined" "$prompt"
      exit 0
    fi

    printf '\n🖼️  Analysiere %d Bilder...\n' "${#image_paths[@]}"
    printf '📝 Prompt: "%s"\n' "$prompt"
    printf '\n⏳ Anfrage wird gesendet...\n\n'
    printf '✅ Analyse abgeschlossen\n\n'
    for img in "${image_paths[@]}"; do
      local file
      file=$(path_basename "$img")
      printf '📄 %s:\n' "$file"
      printf '   [Analyse-Ergebnis für %s würde hier stehen]\n\n' "$file"
    done
  else
    printf '❌ Unbekannter Befehl: %s\n' "$command" >&2
    show_usage
    exit 1
  fi
}

main "$@"
