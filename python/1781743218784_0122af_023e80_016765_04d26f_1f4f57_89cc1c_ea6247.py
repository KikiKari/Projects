#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "d07632bf30b5bc4182aeb391ac26d143b913c6f07c3784f4c794284a29b5c1f3", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "python"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach python
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

import sys

def main():
    begin_marker = b"/*HTML_CONTENT_BEGIN\n"
    end_marker = b"HTML_CONTENT_END*/"

    if len(sys.argv) != 2:
        sys.stderr.write(f"Aufruf: {sys.argv[0]} <Ausgabedatei>\n")
        return 1

    try:
        with open(__file__, "rb") as source:
            contents = source.read()
    except OSError:
        sys.stderr.write(f"Fehler beim Lesen der Quelldatei {__file__}\n")
        return 1

    begin = contents.find(begin_marker)
    if begin == -1:
        sys.stderr.write(f"Fehler beim Lesen der Quelldatei {__file__}\n")
        return 1
    begin += len(begin_marker)

    end = contents.find(end_marker, begin)
    if end == -1:
        sys.stderr.write(f"Fehler beim Lesen der Quelldatei {__file__}\n")
        return 1

    html = contents[begin:end]

    try:
        output = open(sys.argv[1], "wb")
    except OSError as e:
        sys.stderr.write(f"Fehler beim Schreiben der Datei {sys.argv[1]}: {e.strerror}\n")
        return 1

    try:
        written = output.write(html)
        if written != len(html):
            raise OSError("short write")
        output.close()
    except OSError:
        sys.stderr.write(f"Fehler beim Schreiben der Datei {sys.argv[1]}\n")
        try:
            output.close()
        except OSError:
            pass
        return 1

    return 0

if __name__ == "__main__":
    sys.exit(main())
