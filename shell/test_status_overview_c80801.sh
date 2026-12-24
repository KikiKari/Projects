#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "6209352973092528b7f28e4dc2b8091fa501873eaa9e945b1ff0c65da385fe1c", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "shell"}
# test_status_overview.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
test_file="${script_dir}/test_status_overview.cjs"

if [[ ! -f "$test_file" ]]; then
  printf 'Testdatei nicht gefunden: %s\n' "$test_file" >&2
  exit 1
fi

exec node --test "$test_file"
