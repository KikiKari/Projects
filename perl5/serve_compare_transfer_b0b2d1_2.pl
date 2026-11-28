#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "f938485d892a9148f9a544270aaef07fdf85972693d0d566a578e0969523e8e9", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "perl5"}
# serve_compare_transfer.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Find;
use File::Basename;
use Cwd 'abs_path';
use List::Util qw(any);

my $COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
my $TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
my $HOST_IP = "89.58.15.220";
my $PORT = "80";
my $SELF_PATH = abs_path($0);

# Finde alle Dateien im Vergleichsverzeichnis (maximale Tiefe 1)
my @files;
opendir(my $dir, $COMPARE_DIR) or die "Kann Verzeichnis $COMPARE_DIR nicht öffnen: $!";
while (readdir $dir) {
    my $path = "$COMPARE_DIR/$_";
    # Überspringe das Skript selbst und nur Dateien berücksichtigen
    if (-f $path && $path ne $SELF_PATH) {
        push @files, $path;
    }
}
closedir $dir;

# Sortiere die Dateien alphabetisch
@files = sort @files;

if (@files == 0) {
    print "Keine Dateien in ${COMPARE_DIR} gefunden.\n";
    exit 1;
}

print "\n";
print "Bereitgestellte Dateien aus ${COMPARE_DIR}:\n";
for my $src (@files) {
    print "- " . basename($src) . "\n";
}

print "\n";
print "Copy/Paste auf anderem Gateway (Download nach ${TRANSFER_DIR}):\n";
for my $src (@files) {
    my $file = basename($src);
    print "curl -fL --retry 3 --connect-timeout 10 -o ${TRANSFER_DIR}/${file} http://${HOST_IP}:${PORT}/${file}\n";
}

print "\n";
print "Server auf Port ${PORT} aktiv. Beenden mit STRG+C.\n";
print "\n";

# Wechsle ins Vergleichsverzeichnis und starte den HTTP-Server
chdir $COMPARE_DIR or die "Kann nicht in Verzeichnis $COMPARE_DIR wechseln: $!";

# Starte den Python HTTP-Server
exec("python3", "-m", "http.server", $PORT, "--bind", "0.0.0.0");
