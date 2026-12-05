#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "345f47ee8aafdd779b9a04d36f0363e27952b4ec641269cf0daa13693fc0ba0e", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "perl5"}
# 3d_f358b1.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Erzeugt das Stylesheet 3d_f358b1.css strukturell und schreibt es in eine Datei.

my $ziel = shift @ARGV;

# --- Bausteine ---------------------------------------------------------

sub decl {
    my ($prop, $wert) = @_;
    return "$prop:$wert";
}

sub decl_sp {
    my ($prop, $wert) = @_;
    return "$prop: $wert";
}

sub zeile {
    return join('; ', @_) . ';';
}

sub regel {
    my ($selektor, @zeilen) = @_;
    return { art => 'regel', selektor => $selektor, zeilen => \@zeilen };
}

sub regel_kompakt {
    my ($selektor, $fortsetzung, @zeilen) = @_;
    return { art => 'regel', selektor => $selektor, zeilen => \@zeilen,
             kompakt => 1, fortsetzung => $fortsetzung };
}
