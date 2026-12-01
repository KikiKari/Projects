#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "7a28586b4d5c4811ce27e9f6525c760d8ea9a1b882b551cc9db4a71ba3b9d579", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "perl5"}
# test-skill-contract.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use File::Basename;
use Test::More;

# Regression checks for /tiktok_live_mon routing and monitor actions.

my $script_dir = dirname(__FILE__);
my $skill_file = File::Spec->catfile($script_dir, '..', 'SKILL.md');
my $text = do {
    open my $fh, '<:encoding(UTF-8)', $skill_file or die "Could not open $skill_file: $!";
    local $/;
    <$fh>;
};
my $normalized_text = join(' ', split(/\s+/, $text));

my $DISPATCHER = '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json';
my $CONTROLLER = '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh';

subtest 'bare handle uses dispatcher as first tool call' => sub {
    like($normalized_text, qr/dispatcher exec must be the first tool call/, 'dispatcher exec must be the first tool call');
    like($text, qr/\Q$DISPATCHER\E/, 'dispatcher found in text');
    like($text, qr/A bare handle never starts a daemon/, 'daemon message present');
};

subtest 'slash command bypasses the model' => sub {
    for my $expected (
        'command-dispatch: tool',
        'command-tool: tiktok_live_mon_command',
        'command-arg-mode: raw'
    ) {
        like($text, qr/\Q$expected\E/, "$expected found");
    }
};

subtest 'no preliminary playwright or dependency probe' => sub {
    for my $expected (
        'Before this dispatcher call, do not invoke or inspect',
        '`tiktok-check-profile.js`',
        'Do not attempt to install or repair browser dependencies',
        'failed preliminary tool call'
    ) {
        like($normalized_text, qr/\Q$expected\E/, "$expected found");
    }
};

subtest 'direct exec without shell wrapper' => sub {
    for my $expected (
        'Invoke that executable directly as the exec command',
        'Do not invoke `bash`',
        '`bash -lc`',
        'wrapper must not be attempted in the first place'
    ) {
        like($normalized_text, qr/\Q$expected\E/, "$expected found");
    }
};

subtest 'success json wins over trailing diagnostics' => sub {
    for my $expected (
        'display the final stdout JSON before trailing stderr diagnostics',
        'regardless of its visual position',
        'the tool execution succeeded',
        'Never replace such a result with a generic tool-failure message',
        '`node_available`'
    ) {
        like($normalized_text, qr/\Q$expected\E/, "$expected found");
    }
};

subtest 'running dispatcher is polled without restart' => sub {
    for my $expected (
        'Start exactly one dispatcher exec per request',
        'do not rerun exec',
        'sessionId: "NAME"',
        'Continue polling that same name until completion'
    ) {
        like($text, qr/\Q$expected\E/, "$expected found");
    }
};

subtest 'monitor actions remain controller backed' => sub {
    for my $action (qw(start status stop)) {
        like($text, qr/\Q$CONTROLLER $action \@name\E/, "$CONTROLLER $action \@name found");
    }
    like($text, qr/prevents duplicate active monitors/, 'prevents duplicate active monitors found');
    like($text, qr/Without the current word `start`/, 'Without the current word `start` found');
};

subtest 'one shot response contract covers all statuses' => sub {
    my $legacy = '@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>';
    like($text, qr/\Q@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC\/MPV: not available\nMethod: <method>\E/, 'legacy format found');

    like($text, qr/\@<handle> is currently LIVE on TikTok\.\nTitel: <room\.title>/, 'live format found');

    my $single_line_text = join(' ', split(/\s+/, $text));
    for my $expected (
        'Stream-URLs:',
        '<label> (HLS):',
        '<label> (FLV):',
        'exactly one URL and nothing else',
        'No raw URL appears in plain text'
    ) {
        like($single_line_text, qr/\Q$expected\E/, "$expected found");
    }

    for my $status (qw(live offline restricted overloaded dependency_missing technical_error)) {
        like($text, qr/\b\Q$status\E\b/, "status $status found");
    }
};

subtest 'invalid current input is not taken from history' => sub {
    like($text, qr/Derive the action, handle, hours, and poll interval only/, 'derive message found');
    like($text, qr/Never take them from/, 'never take from message found');
};

done_testing();
