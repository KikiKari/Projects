#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "7e70c295963131906aa9bd6c77988b1c64232e7cf5d308087921a76724162ada", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "shell"}
# tiktok-common.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Reuse the basic skill's normalization, load, selector, URL, and result
# contract so both extractors classify identical inputs consistently.
set -euo pipefail

# Resolve this script's directory so the relative path works regardless of
# the current working directory.
_tiktok_common_self="${BASH_SOURCE[0]}"
_tiktok_common_dir="$(cd -- "$(dirname -- "${_tiktok_common_self}")" >/dev/null 2>&1 && pwd)"
_tiktok_common_base="${_tiktok_common_dir}/../../tiktok-live/scripts/tiktok-common"

# Node's require() resolves missing extensions; mirror that by trying .sh,
# .bash, and the extensionless name.
_tiktok_common_lib=""
for _tiktok_common_candidate in \
    "${_tiktok_common_base}.sh" \
    "${_tiktok_common_base}.bash" \
    "${_tiktok_common_base}"
do
    if [[ -f "${_tiktok_common_candidate}" ]]; then
        _tiktok_common_lib="${_tiktok_common_candidate}"
        break
    fi
done

if [[ -z "${_tiktok_common_lib}" ]]; then
    printf 'tiktok-common: library not found: %s\n' "${_tiktok_common_base}" >&2
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
        return 1
    fi
    exit 1
fi

# shellcheck source=/dev/null
source "${_tiktok_common_lib}"

unset _tiktok_common_self _tiktok_common_dir _tiktok_common_base \
      _tiktok_common_lib _tiktok_common_candidate
