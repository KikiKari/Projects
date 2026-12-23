#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "eecf30e9b65afdd9836f84fe45b8e86b72cfa6e0b2786c17d4be1b5835d8769c", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "python"}
# test_background_runtime.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

"""Run the original Node.js test suite from this Python entry point."""

from pathlib import Path
import shutil
import subprocess
import sys


def main() -> int:
    node = shutil.which("node")
    if node is None:
        print("Node.js is required to run the JavaScript service-worker tests.", file=sys.stderr)
        return 127

    source = Path(__file__).with_suffix(".cjs")
    if not source.is_file():
        print(f"Could not find the original test suite: {source}", file=sys.stderr)
        return 2

    return subprocess.run(
        [node, "--test", str(source)],
        cwd=source.parent,
        check=False,
    ).returncode


if __name__ == "__main__":
    raise SystemExit(main())
