#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6352225a2f8e3938c92f1ef66a5011b12f6284e9c7c03724d3d48acca6263fad", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "perl6"}
# serve_compare_transfer.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

use v6;

my $COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
my $TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
my $HOST_IP = "89.58.15.220";
my $PORT = "80";
my $SELF_PATH = $*PROGRAM.resolve.Str;

my @FILES = dir($COMPARE_DIR)
    .grep({ .f && !.l && .resolve.Str ne $SELF_PATH })
    .sort({ .Str })
    .map({ .Str });

if @FILES.elems == 0 {
    say "Keine Dateien in $COMPARE_DIR gefunden.";
    exit 1;
}

say "";
say "Bereitgestellte Dateien aus $COMPARE_DIR:";
for @FILES -> $src {
    say "- " ~ $src.IO.basename;
}

say "";
say "Copy/Paste auf anderem Gateway (Download nach $TRANSFER_DIR):";
for @FILES -> $src {
    my $file = $src.IO.basename;
    say "curl -fL --retry 3 --connect-timeout 10 -o $TRANSFER_DIR/$file http://$HOST_IP:$PORT/$file";
}

say "";
say "Server auf Port $PORT aktiv. Beenden mit STRG+C.";
say "";

my $proc = run 'python3', '-m', 'http.server', $PORT, '--bind', '0.0.0.0', :cwd($COMPARE_DIR);
exit $proc.exitcode;
