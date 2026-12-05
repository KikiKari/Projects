#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5e83cbe27fabc1d46e75b56c2969ac7e64b370619566ab97228fbe4a419169ea", "source_sha256": "1b01ca0f5943b16d3905faf557953600ee54f15ecf1dc18c1461585eba94d376", "target_language": "perl5"}
# abstractions-manager-cron.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/abstractions-manager-cron.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

$ENV{PATH} = '/home/openclaw/.local/bin:/usr/local/bin:/usr/bin:/bin';

my $env_file = '/home/openclaw/.openclaw/.env';
open my $fh, '<', $env_file or die "Cannot open $env_file: $!";
while (my $line = <$fh>) {
    chomp $line;
    $line =~ s/\r$//;
    next if $line =~ /^\s*$/;
    next if $line =~ /^\s*#/;
    $line =~ s/^\s*export\s+//;
    if ($line =~ /^\s*([A-Za-z_][A-Za-z0-9_]*)=(.*)$/) {
        my ($key, $val) = ($1, $2);
        $val =~ s/^\s+//;
        if ($val =~ /^'(.*)'\s*(?:#.*)?$/) {
            $val = $1;
        } elsif ($val =~ /^"((?:[^"\\]|\\.)*)"\s*(?:#.*)?$/) {
            $val = $1;
            $val =~ s/\\(["\\])/$1/g;
            $val =~ s/\$\{([A-Za-z_][A-Za-z0-9_]*)\}/defined $ENV{$1} ? $ENV{$1} : ''/ge;
            $val =~ s/\$([A-Za-z_][A-Za-z0-9_]*)/defined $ENV{$1} ? $ENV{$1} : ''/ge;
        } else {
            $val =~ s/\s+#.*$//;
            $val =~ s/\s+$//;
            $val =~ s/\$\{([A-Za-z_][A-Za-z0-9_]*)\}/defined $ENV{$1} ? $ENV{$1} : ''/ge;
            $val =~ s/\$([A-Za-z_][A-Za-z0-9_]*)/defined $ENV{$1} ? $ENV{$1} : ''/ge;
        }
        $ENV{$key} = $val;
    }
}
close $fh;

die "OPENROUTER_API_KEY fehlt\n" unless defined $ENV{OPENROUTER_API_KEY} && length $ENV{OPENROUTER_API_KEY};

my $github_token = $ENV{GITHUB_TOKEN};
$github_token = $ENV{GH_TOKEN} if !defined $github_token || $github_token eq '';
$github_token = $ENV{GH_ACCESS_TOKEN} if !defined $github_token || $github_token eq '';
$github_token = '' if !defined $github_token;
$ENV{GITHUB_TOKEN} = $github_token;

my $lockfile = '/home/openclaw/.openclaw/locks/abstractions-manager.lock';
my $script = '/home/openclaw/.openclaw/workspace/skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py';

exec('/usr/bin/flock', '--nonblock', $lockfile, '/usr/bin/python3', $script, @ARGV)
    or die "exec flock failed: $!\n";
