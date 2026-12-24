#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "7dffae93d589b3b92a58e301cd49a3cdfb41ea0213945ee27ea847057866dd4c", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "shell"}
# index-erFv57XC.css — portiert nach shell
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

if (($# < 1 || $# > 2)); then
  printf 'Verwendung: %s AUSGABEDATEI [QUELLDATEI]\n' "$0" >&2
  exit 2
fi

output=$1
source=${2:-index-erFv57XC.css}

if [[ ! -r $source ]]; then
  printf 'CSS-Quelldatei ist nicht lesbar: %s\n' "$source" >&2
  exit 1
fi

temporary=$(mktemp "${output}.tmp.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT

awk '
function indentation(level,    i) {
  for (i = 0; i < level; i++) {
    printf "  "
  }
}

function flush_pending(    text) {
  text = pending
  sub(/^[[:space:]]+/, "", text)
  sub(/[[:space:]]+$/, "", text)
  pending = ""
  return text
}

{
  line = $0
  for (i = 1; i <= length(line); i++) {
    char = substr(line, i, 1)

    if (quote != "") {
      pending = pending char
      if (escaped) {
        escaped = 0
      } else if (char == "\\") {
        escaped = 1
      } else if (char == quote) {
        quote = ""
      }
      continue
    }

    if (char == "\"" || char == "\047") {
      quote = char
      pending = pending char
    } else if (char == "{") {
      text = flush_pending()
      indentation(depth)
      printf "%s {\n", text
      depth++
    } else if (char == ";") {
      text = flush_pending()
      indentation(depth)
      printf "%s;\n", text
    } else if (char == "}") {
      text = flush_pending()
      if (text != "") {
        indentation(depth)
        printf "%s\n", text
      }
      if (depth > 0) {
        depth--
      }
      indentation(depth)
      printf "}\n"
    } else {
      pending = pending char
    }
  }
  pending = pending "\n"
}

END {
  text = flush_pending()
  if (text != "") {
    indentation(depth)
    printf "%s\n", text
  }
}
' "$source" > "$temporary"

mv -- "$temporary" "$output"
trap - EXIT
