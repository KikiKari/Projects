#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "0cbdf5f206895cf84dfee6c88cc6a1ae12c36416c6615a60c1faa2a7d1a8822f", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "perl5"}
# tiktok-common.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Die grundlegende Normalisierung, das Laden, die Selektor-, URL- und
# Ergebnis-Konvention des Basis-Skills wiederverwenden, damit beide
# Extraktoren identische Eingaben konsistent klassifizieren.
package TikTok::Common;

use FindBin ();
use File::Spec ();
use Exporter ();

our @ISA       = ('Exporter');
our @EXPORT    = ();
our @EXPORT_OK = ();

# Pfad zum Basismodul ermitteln. JavaScript laedt ohne Endung; hier wird
# zuerst die .pm-Variante probiert, dann der endungslose Pfad.
my $base = File::Spec->catfile(
    $FindBin::Bin,
    File::Spec->updir, File::Spec->updir,
    'tiktok-live', 'scripts', 'tiktok-common',
);

my $common_file;
for my $candidate ("${base}.pm", $base) {
    if (-f $candidate) {
        $common_file = $candidate;
        last;
    }
}
$common_file = "${base}.pm" unless defined $common_file;
$common_file = File::Spec->rel2abs($common_file);

# Paketnamen aus der Quelldatei lesen, bevor sie geladen wird.
sub __tiktok_common_packages_in_file {
    my ($file) = @_;
    my @packages;
    open my $fh, '<', $file or return;
    while (my $line = <$fh>) {
        if ($line =~ /^\s*package\s+([A-Za-z_][A-Za-z0-9_]*(?:::[A-Za-z_][A-Za-z0-9_]*)*)\s*(?:v?[0-9][0-9._]*)?\s*[;{]/) {
            push @packages, $1;
        }
    }
    close $fh;
    return @packages;
}

# Alle bereits geladenen Pakete sammeln (fuer den Fall, dass die
# Quelldatei keine package-Deklaration enthaelt).
sub __tiktok_common_collect_packages {
    my @found;
    my @queue = ('main');
    my %seen;
    while (@queue) {
        my $pkg = shift @queue;
        next if $seen{$pkg}++;
        push @found, $pkg;
        no strict 'refs';
        for my $name (keys %{"${pkg}::"}) {
            next unless $name =~ /::$/;
            (my $child = $name) =~ s/::$//;
            my $full = $pkg eq 'main' ? $child : "${pkg}::${child}";
            push @queue, $full;
        }
    }
    return @found;
}

my @source_packages = __tiktok_common_packages_in_file($common_file);
my %packages_before = map { $_ => 1 } __tiktok_common_collect_packages();

require $common_file;

if (!@source_packages) {
    @source_packages = grep { !$packages_before{$_} } __tiktok_common_collect_packages();
}

# Alle oeffentlichen Symbole des Basismoduls uebernehmen.
my %skip = map { $_ => 1 } qw(
    BEGIN END import unimport AUTOLOAD DESTROY
    ISA EXPORT EXPORT_OK EXPORT_TAGS VERSION INC
);

my %seen_pkg;
for my $pkg (@source_packages) {
    next if $seen_pkg{$pkg}++;
    no strict 'refs';
    for my $name (keys %{"${pkg}::"}) {
        next if $name =~ /::$/;
        next if $skip{$name};
        *{"TikTok::Common::${name}"} = \*{"${pkg}::${name}"};
        my $code = *{"${pkg}::${name}"}{CODE};
        push @EXPORT_OK, $name if defined $code;
    }
}

# Standardmaessig alle uebernommenen Unterprogramme exportieren,
# analog zum Re-Export des JavaScript-Moduls.
@EXPORT = @EXPORT_OK;

1;
