#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "b448da55e59059a4299ec2fdcc6e06ae43bcaa2d224cb56b20b3aee952b1bfb8", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "perl5"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach perl5
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if (scalar(@ARGV) != 1) {
    print STDERR "Aufruf: $0 <Ausgabedatei>\n";
    exit 1;
}

my $outputPath = $ARGV[0];

# HTML-Inhalt aus den eingebetteten Datenzeilen lesen
my $scriptPath = $0;
open(my $sourceFile, '<:encoding(UTF-8)', $scriptPath) or die "Kann Skript nicht öffnen: $!";
my $sourceText = do { local $/; <$sourceFile> };
close($sourceFile);

my @htmlLines;
my $inHtml = 0;

for my $line (split(/\n/, $sourceText)) {
    if ($line eq '#|__END_HTML__') {
        last;
    }
    if ($inHtml) {
        push @htmlLines, substr($line, 2);
    } elsif ($line =~ /^#\|<!DOCTYPE html>/) {
        $inHtml = 1;
        push @htmlLines, substr($line, 2);
    }
}

my $htmlContent = join("\n", @htmlLines);

# Versuche, die HTML-Datei zu schreiben
eval {
    open(my $outputFile, '>:encoding(UTF-8)', $outputPath) or die "Kann Ausgabedatei nicht öffnen: $!";
    print {$outputFile} $htmlContent;
    close($outputFile);
};
if ($@) {
    print STDERR "Fehler beim Schreiben der Datei $outputPath: $@\n";
    exit 1;
}
