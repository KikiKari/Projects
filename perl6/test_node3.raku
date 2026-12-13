#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "d8480ceca32d11d660666697d573d22590c7ab6a5a4dd8bb47974eceafe4e2c2", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "perl6"}
# test_node3.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Test Node 3 Connection
%*ENV<OPENCLAW_ALLOW_INSECURE_PRIVATE_WS> = '1';
say "Starting node connection test...";

my $proc = Proc::Async.new:
    '/usr/local/bin/openclaw',
    'node', 'run',
    '--host', '152.53.145.65',
    '--port', '18789';

# 2>&1: Standardfehlerausgabe mit der Standardausgabe ausgeben
$proc.stdout.tap: { $*OUT.print: $_ };
$proc.stderr.tap: { $*OUT.print: $_ };

my $finished = $proc.start;
await Promise.anyof: $finished, Promise.in(15);

my $exit-code;
if $finished.status == Planned {
    # Timeout abgelaufen: Prozess wie `timeout(1)` per SIGTERM beenden,
    # Rueckgabewert 124 melden und Restausgabe einsammeln
    try $proc.kill: SIGTERM;
    await $finished;
    $exit-code = 124;
}
else {
    $exit-code = $finished.result.exitcode;
}

say "Exit code: $exit-code";
