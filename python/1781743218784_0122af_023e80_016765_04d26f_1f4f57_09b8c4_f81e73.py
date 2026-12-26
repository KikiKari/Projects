#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "e0b7650e8f6deeb782d8e7f1118c0101f1beb1b53b2ee489062c22e9d66681b0", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "python"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach python
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

import sys
import os

def main():
    # Prüfe Aufrufparameter
    if len(sys.argv) != 2:
        print("Aufruf: {} <Ausgabedatei>".format(sys.argv[0]), file=sys.stderr)
        sys.exit(1)

    output_path = sys.argv[1]

    # HTML-Inhalt aus den eingebetteten Datenzeilen lesen
    script_path = os.path.abspath(__file__)
    with open(script_path, 'r', encoding='utf-8') as source_file:
        source_text = source_file.read()

    html_lines = []
    in_html = False
    for line in source_text.split('\n'):
        if line == "#|__END_HTML__":
            break
        if in_html:
            html_lines.append(line[2:])
        elif line.startswith("#|<!DOCTYPE html>"):
            in_html = True
            html_lines.append(line[2:])

    html_content = '\n'.join(html_lines)

    # Versuche, die HTML-Datei zu schreiben
    try:
        with open(output_path, 'w', encoding='utf-8', newline='\n') as output_file:
            output_file.write(html_content)
    except Exception:
        print("Fehler beim Schreiben der Datei {}".format(output_path), file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
