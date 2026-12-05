#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "42631c4f5f51c6462c36c1c3722bd45dd9ef05140c2b0687d9d1bad0e956d6f8", "source_sha256": "5aa602a80e57cbc63f54485d4cd66e205c54bd9f32bc03434218ff9bd388b3ab", "target_language": "perl6"}
# collect_compare_bundle.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/collect_compare_bundle.sh
# auch in: OpenClaw@gateway2:scripts/collect_compare_bundle.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use v6.d;

my $root = "/home/openclaw/.openclaw";
my $out-dir = "$root/workspace/vscode/compare";
my $transfer-dir = "$out-dir/transfer";
my $md-file = "$out-dir/local-gateway-config.md";
my $tree-file = "$out-dir/tree.txt";
my $backup-file = "/home/openclaw/openclaw-backup.tar.gz";

my $now-local = DateTime.now().strftime("%Y-%m-%d %H:%M:%S %Z");
my $now-utc = DateTime.now(timezone => 0).strftime("%Y-%m-%dT%H:%M:%SZ");

my $host = try {
    my $cmd = shell("hostname -f", :out);
    $cmd.out.slurp(:close).chomp // '';
} // do {
    my $cmd = shell("hostname", :out);
    $cmd.out.slurp(:close).chomp // '';
};

my $openclaw-json = "$root/openclaw.json";
my $exec-approvals-json = "$root/exec-approvals.json";
my $gateway-systemd-env = "$root/gateway.systemd.env";
my $dot-env = "$root/.env";
my $config-dir = "$root/.config";
my $agents-dir = "$root/agents";

mkdir $out-dir, :p;
mkdir $transfer-dir, :p;

# Check if 'tree' is installed
my $tree-cmd = shell("which tree", :err);
if $tree-cmd.exit != 0 {
    say "Fehler: 'tree' ist nicht installiert.";
    exit 1;
}

sub append-file-verbatim($label, $path, $lang = 'text') {
    my $content = $path.IO.f ?? $path.IO.slurp !! "[FEHLT] $path";
    $md-file.IO.spurt: "\n## $label\n\nPfad: \`$path\`\n\n\`\`\`$lang\n$content\n\`\`\`\n", :a;
}

sub append-env-verbatim {
    my $env-lines = %*ENV.kv.map({ "$_.=" ~ %*ENV{$_} }).join("\n");
    $md-file.IO.spurt: "\n## Umgebungsvariablen (env)\n\n\`\`\`text\n$env-lines\n\`\`\`\n", :a;
}

sub append-dir-files-verbatim($section, $dir) {
    $md-file.IO.spurt: "\n## $section\n\n", :a;

    unless $dir.IO.d {
        $md-file.IO.spurt: "[FEHLT] $dir\n", :a;
        return;
    }

    $md-file.IO.spurt: "Basisverzeichnis: \`$dir\`\n", :a;

    my @files = $dir.IO.walk(:depth-first).grep(*.f).sort;
    for @files -> $f {
        my $rel-path = $f.relative($dir);
        my $content = $f.slurp;
        $md-file.IO.spurt: "\n### Datei: \`$rel-path\`\n\n\`\`\`text\n$content\n\`\`\`\n", :a;
    }
}

# Write header
$md-file.IO.spurt: "# Lokaler Gateway-Konfigurationsstand\n\nGeneriert: $now-local\nUTC: $now-utc\nHost: $host\n\nDiese Datei enthaelt den lokalen Stand mit unveraenderten Inhalten.\n";

append-file-verbatim("openclaw.json", $openclaw-json, "json");
append-file-verbatim("exec-approvals.json", $exec-approvals-json, "json");
append-file-verbatim("gateway.systemd.env", $gateway-systemd-env, "dotenv");
append-file-verbatim(".env", $dot-env, "dotenv");
append-env-verbatim();
append-dir-files-verbatim(".config (alle Dateien rekursiv)", $config-dir);
append-dir-files-verbatim("agents (alle Dateien rekursiv)", $agents-dir);

# Run tree command
my $tree-cmd-out = shell("tree -a -L 6 $root > $tree-file");
if $tree-cmd-out.exit != 0 {
    say "Fehler beim Ausfuehren von 'tree'.";
    exit 1;
}

# Run openclaw backup
my $backup-cmd = shell("openclaw backup create --output $backup-file --verify");
if $backup-cmd.exit != 0 {
    say "Fehler beim Erstellen des Backups.";
    exit 1;
}

# Copy backup to output dir
copy($backup-file, "$out-dir/", :force);

say "OK";
say "Erzeugt:";
say "- $md-file";
say "- $tree-file";
say "- $backup-file";
say "- $transfer-dir (leer)";
