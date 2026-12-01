#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "18363c9e619edc6fcf2a75f94048bc3c3bb8e2fc91497f02b48fdbb8e6907568", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "perl5"}
# test-skill-contract.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use File::Spec;
use File::Basename;
use Test::More;

# Regression checks for the documented /tiktok_live normal flow.

# Determine script directory and SKILL.md path
my $script_dir = dirname(__FILE__);
my @skill_path_parts = split('/', $script_dir);
pop(@skill_path_parts); # Remove current directory
my $skill_path = join('/', @skill_path_parts) . '/SKILL.md';
my $SKILL = $skill_path;

my $CANONICAL_COMMAND = '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json';
my $NODE_COMMAND = $CANONICAL_COMMAND;

# Read SKILL.md content
open my $fh, '<:encoding(UTF-8)', $SKILL or die "Could not open $SKILL: $!";
my $text = do { local $/; <$fh> };
close $fh;

# Normalize text by joining with single spaces and removing extra whitespace
my $normalized_text = join(' ', split(/\s+/, $text));

# Test functions

sub test_dispatcher_is_the_documented_first_action {
    like($text, qr/Make the existing dispatcher the first action/, 'First action check');
    like($normalized_text, qr/first tool call of the request/, 'Tool call position check');
    is(($text =~ s/\Q$CANONICAL_COMMAND\E//g), 2, 'Canonical command count check');
}

sub test_slash_command_bypasses_the_model {
    my @expected = (
        'command-dispatch: tool',
        'command-tool: tiktok_live_command',
        'command-arg-mode: raw'
    );
    
    foreach my $exp (@expected) {
        like($text, qr/\Q$exp\E/, "Slash command bypass check: $exp");
    }
}

sub test_no_preliminary_playwright_or_dependency_probe {
    my @expected = (
        'Before this dispatcher call, do not invoke or inspect',
        '`tiktok-check-profile.js`',
        'Do not attempt to install or repair browser dependencies',
        'failed preliminary tool call'
    );
    
    foreach my $exp (@expected) {
        like($normalized_text, qr/\Q$exp\E/, "Preliminary probe check: $exp");
    }
}

sub test_direct_exec_without_shell_wrapper {
    my @expected = (
        'Invoke that executable directly as the exec command',
        'Do not invoke `bash`',
        '`bash -lc`',
        'wrapper must not be attempted in the first place'
    );
    
    foreach my $exp (@expected) {
        like($normalized_text, qr/\Q$exp\E/, "Direct exec check: $exp");
    }
}

sub test_success_json_wins_over_trailing_diagnostics {
    my @expected = (
        'display the final stdout JSON before trailing stderr diagnostics',
        'regardless of its visual position',
        'the tool execution succeeded',
        'Never replace such a result with a generic tool-failure message',
        '`node_available`'
    );
    
    foreach my $exp (@expected) {
        like($normalized_text, qr/\Q$exp\E/, "JSON precedence check: $exp");
    }
}

sub test_auto_host_and_bounded_node_fallback {
    my @expected = (
        'tools.exec.host=auto',
        'omit both the `host` and `node` fields',
        'retry exactly once',
        'least-loaded connected paired node',
        'host=node',
        $NODE_COMMAND,
        'Never replace it with'
    );
    
    foreach my $exp (@expected) {
        like($text, qr/\Q$exp\E/, "Auto host fallback check: $exp");
    }
    
    like($normalized_text, qr/`technical_error`, `dependency_missing`, or `overloaded`/, 'Error types check');
    unlike($text, qr/host=gateway/, 'Gateway host check');
    like($text, qr/Never start a second node retry/, 'Single retry check');
    like($text, qr/never\nchange the global exec host/, 'Host change prevention check');
    like($text, qr/runtime block occurs before the Node allowlist/, 'Runtime block position check');
    is(($text =~ s/\Q$CANONICAL_COMMAND\E//g), 2, 'Canonical command count verification');
}

sub test_public_contract_covers_legacy_and_rich_formats {
    my $legacy = '@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>';
    like($text, qr/\Q$legacy\E/, 'Legacy format check');
    
    my $live_format = '@<handle> is currently LIVE on TikTok.\nTitel: <room.title>';
    like($text, qr/\Q$live_format\E/, 'Live format check');
    
    my @expected = (
        'Stream-URLs:',
        '<label> (HLS):',
        '<label> (FLV):',
        'Live seit: <HH:MM UTC> (<Xh Ym>)',
        'exactly one URL and nothing else',
        'degrades to the legacy three lines including the `VLC/MPV:` URL',
        'No raw URL appears in plain text'
    );
    
    foreach my $exp (@expected) {
        like($normalized_text, qr/\Q$exp\E/, "Rich format check: $exp");
    }
}

sub test_existing_capabilities_are_preserved {
    my @capabilities = (
        'Node', 'browser', 'file', 'directory', 'configuration',
        'dependency', 'diagnostic tools remain available'
    );
    
    foreach my $cap (@capabilities) {
        like($text, qr/\Q$cap\E/, "Capability preservation check: $cap");
    }
}

sub test_no_response_flag_is_documented {
    unlike($text, qr/--response/, 'Response flag absence check');
}

sub test_atomic_output_and_synchronized_audio {
    my @expected = (
        'send it atomically',
        'Preserve every returned URL byte-for-byte',
        'channel voice output set to `always`',
        'Do not invoke the `tts` tool',
        'do not emit `[[tts:text]]` wrappers',
        'visible text remains the authoritative source'
    );
    
    foreach my $exp (@expected) {
        like($normalized_text, qr/\Q$exp\E/, "Atomic output check: $exp");
    }
}

# Run all tests
test_dispatcher_is_the_documented_first_action();
test_slash_command_bypasses_the_model();
test_no_preliminary_playwright_or_dependency_probe();
test_direct_exec_without_shell_wrapper();
test_success_json_wins_over_trailing_diagnostics();
test_auto_host_and_bounded_node_fallback();
test_public_contract_covers_legacy_and_rich_formats();
test_existing_capabilities_are_preserved();
test_no_response_flag_is_documented();
test_atomic_output_and_synchronized_audio();

done_testing();
