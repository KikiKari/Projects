#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "d46c9047a9daf252b77916d42fa7fc9041aa09e61366eab257a75982e4c38c3e", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "perl5"}
# pplx-status.sh — portiert nach perl5
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use JSON qw(decode_json);
use File::Spec;
use File::Basename;

my $cfg = $ENV{'PERPLEXITY_CONFIG_DIR'} // "$ENV{'HOME'}/.perplexity-mcp";
my $profile = $ENV{'PERPLEXITY_PROFILE'} // 'codespace';
my $stat = "$cfg/profiles/$profile/daemon-status.json";

if (-f $stat) {
    open my $fh, '<', $stat or die "Cannot open $stat: $!";
    my $json_text = do { local $/; <$fh> };
    close $fh;
    
    my $data = decode_json($json_text);
    print to_json($data, { pretty => 1 }), "\n";
} else {
    print "no daemon-status.json at $stat\n";
}

print "--- recent auth lines ---\n";
my $daemon_log = "$cfg/daemon.log";
if (-f $daemon_log) {
    open my $fh, '<', $daemon_log or die "Cannot open $daemon_log: $!";
    my @lines;
    while (my $line = <$fh>) {
        if ($line =~ /Authenticated as user/i || 
            $line =~ /Account tier/i || 
            $line =~ /Injected .* cookies/i || 
            $line =~ /Reinit requested/i || 
            $line =~ /not-logged-in/i) {
            push @lines, $line;
        }
    }
    close $fh;
    
    # Print last 6 matching lines
    my $count = 0;
    for my $i (reverse 0..$#lines) {
        print $lines[$i];
        $count++;
        last if $count >= 6;
    }
}
