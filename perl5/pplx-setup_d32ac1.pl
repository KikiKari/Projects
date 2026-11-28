#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "d8157ffc3072d6818cc5d69accc295bbff99d3fb98cf478b914175cdc93afaac", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "perl5"}
# pplx-setup.sh — portiert nach perl5
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use Cwd;

# One-time (idempotent): make sure the Perplexity VS Code extension daemon can
# find a Chromium. The daemon uses its OWN bundled patchright, which pins a
# specific chromium revision; install exactly that revision.

my $home = $ENV{HOME} or die "HOME environment variable not set";

# Find the latest patchright directory
my $extpr = "";
my @patchright_dirs = glob("$home/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright");

if (@patchright_dirs) {
    # Sort version-like paths and get the last one
    @patchright_dirs = sort { version_compare($a, $b) } @patchright_dirs;
    $extpr = $patchright_dirs[-1];
}

if (!$extpr || !-d $extpr) {
    print "[setup] extension patchright not found — is the Perplexity extension installed?\n";
    exit 0;
}

# Get expected path from node
my $exp = "";
my $node_cmd = "node -e \"const {chromium}=require('$extpr');console.log(chromium.executablePath())\" 2>/dev/null";
$exp = `$node_cmd`;
chomp $exp;

if ($exp && -x $exp) {
    print "[setup] daemon browser already present: $exp\n";
    exit 0;
}

print "[setup] installing matching chromium for the extension daemon (expected: " . ($exp || "unknown") . ")...\n";
system("node \"$extpr/cli.js\" install chromium");
print "[setup] done.\n";

sub version_compare {
    my ($a, $b) = @_;
    # Extract version numbers from paths like ...perplexity-vscode-1.2.3/
    my ($ver_a) = $a =~ /perplexity-vscode-([0-9.]+)/;
    my ($ver_b) = $b =~ /perplexity-vscode-([0-9.]+)/;
    
    return 0 if !$ver_a && !$ver_b;
    return -1 if !$ver_a;
    return 1 if !$ver_b;
    
    # Compare version strings numerically
    my @a_parts = split /\./, $ver_a;
    my @b_parts = split /\./, $ver_b;
    
    for my $i (0 .. $#a_parts) {
        return -1 if $i > $#b_parts;
        my $cmp = $a_parts[$i] <=> $b_parts[$i];
        return $cmp if $cmp != 0;
    }
    
    return @b_parts <=> @a_parts;
}
