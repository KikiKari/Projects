#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "983aabb040b8a4893ee30143a7e00420a6f72806c7eb544f1ac9f55a12568fed", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "perl5"}
# test_node3.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Errno qw(EINTR);

# Test Node 3 Connection
$ENV{OPENCLAW_ALLOW_INSECURE_PRIVATE_WS} = 1;
$| = 1;
print "Starting node connection test...\n";

my @cmd = (
    '/usr/local/bin/openclaw', 'node', 'run',
    '--host', '152.53.145.65',
    '--port', '18789',
);

my $pid = fork();
die "fork failed: $!\n" unless defined $pid;

if ($pid == 0) {
    # stderr auf stdout umleiten (entspricht 2>&1)
    open(STDERR, '>&STDOUT') or die "dup(STDERR): $!\n";
    exec @cmd;
    print STDERR "exec failed: $!\n";
    exit 127;
}

my $timed_out = 0;
$SIG{ALRM} = sub {
    $timed_out = 1;
    kill 'TERM', $pid;
};
alarm 15;

my $r;
do {
    $r = waitpid($pid, 0);
} while ($r == -1 && $! == EINTR);

alarm 0;

my $status = $?;
my $code;
if ($timed_out) {
    $code = 124;
} elsif ($r == -1) {
    $code = 127;
} elsif ($status & 127) {
    $code = 128 + ($status & 127);
} else {
    $code = $status >> 8;
}

print "Exit code: $code\n";
