#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "4af6d322894759a115490f0ce864c29bc1934a945d1385a8ab644d97c0512ec7", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "perl6"}
# test-skill-contract.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use v6;

use Test;

my $SKILL = $*PROGRAM.parent(2).child('SKILL.md');
my $CANONICAL_COMMAND = q{/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json};
my $NODE_COMMAND = $CANONICAL_COMMAND;

class SkillContractTests {
    has $.text;
    has $.normalized-text;

    method setup-class() {
        $!text = $SKILL.slurp(:enc<utf8>);
        $!normalized-text = $!text.words.join(' ');
    }

    method test-dispatcher-is-the-documented-first-action() {
        ok $!text ~~ /'Make the existing dispatcher the first action'/, 'First action mentioned';
        ok $!normalized-text ~~ /'first tool call of the request'/, 'First tool call mentioned';
        is $!text.comb($CANONICAL_COMMAND).elems, 2, 'Canonical command appears twice';
    }

    method test-slash-command-bypasses-the-model() {
        my @expected = (
            'command-dispatch: tool',
            'command-tool: tiktok_live_command',
            'command-arg-mode: raw'
        );
        for @expected -> $expected {
            ok $!text ~~ /$expected/, "Expected string '$expected' found";
        }
    }

    method test-no-preliminary-playwright-or-dependency-probe() {
        my @expected = (
            'Before this dispatcher call, do not invoke or inspect',
            '`tiktok-check-profile.js`',
            'Do not attempt to install or repair browser dependencies',
            'failed preliminary tool call'
        );
        for @expected -> $expected {
            ok $!normalized-text ~~ /$expected/, "Expected string '$expected' found";
        }
    }

    method test-direct-exec-without-shell-wrapper() {
        my @expected = (
            'Invoke that executable directly as the exec command',
            'Do not invoke `bash`',
            '`bash -lc`',
            'wrapper must not be attempted in the first place'
        );
        for @expected -> $expected {
            ok $!normalized-text ~~ /$expected/, "Expected string '$expected' found";
        }
    }

    method test-success-json-wins-over-trailing-diagnostics() {
        my @expected = (
            'display the final stdout JSON before trailing stderr diagnostics',
            'regardless of its visual position',
            'the tool execution succeeded',
            'Never replace such a result with a generic tool-failure message',
            '`node_available`'
        );
        for @expected -> $expected {
            ok $!normalized-text ~~ /$expected/, "Expected string '$expected' found";
        }
    }

    method test-auto-host-and-bounded-node-fallback() {
        my @expected = (
            'tools.exec.host=auto',
            'omit both the `host` and `node` fields',
            'retry exactly once',
            'least-loaded connected paired node',
            'host=node',
            $NODE_COMMAND,
            'Never replace it with'
        );
        for @expected -> $expected {
            ok $!text ~~ /$expected/, "Expected string '$expected' found";
        }
        ok $!normalized-text ~~ /'`technical_error`, `dependency_missing`, or `overloaded`'/, 'Error types mentioned';
        nok $!text ~~ /'host=gateway'/, 'host=gateway not present';
        ok $!text ~~ /'Never start a second node retry'/, 'Second node retry forbidden';
        ok $!text ~~ /'never\nchange the global exec host'/, 'Global exec host unchanged';
        ok $!text ~~ /'runtime block occurs before the Node allowlist'/, 'Runtime block timing mentioned';
        is $!text.comb($CANONICAL_COMMAND).elems, 2, 'Canonical command appears twice';
    }

    method test-public-contract-covers-legacy-and-rich-formats() {
        my $legacy = q{@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.
VLC/MPV: not available
Method: <validated method>};
        ok $!text ~~ /$legacy/, 'Legacy format mentioned';
        ok $!text ~~ /'@<handle> is currently LIVE on TikTok.\nTitel: <room.title>'/, 'Live format mentioned';
        
        my @expected = (
            'Stream-URLs:',
            '<label> (HLS):',
            '<label> (FLV):',
            'Live seit: <HH:MM UTC> (<Xh Ym>)',
            'exactly one URL and nothing else',
            'degrades to the legacy three lines including the `VLC/MPV:` URL',
            'No raw URL appears in plain text'
        );
        for @expected -> $expected {
            ok $!normalized-text ~~ /$expected/, "Expected string '$expected' found";
        }
    }

    method test-existing-capabilities-are-preserved() {
        my @capabilities = (
            'Node', 'browser', 'file', 'directory', 'configuration',
            'dependency', 'diagnostic tools remain available'
        );
        for @capabilities -> $capability {
            ok $!text ~~ /$capability/, "Capability '$capability' preserved";
        }
    }

    method test-no-response-flag-is-documented() {
        nok $!text ~~ /'--response'/, '--response flag not documented';
    }

    method test-atomic-output-and-synchronized-audio() {
        my @expected = (
            'send it atomically',
            'Preserve every returned URL byte-for-byte',
            'channel voice output set to `always`',
            'Do not invoke the `tts` tool',
            'do not emit `[[tts:text]]` wrappers',
            'visible text remains the authoritative source'
        );
        for @expected -> $expected {
            ok $!normalized-text ~~ /$expected/, "Expected string '$expected' found";
        }
    }
}

# Main execution
my $test = SkillContractTests.new;
$test.setup-class;

$test.test-dispatcher-is-the-documented-first-action();
$test.test-slash-command-bypasses-the-model();
$test.test-no-preliminary-playwright-or-dependency-probe();
$test.test-direct-exec-without-shell-wrapper();
$test.test-success-json-wins-over-trailing-diagnostics();
$test.test-auto-host-and-bounded-node-fallback();
$test.test-public-contract-covers-legacy-and-rich-formats();
$test.test-existing-capabilities-are-preserved();
$test.test-no-response-flag-is-documented();
$test.test-atomic-output-and-synchronized-audio();

done-testing;
