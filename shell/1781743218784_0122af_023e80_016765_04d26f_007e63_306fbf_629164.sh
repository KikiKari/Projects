#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "27441496fda88a22e9cbfe2540b457faaea9e09936fc585daa0a9024f717ccc2", "source_sha256": "f4b6fe99a0d9c29fe972722d90e08bbd423325863d3a912c356f7f6d2a4488fb", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.js — portiert nach shell
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# abstraction-provenance: {"artifact_sha256": "38c6a9565e2cf63a5984eeced4fd7379b60e1699c3c95610c3abe8d90383eaed", "source_sha256": "6291642fa3035b3d74b397123e7fc690f15704c934b6e8dc5b0fb718db7ed22a", "target_language": "bash"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf.sh — portiert nach bash
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf.sh
# Erzeugt: 2026-11-29 durch ABSTRACTIONS_MANAGER.py

# Prüfe Anzahl Argumente
if [ "$#" -ne 1 ]; then
    echo "Aufruf: $0 <Ausgabedatei>" >&2
    exit 1
fi

output_path="$1"
output_dir="$(dirname -- "$output_path")"

# Stelle sicher, dass das Ausgabeverzeich
