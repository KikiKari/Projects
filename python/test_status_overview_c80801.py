#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "160e28f8d59ebd11c2ee4ffbf251662c95953633106f5683de428a848a5c247c", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "python"}
# test_status_overview.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""Python entry point for the status-overview test suite."""

from pathlib import Path
import shutil
import subprocess
import sys


def main() -> int:
    node = shutil.which("node")
    if node is None:
        print("Node.js is required to run the status-overview tests.", file=sys.stderr)
        return 127

    test_file = Path(__file__).with_suffix(".cjs")
    if not test_file.is_file():
        print(f"Status-overview test file not found: {test_file}", file=sys.stderr)
        return 2

    result = subprocess.run([node, "--test", str(test_file)], check=False)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
