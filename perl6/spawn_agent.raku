#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "a538128ed239cc070c6f8ff288678bfa069f4b630d95566b892be65621c46cc1", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "perl6"}
# spawn_agent.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use v6;

# Raku does not have a direct equivalent to Python's argparse, so we'll use Getopt::Long
use Getopt::Long;

# Simulate the Python path manipulation and module import
# In Raku, we would typically handle this with modules or by setting the library path via -I
# For now, we'll assume that the necessary functions are available in scope.

# Define MODELS constant - in real usage this would come from configured_models()
my @MODELS = <openrouter/anthropic/claude-haiku-4.5 openrouter/meta-llama/llama-3.1-70b-instruct>; # Example models

class SubAgentSpawner {
    method get-spawn-config(
        Str:D :$task!,
        Str :$label,
        Str :$model,
        Str :$thinking,
        Int :$timeout,
        Bool :$thread = False,
        Str :$mode = "run"
    ) {
        my %config = task => $task;

        %config<label> = $label if $label;
        %config<model> = $model if $model && $model (elem) @MODELS;
        %config<thinking> = $thinking if $thinking;
        %config<runTimeoutSeconds> = $timeout if $timeout;

        if $thread {
            %config<thread> = True;
            %config<mode> = "session"; # thread requires session mode
        } else {
            %config<mode> = $mode;
        }

        return %config;
    }

    method print-spawn-command(%config) {
        say "\n🛠️  Tool-Aufruf:";
        say "=" x 50;
        say "sessions_spawn(";
        for %config.kv -> $key, $value {
            if $value ~~ Str {
                say "    $key=\"$value\"";
            } else {
                say "    $key=$value";
            }
        }
        say ")";
        say "=" x 50;
    }

    method print-slash-command(%config) {
        my $task = %config<task> // "";
        my $label = %config<label> // "agent";
        my $model = %config<model> // "";

        my $cmd = "/subagents spawn $label \"$task\"";
        $cmd ~= " --model $model" if $model;
        $cmd ~= " --thinking %config<thinking>" if %config<thinking>;

        say "\n💬 Slash Command:";
        say "=" x 50;
        say $cmd;
        say "=" x 50;
    }
}

sub MAIN(
    Str :$task! where * ~~ Str,                  # Required task description
    Str :$label,                                 # Optional label
    Str :$model where * ~~ any(@MODELS),         # Model choice
    Str :$thinking where * ~~ any(<low medium high>), # Thinking level
    Int :$timeout = 900,                         # Timeout in seconds
    Bool :$thread,                               # Thread binding flag
    Str :$mode where * ~~ any(<run session>) = "run", # Run mode
    Str :$output where * ~~ any(<tool slash json>) = "tool" # Output format
) {
    my $spawner = SubAgentSpawner.new();
    my %config = $spawner.get-spawn-config(
        task => $task,
        label => $label,
        model => $model,
        thinking => $thinking,
        timeout => $timeout,
        thread => $thread,
        mode => $mode
    );

    say "✅ Sub-Agent Konfiguration:";
    say %config.&to-json(:pretty);

    if $output eq "tool" {
        $spawner.print-spawn-command(%config);
    } elsif $output eq "slash" {
        $spawner.print-slash-command(%config);
    } elsif $output eq "json" {
        say "\n📄 JSON:";
        say %config.&to-json();

        # Save to file
        my $label-safe = (%config<label> // "spawn").subst(/<-alnum>/, '_', :g); # Sanitize label for filename
        my $output-file = "/tmp/subagent_$label-safe.json";
        spurt($output-file, %config.&to-json(:pretty));
        say "💾 Gespeichert: $output-file";
    }
}
