#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "414daaa5863d14f44565918269764100367fc3f368fa9ef1564260b9b7908bed", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "perl6"}
# serve_compare_transfer.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

my $compare_dir  = "/home/openclaw/.openclaw/workspace/vscode/compare";
my $transfer_dir = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
my $host_ip      = "152.53.145.65";
my $port         = "80";
my $self_path    = $*PROGRAM.resolve.Str;

my @files = dir($compare_dir)
    .grep({ $_.f && !($_.l) && $_.resolve.Str ne $self_path })
    .map({ $_.Str })
    .sort;

if @files.elems == 0 {
    say "Keine Dateien in $compare_dir gefunden.";
    exit 1;
}

say '';
say "Bereitgestellte Dateien aus $compare_dir:";
for @files -> $src {
    say "- " ~ $src.IO.basename;
}

say '';
say "Copy/Paste auf anderem Gateway (Download nach $transfer_dir):";
for @files -> $src {
    my $file = $src.IO.basename;
    say "curl -fL --retry 3 --connect-timeout 10 -o $transfer_dir/$file http://$host_ip:$port/$file";
}

say '';
say "Server auf Port $port aktiv. Beenden mit STRG+C.";
say '';

chdir($compare_dir);
my $proc = run 'python3', '-m', 'http.server', $port, '--bind', '0.0.0.0';
exit $proc.exitcode;
