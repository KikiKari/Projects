#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "b8b889833ac3457637ad8248ab021f45bf16b1083d7fb623bd73124c23c3f226", "source_sha256": "bc7e0f30ac714c1f6793eb96672997e7a14c287776bdb37fe2b971a4e03ab515", "target_language": "perl6"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c — portiert nach perl6
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

use v6.c;

sub MAIN(Str $output-file where *.IO.path) {
    my $source-path = $*PROGRAM-NAME;

    my $source = $source-path.IO.open(:r, :bin);
    if $source.closed {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    my $source-size = $source.tell;
    $source.seek(0, SeekFromBeginning);
    if $source.tell != 0 {
        $source.close;
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    my $source-text = $source.read($source-size).decode('UTF-8');
    $source.close;
    if $source-text.chars != $source-size {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    my $begin-marker = "/*HTML_PAYLOAD_BEGIN\n";
    my $end-marker = "\nHTML_PAYLOAD_END*/";

    my $begin = $source-text.index($begin-marker);
    if $begin === Nil {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }
    $begin += $begin-marker.chars;

    my $end = $source-text.index($end-marker, :from($begin));
    if $end === Nil {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    my $html-size = $end - $begin;
    my $html-content = $source-text.substr($begin, $html-size);

    my $output = $output-file.IO.open(:w, :bin);
    if $output.closed {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    my $bytes-written = $output.write($html-content.encode('UTF-8'));
    $output.close;

    if $bytes-written != $html-size {
        note "Fehler beim Schreiben der Datei {$output-file}";
        exit 1;
    }

    exit 0;
}
