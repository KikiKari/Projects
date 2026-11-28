#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "8165e32c86b94356e1f4adca3967115d60c48d08a89ae8a37db80b2017143d8b", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "perl6"}
# pplx-setup.sh — portiert nach perl6
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# One-time (idempotent): make sure the Perplexity VS Code extension daemon can
# find a Chromium. The daemon uses its OWN bundled patchright, which pins a
# specific chromium revision; install exactly that revision.

use File::Which;

sub MAIN() {
    my @ext-dirs = shell("ls -d \"$*HOME/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright\" 2>/dev/null", :out)
                   .lines.grep(*.chars > 0).sort({ Version.new($_) // v0 });

    unless @ext-dirs.elems {
        say "[setup] extension patchright not found — is the Perplexity extension installed?";
        exit 0;
    }

    my $extpr = @ext-dirs[*-1];

    # Try to get expected path from node script
    my $exp-proc = run('node', '-e', "const \{chromium\}=require('$extpr');console.log(chromium.executablePath())", :out, :err);
    my $exp = $exp-proc.out.slurp.chomp if $exp-proc.status == 0;

    if ($exp and $exp.IO.f and $exp.IO.x) {
        say "[setup] daemon browser already present: $exp";
        exit 0;
    }

    say "[setup] installing matching chromium for the extension daemon (expected: {"unknown" unless $exp})...";
    run('node', "$extpr/cli.js", 'install', 'chromium');
    say "[setup] done.";
}
