#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "ee5b1a3b8f3d60729a4a38c5181f6d15a3321453cd99ab0c4209090649279d77", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "perl5"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach perl5
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Fcntl qw(:mode);
use File::Basename;

# abstraction-provenance: {"artifact_sha256": "ebd093fbb7da410121cbefc139593753d154ac407d1d5eb57704e283ff297b7c", "source_sha256": "89cc1c433a72a4ffd514fc12f861fc72eb44881f8514ab4402988638a9b24ee2", "target_language": "c"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl — portiert nach c
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

my $begin_marker = "/*HTML_CONTENT_BEGIN\n";
my $end_marker   = "HTML_CONTENT_END*/";

if (scalar @ARGV != 1) {
    print STDERR "Aufruf: $0 <Ausgabedatei>\n";
    exit 1;
}

my $script_path = $0;
open my $source, '<:raw', $script_path or do {
    print STDERR "Fehler beim Lesen der Quelldatei $script_path\n";
    exit 1;
};

my $file_size = -s $source;
if ($file_size < 0) {
    print STDERR "Fehler beim Lesen der Quelldatei $script_path\n";
    close $source;
    exit 1;
}

my $contents;
{
    local $/;
    $contents = <$source>;
}
close $source;

if (!defined $contents) {
    print STDERR "Fehler beim Lesen der Quelldatei $script_path\n";
    exit 1;
}

my $begin = index($contents, $begin_marker);
if ($begin == -1) {
    print STDERR "Fehler beim Lesen der Quelldatei $script_path\n";
    exit 1;
}
$begin += length($begin_marker);

my $end = index($contents, $end_marker, $begin);
if ($end == -1) {
    print STDERR "Fehler beim Lesen der Quelldatei $script_path\n";
    exit 1;
}

my $html_size = $end - $begin;
my $html_content = substr($contents, $begin, $html_size);

my $output_path = $ARGV[0];
open my $output, '>:raw', $output_path or do {
    print STDERR "Fehler beim Schreiben der Datei $output_path: $!\n";
    exit 1;
};

my $written = print {$output} $html_content;
close $output or do {
    print STDERR "Fehler beim Schreiben der Datei $output_path\n";
    exit 1;
};

if ($written != $html_size) {
    print STDERR "Fehler beim Schreiben der Datei $output_path\n";
    exit 1;
}

exit 0;

__END__
