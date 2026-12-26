#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "228c4bf231c7ba9fb047e13d9acfe3a710d4f0e6b52c69ad3d9d18cf217dec52", "source_sha256": "01865e120d0e52b50fea21a5f976ac63af413e6829f861a5d31d7898bd4dbaf4", "target_language": "perl5"}
# optimize-media.mjs — portiert nach perl5
# Quelle: javascript, Onboarding@main:scripts/optimize-media.mjs
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Basename qw(basename dirname);
use File::Spec;
use Cwd qw(abs_path);

# Verzeichnis relativ zum Skript ermitteln
my $script_dir = dirname(abs_path($0));
my $directory = File::Spec->catdir($script_dir, '..', 'public', 'media');

# ImageMagick-Befehl suchen
sub find_in_path {
    my ($cmd) = @_;
    for my $dir (split /:/, $ENV{PATH} // '') {
        next unless length $dir;
        my $full = File::Spec->catfile($dir, $cmd);
        return $full if -x $full && !-d $full;
    }
    return undef;
}

my $magick = find_in_path('magick') // find_in_path('convert');
die "ImageMagick (magick oder convert) nicht gefunden\n" unless $magick;

opendir(my $dh, $directory) or die "Kann Verzeichnis $directory nicht oeffnen: $!\n";
my @files = readdir($dh);
closedir($dh);

for my $file (@files) {
    next unless $file =~ /\.png$/;
    my $source = File::Spec->catfile($directory, $file);
    my $stem = basename($file, '.png');
    my $webp = File::Spec->catfile($directory, "$stem.webp");
    my $avif = File::Spec->catfile($directory, "$stem.avif");

    system($magick, $source, '-quality', '84', $webp) == 0
        or die "Fehler beim Erzeugen von $webp\n";
    system($magick, $source, '-quality', '58', $avif) == 0
        or die "Fehler beim Erzeugen von $avif\n";
}

print "WebP- und AVIF-Derivate erzeugt.\n";
