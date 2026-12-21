#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "40a708d1db126995d6c8b4ae79110ef1c4f5aae1bfebc2f6ad2da792e3686e1f", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "python"}
# wait-for-text.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import os
import re
import shutil
import subprocess
import sys
import time


def usage():
    print("""Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help""")


def main():
    target = ""
    pattern = ""
    grep_fixed = False
    timeout = "15"
    interval = "0.5"
    lines = "1000"

    args = sys.argv[1:]
    i = 0
    while i < len(args):
        arg = args[i]
        if arg in ("-t", "--target"):
            target = args[i + 1] if i + 1 < len(args) else ""
            i += 2
        elif arg in ("-p", "--pattern"):
            pattern = args[i + 1] if i + 1 < len(args) else ""
            i += 2
        elif arg in ("-F", "--fixed"):
            grep_fixed = True
            i += 1
        elif arg in ("-T", "--timeout"):
            timeout = args[i + 1] if i + 1 < len(args) else ""
            i += 2
        elif arg in ("-i", "--interval"):
            interval = args[i + 1] if i + 1 < len(args) else ""
            i += 2
        elif arg in ("-l", "--lines"):
            lines = args[i + 1] if i + 1 < len(args) else ""
            i += 2
        elif arg in ("-h", "--help"):
            usage()
            return 0
        else:
            print(f"Unknown option: {arg}", file=sys.stderr)
            usage()
            return 1

    if not target or not pattern:
        print("target and pattern are required", file=sys.stderr)
        usage()
        return 1

    if re.fullmatch(r"[0-9]+", timeout) is None:
        print("timeout must be an integer number of seconds", file=sys.stderr)
        return 1

    if re.fullmatch(r"[0-9]+", lines) is None:
        print("lines must be an integer", file=sys.stderr)
        return 1

    tmux = shutil.which("tmux")
    if tmux is None:
        print("tmux not found in PATH", file=sys.stderr)
        return 1

    timeout_value = int(timeout)
    start_epoch = int(time.time())
    deadline = start_epoch + timeout_value

    expressions = []
    if not grep_fixed:
        try:
            expressions = [re.compile(part) for part in pattern.split("\n")]
        except re.error:
            # grep's diagnostics are redirected away; an invalid pattern never matches.
            expressions = None
    else:
        expressions = pattern.split("\n")

    while True:
        try:
            result = subprocess.run(
                [
                    tmux,
                    "capture-pane",
                    "-p",
                    "-J",
                    "-t",
                    target,
                    "-S",
                    f"-{lines}",
                ],
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                check=False,
            )
            pane_text = os.fsdecode(result.stdout).rstrip("\n")
        except OSError:
            pane_text = ""

        matched = False
        if expressions is not None:
            for line in pane_text.split("\n"):
                if grep_fixed:
                    if any(expr in line for expr in expressions):
                        matched = True
                        break
                elif any(expr.search(line) is not None for expr in expressions):
                    matched = True
                    break

        if matched:
            return 0

        now = int(time.time())
        if now >= deadline:
            print(
                f"Timed out after {timeout}s waiting for pattern: {pattern}",
                file=sys.stderr,
            )
            print(f"Last {lines} lines from {target}:", file=sys.stderr)
            print(pane_text, file=sys.stderr)
            return 1

        try:
            time.sleep(float(interval))
        except (ValueError, OverflowError):
            print(f"sleep: invalid time interval '{interval}'", file=sys.stderr)
            return 1


if __name__ == "__main__":
    sys.exit(main())
