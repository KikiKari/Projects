#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "503606a87313ca943d03fe6659c9326f16355ac51625feb09dba5264b3834fdd", "source_sha256": "01865e120d0e52b50fea21a5f976ac63af413e6829f861a5d31d7898bd4dbaf4", "target_language": "perl6"}
# optimize-media.mjs — portiert nach perl6
# Quelle: javascript, Onboarding@main:scripts/optimize-media.mjs
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use v6;

# Verzeichnis relativ zum Skript: ../public/media/
my $directory = $*PROGRAM.parent.add('../public/media').resolve;

# Konverter ermitteln (ImageMagick 7: magick, ImageMagick 6: convert)
my $converter = do {
    my $found;
    for 'magick', 'convert' -> $cmd {
        my $ok = try {
            my $p = run $cmd, '-version', :out, :err;
            $p.exitcode == 0;
        } // False;
        if $ok {
            $found = $cmd;
            last;
        }
    }
    die "ImageMagick nicht gefunden." without $found;
    $found;
};

for $directory.dir.sort -> $entry {
    next unless $entry.extension eq 'png';
    my $source = $entry;
    my $stem = $entry.basename.subst(/\.png$/, '');
    my $webp = $directory.add("$stem.webp");
    my $avif = $directory.add("$stem.avif");

    my $p1 = run $converter, $source.Str, '-quality', '84', $webp.Str;
    die "WebP-Konvertierung fehlgeschlagen: $source" unless $p1.exitcode == 0;

    my $p2 = run $converter, $source.Str, '-quality', '58', $avif.Str;
    die "AVIF-Konvertierung fehlgeschlagen: $source" unless $p2.exitcode == 0;
}

say "WebP- und AVIF-Derivate erzeugt.";
