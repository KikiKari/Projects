#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "2839f6d06f065f962cafc21ad21da66696b9f100d251d534bc74b2b31e2c6afb", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "perl6"}
# test-skill-contract.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression checks for /tiktok_live_mon routing and monitor actions.

use v6;
use Test;
use File::Find;

my $skill-path = $*PROGRAM.parent(2).add('SKILL.md');
my $text = $skill-path.slurp(:enc<utf8>);
my $normalized-text = $text.words.join(' ');

my $DISPATCHER = '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json';
my $CONTROLLER = '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh';

subtest 'bare handle uses dispatcher as first tool call', {
    ok $normalized-text ~~ /'dispatcher exec must be the first tool call'/, 'dispatcher exec must be the first tool call';
    ok $text ~~ /$DISPATCHER/, 'dispatcher path found in text';
    ok $text ~~ /'A bare handle never starts a daemon'/, 'daemon note present';
};

subtest 'slash command bypasses the model', {
    for (
        'command-dispatch: tool',
        'command-tool: tiktok_live_mon_command',
        'command-arg-mode: raw'
    ) -> $expected {
        subtest "checking $expected", {
            ok $text ~~ /$expected/, "$expected found";
        };
    }
};

subtest 'no preliminary playwright or dependency probe', {
    for (
        'Before this dispatcher call, do not invoke or inspect',
        '`tiktok-check-profile.js`',
        'Do not attempt to install or repair browser dependencies',
        'failed preliminary tool call'
    ) -> $expected {
        subtest "checking $expected", {
            ok $normalized-text ~~ /$expected/, "$expected found";
        };
    }
};

subtest 'direct exec without shell wrapper', {
    for (
        'Invoke that executable directly as the exec command',
        'Do not invoke `bash`',
        '`bash -lc`',
        'wrapper must not be attempted in the first place'
    ) -> $expected {
        subtest "checking $expected", {
            ok $normalized-text ~~ /$expected/, "$expected found";
        };
    }
};

subtest 'success json wins over trailing diagnostics', {
    for (
        'display the final stdout JSON before trailing stderr diagnostics',
        'regardless of its visual position',
        'the tool execution succeeded',
        'Never replace such a result with a generic tool-failure message',
        '`node_available`'
    ) -> $expected {
        subtest "checking $expected", {
            ok $normalized-text ~~ /$expected/, "$expected found";
        };
    }
};

subtest 'running dispatcher is polled without restart', {
    for (
        'Start exactly one dispatcher exec per request',
        'do not rerun exec',
        '"sessionId: \"NAME\""',
        'Continue polling that same name until completion'
    ) -> $expected {
        subtest "checking $expected", {
            ok $text ~~ /$expected/, "$expected found";
        };
    }
};

subtest 'monitor actions remain controller backed', {
    for <start status stop> -> $action {
        subtest "checking $action action", {
            ok $text ~~ /"$CONTROLLER $action \@name"/, "$CONTROLLER $action @name found";
        };
    }
    ok $text ~~ /'prevents duplicate active monitors'/, 'duplicate prevention mentioned';
    ok $text ~~ /'Without the current word `start`'/, 'start word context mentioned';
};

subtest 'one shot response contract covers all statuses', {
    my $legacy = '@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>';
    ok $text ~~ /$legacy/, 'legacy status format found';
    
    my $live = '@<handle> is currently LIVE on TikTok.\nTitel: <room.title>';
    ok $text ~~ /$live/, 'live status format found';
    
    for (
        'Stream-URLs:',
        '<label> (HLS):',
        '<label> (FLV):',
        'exactly one URL and nothing else',
        'No raw URL appears in plain text'
    ) -> $expected {
        subtest "checking $expected", {
            ok $text.words.join(' ') ~~ /$expected/, "$expected found";
        };
    }
    
    for <live offline restricted overloaded dependency_missing technical_error> -> $status {
        subtest "checking $status status", {
            ok $text ~~ /$status/, "$status found";
        };
    }
};

subtest 'invalid current input is not taken from history', {
    ok $text ~~ /'Derive the action, handle, hours, and poll interval only'/, 'derive instruction present';
    ok $text ~~ /'Never take them from'/, 'history warning present';
};

done-testing;
