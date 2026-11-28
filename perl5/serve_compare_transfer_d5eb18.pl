#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "013bc1d42a097e4bf9fbb41dfed14f90a42bb6dc43f3fa94b5c2f79eba3c2a92", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "perl5"}
# serve_compare_transfer.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Find;
use File::Basename;
use Cwd 'abs_path';

my $COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
my $TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
my $HOST_IP = "152.53.145.65";
my $PORT = "80";
my $SELF_PATH = abs_path($0);

my @FILES = ();

# Find files in directory
opendir(my $dir, $COMPARE_DIR) or die "Cannot open directory: $!";
while (my $file = readdir($dir)) {
    my $full_path = "$COMPARE_DIR/$file";
    # Skip directories and self
    if (-f $full_path && $full_path ne $SELF_PATH) {
        push @FILES, $full_path;
    }
}
closedir($dir);

# Sort files
@FILES = sort @FILES;

if (@FILES == 0) {
    print "Keine Dateien in ${COMPARE_DIR} gefunden.\n";
    exit 1;
}

print "\n";
print "Bereitgestellte Dateien aus ${COMPARE_DIR}:\n";
for my $src (@FILES) {
    print "- " . basename($src) . "\n";
}

print "\n";
print "Copy/Paste auf anderem Gateway (Download nach ${TRANSFER_DIR}):\n";
for my $src (@FILES) {
    my $file = basename($src);
    print "curl -fL --retry 3 --connect-timeout 10 -o ${TRANSFER_DIR}/${file} http://${HOST_IP}:${PORT}/${file}\n";
}

print "\n";
print "Server auf Port ${PORT} aktiv. Beenden mit STRG+C.\n";
print "\n";

# Change to compare directory and start HTTP server
chdir($COMPARE_DIR) or die "Cannot change to directory $COMPARE_DIR: $!";

exec("python3", "-m", "http.server", $PORT, "--bind", "0.0.0.0");
