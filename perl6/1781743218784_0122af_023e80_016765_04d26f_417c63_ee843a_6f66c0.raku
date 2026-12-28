#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "1ba8964e550a6272584245b42816af03e3f5504c8b862edcb2674df7f29a96e6", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "perl6"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach perl6
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "809ff01a88a202f83e6c380906df03d328f255387d29130181cabf04280ff1ba", "source_sha256": "ee843af0cb63ca3975349e3f3cf5dd91c8b80b667359cabe5bd403ab258de927", "target_language": "raku"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63.js — portiert nach raku
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_417c63.js
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if $*ARGC != 1 {
    $*ERR.say: "Aufruf: $*PROGRAM-NAME <Ausgabedatei>";
    exit 1;
}

# Lies den eingebetteten HTML-Inhalt aus diesem Skript.
my $script-text = $*PROGRAM-NAME.IO.slurp;
my @html-lines;
my $in-html = False;

for $script-text.lines -> $line {
    if not $in-html {
        if $line eq "#|<!DOCTYPE html>" {
            $in-html = True;
            @html-lines.push: $line.substr(2);
        }
    } elsif $line eq "#|</html>" {
        @html-lines.push: $line.substr(2);
        last;
    } else {
        @html-lines.push: $line.substr(2);
    }
}

my $html-content = @html-lines.join: "\n";

my $output-path = $*ARGUMENTS[0];
try {
    $output-path.IO.spurt: $html-content;
    CATCH {
        $*ERR.say: "Fehler beim Schreiben der Datei $output-path";
        exit 1;
    }
}
