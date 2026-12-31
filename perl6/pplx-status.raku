#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "1381f8f5ebf32d311171ffefb7ac80a54869b1416b41016ef6ed00ab86806d40", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "perl6"}
# pplx-status.sh — portiert nach perl6
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

# Quick status of the codespace Perplexity daemon session.

my $cfg = (%*ENV<PERPLEXITY_CONFIG_DIR> // $*HOME.add('.perplexity-mcp')).IO;
my $profile = %*ENV<PERPLEXITY_PROFILE> // 'codespace';
my $stat = $cfg.add("profiles/$profile/daemon-status.json");

if $stat.e {
    run('python3', '-m', 'json.tool', $stat.Str, :out, :err) or die "python3 json.tool failed";
} else {
    say "no daemon-status.json at $stat";
}

say "--- recent auth lines ---";
my $log = $cfg.add('daemon.log');
if $log.e {
    my @matches = $log.lines.grep( /i 'Authenticated as user' | 'Account tier' | 'Injected' .* 'cookies' | 'Reinit requested' | 'not-logged-in'/ );
    .say for @matches.tail(6);
}
