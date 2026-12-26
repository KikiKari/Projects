#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "f8918988c73a33c078642eaff7d16002dd826bfb65b5dc7e6e4c6c2b4e7eb787", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach shell
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# abstraction-provenance: {"artifact_sha256": "ebd093fbb7da410121cbefc139593753d154ac407d1d5eb57704e283ff297b7c", "source_sha256": "89cc1c433a72a4ffd514fc12f861fc72eb44881f8514ab4402988638a9b24ee2", "target_language": "c"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl — portiert nach c
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

main() {
    local begin_marker="/*HTML_CONTENT_BEGIN"
    local end_marker="HTML_CONTENT_END*/"
    local source_file
    local output_file
    local contents
    local file_size
    local bytes_read
    local begin
    local end
    local html_size

    if [[ $# -ne 1 ]]; then
        echo "Aufruf: $0 <Ausgabedatei>" >&2
        exit 1
    fi

    source_file="$0"
    output_file="$1"

    if [[ ! -r "$source_file" ]]; then
        echo "Fehler beim Lesen der Quelldatei $source_file" >&2
        exit 1
    fi

    file_size=$(wc -c < "$source_file")
    if [[ -z "$file_size" ]] || [[ "$file_size" -lt 0 ]]; then
        echo "Fehler beim Lesen der Quelldatei $source_file" >&2
        exit 1
    fi

    contents=$(cat "$source_file")

    begin=$(echo "$contents" | grep -n -F "$begin_marker" | head -n 1 | cut -d: -f1)
    if [[ -z "$begin" ]]; then
        echo "Fehler beim Lesen der Quelldatei $source_file" >&2
        exit 1
    fi

    # Extract content after begin marker
    begin=$((begin + 1))
    contents=$(tail -n +"$begin" "$source_file")

    # Remove the begin marker line itself
    contents="${contents#*$begin_marker}"

    end=$(echo "$contents" | grep -n -F "$end_marker" | head -n 1 | cut -d: -f1)
    if [[ -z "$end" ]]; then
        echo "Fehler beim Lesen der Quelldatei $source_file" >&2
        exit 1
    fi

    # Extract HTML content
    html_size=$((end - 1))
    if [[ "$html_size" -lt 0 ]]; then
        html_size=0
    fi

    head -n "$html_size" <<< "$contents" > "$output_file"
}

main "$@"
