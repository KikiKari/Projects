#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "feff3b6dbe43242b00376bd697036394a3805aadae585d6a0c27d87b4db29164", "source_sha256": "a77f5c2629fe7fafac268cfbf2f0b3e77a194322aee8f9c06967eb6c33db043e", "target_language": "perl5"}
# openclaw-maintenance.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway2:scripts/openclaw-maintenance.sh
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

my $home = $ENV{HOME};
if (!defined $home) {
    print STDERR "HOME: unbound variable\n";
    exit 1;
}

my $openclaw_bin = (defined $ENV{OPENCLAW_BIN} && $ENV{OPENCLAW_BIN} ne '')
    ? $ENV{OPENCLAW_BIN}
    : "$home/.local/bin/openclaw";

if (!-x $openclaw_bin) {
    print STDERR "ERROR: OpenClaw binary not found: $openclaw_bin\n";
    exit 1;
}

sub run_capture {
    my (@cmd) = @_;
    my $pid = open(my $fh, '-|', @cmd);
    if (!defined $pid) {
        return ('', -1);
    }
    local $/;
    my $out = <$fh>;
    close($fh);
    my $status = $?;
    return ($out // '', $status);
}

sub run {
    my (@cmd) = @_;
    system(@cmd);
    if ($? == -1) {
        print STDERR "Failed to execute: @cmd\n";
        exit 1;
    } elsif ($? & 127) {
        my $sig = $? & 127;
        print STDERR "Command died with signal $sig: @cmd\n";
        exit 128 + $sig;
    } else {
        my $exit = $? >> 8;
        if ($exit != 0) {
            exit $exit;
        }
    }
}

my ($version_out, $version_status) = run_capture($openclaw_bin, '--version');
$version_out =~ s/\n+\z//;
print "Using OpenClaw: $version_out\n";

# === 1. Service-/Config-Drift ===
run($openclaw_bin, 'doctor');

# === 2. Plugin-Stage (Registry refresh only; updates are explicit/manual) ===
run($openclaw_bin, 'plugins', 'registry', '--refresh');
my $run_plugin_update = (defined $ENV{RUN_PLUGIN_UPDATE} && $ENV{RUN_PLUGIN_UPDATE} eq '1') ? 1 : 0;
if ($run_plugin_update) {
    run($openclaw_bin, 'plugins', 'update', '--all');
} else {
    print "Skipping plugin update. Run with RUN_PLUGIN_UPDATE=1 to enable.\n";
}

# === 3. Tasks ===
run($openclaw_bin, 'tasks', 'maintenance', '--apply');

# === 4. Sessions – alle Agents auf einmal ===
run($openclaw_bin, 'sessions', 'cleanup', '--enforce', '--all-agents');

# === 5. Memory – status/index decken alle Agents ab ===
run($openclaw_bin, 'memory', 'status', '--deep', '--fix');
run($openclaw_bin, 'memory', 'index', '--force');

# === 6. Memory promote – MUSS pro Agent ===
for my $agent (qw(main knecht docs ops-hub cron)) {
    run($openclaw_bin, 'memory', 'promote', '--apply', '--agent', $agent);
}

# === 7. Secrets ===
run($openclaw_bin, 'secrets', 'reload');
