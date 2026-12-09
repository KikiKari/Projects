#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5004aa179cba44f974fcd7ae6d78001c8586ecbf28ff022c422e59a55843650a", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "perl5"}
# model_phases.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Time::HiRes qw(time);

our %PHASE_MODELS = (
    "external" => [
        "openrouter/deepseek/deepseek-v4.1-flash-1017",
        "openrouter/z-ai/glm-5.3",
        "openrouter/qwen/qwen3-coder-next",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openai/gpt-6-luna",
    ],
    "hybrid" => [
        "ollama/gemma4:12b",
        "ollama/qwen3.5:9b",
        "openai/gpt-6-luna",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openrouter/auto-code",
    ],
    "local" => [
        "ollama/mimo-v2.6:9b",
        "ollama/qwen3.5:9b",
        "ollama/gemma4:12b",
        "ollama/qwen3.5:4b",
        "ollama/gemma4:e4b",
    ],
);

sub models_for_phase {
    my ($phase, $override) = @_;
    die "unknown translation phase" unless exists $PHASE_MODELS{$phase};
    return $override ? [$override] : [@{$PHASE_MODELS{$phase}}];
}

sub next_phase {
    my ($node_state, $cycle_end, $now) = @_;
    return undef if $now >= $cycle_end;
    return "external" unless $node_state->{external_finished};
    return "hybrid" unless $node_state->{hybrid_finished};
    return "local";
}

sub finish_phase {
    my ($node_state, $phase) = @_;
    if ($phase eq "external") {
        $node_state->{external_finished} = 1;
    } elsif ($phase eq "hybrid") {
        die "external phase has not finished" unless $node_state->{external_finished};
        $node_state->{hybrid_finished} = 1;
    } elsif ($phase ne "local") {
        die "unknown translation phase";
    }
}

sub can_retry_failed {
    my ($entry, $phase, $now) = @_;
    return 0 unless ref($entry) eq 'HASH' && $entry->{status} eq 'failed';
    my $job = $entry->{job};
    return 0 unless ref($job) eq 'HASH';
    my $old = $job->{model_phase};
    return 1 if (($old, $phase) eq ('external', 'hybrid') || ($old, $phase) eq ('hybrid', 'local'));
    my $failed_at = $entry->{failed_at};
    my $retryable_capacity = $entry->{failure_reason} eq 'worker_capacity';
    return 0 unless defined $failed_at && (ref($failed_at) eq '' && ($failed_at =~ /^\d+(?:\.\d+)?$/ || $failed_at =~ /^-?\d+(?:\.\d+)?$/)) && $failed_at !~ /^-?0+\.?0*$/;
    my $current_time = defined $now ? $now : time();
    return 0 unless $current_time - $failed_at >= 300;
    return 1 if $old eq $phase && ($phase eq 'local' || $retryable_capacity);
    return 0;
}

sub run_gateway_cycle {
    my ($state, $nodes, $local_nodes, $run_pass, $save, %opts) = @_;
    my $clock = $opts{clock} // \&Time::HiRes::time;
    my $sleep = $opts{sleep} // \&Time::HiRes::sleep;
    my $duration = $opts{duration} // (6 * 60 * 60);
    my $pending_collection = $opts{pending_collection} // 'auftraege';
    my $priority = $opts{priority};

    die 'cycle duration must be positive' if $duration <= 0;

    my $now = $clock->();
    my $cycle = $state->{modellzyklus};
    if (!ref($cycle) eq 'HASH' || $now >= ($cycle->{ende} // 0)) {
        $cycle = {
            start => $now,
            ende  => $now + $duration,
            nodes => [keys %{ { map { $_ => 1 } @$nodes } }],
            status => {},
        };
        $cycle->{prioritaet} = $priority if defined $priority;
        $state->{modellzyklus} = $cycle;
        $save->($state);
    }

    my %totals = (erzeugt => 0, uebersprungen => 0, verworfen => 0, dateien => 0);
    my $unassigned = 0;

    my $add = sub {
        my ($result) = @_;
        for my $key (keys %totals) {
            $totals{$key} += $result->{$key} // 0;
        }
        $unassigned += $result->{nicht_zugeordnet} // 0;
    };

    my $finish = sub {
        my $unresolved = 0;
        my $pending_hash = $state->{$pending_collection} // {};
        for my $entry (values %$pending_hash) {
            next unless ref($entry) eq 'HASH' && ref($entry->{job}) eq 'HASH';
            my $job = $entry->{job};
            next unless $job->{model_cycle} eq $cycle->{start};
            next if $entry->{status} eq 'completed' && $entry->{accepted};
            $unresolved++;
        }
        my $unfinished_nodes = 0;
        for my $node (@{$cycle->{nodes}}) {
            my $node_status = $cycle->{status}{$node} // {};
            my $all_phases_done = 1;
            for my $phase ('external', 'hybrid') {
                unless ($node_status->{$phase . '_finished'}) {
                    $all_phases_done = 0;
                    last;
                }
            }
            $unfinished_nodes++ unless $all_phases_done;
        }
        $totals{verworfen} = $unassigned + $unresolved + $unfinished_nodes;
        return \%totals;
    };

    while ($clock->() < $cycle->{ende}) {
        for my $phase ('external', 'hybrid') {
            for my $node (@{$cycle->{nodes}}) {
                last if $clock->() >= $cycle->{ende};
                my $node_state = $cycle->{status}{$node} //= {};
                next if $node_state->{$phase . '_finished'};
                next if $phase eq 'hybrid' && !$node_state->{external_finished};
                my $result = $run_pass->($node, $phase, $cycle->{ende});
                $add->($result);
                return $finish->() if $result->{zeitfenster_abgelaufen};
                if (!$result->{node_nicht_verfuegbar} && ($result->{gestartet} // 1) > 0) {
                    finish_phase($node_state, $phase);
                    $save->($state);
                }
            }
        }

        my $progress = 0;
        my $failed = 0;
        for my $node (@{$cycle->{nodes}}) {
            last if $clock->() >= $cycle->{ende};
            next unless grep { $_ eq $node } @$local_nodes;
            next unless $cycle->{status}{$node}{hybrid_finished};

            my $result = $run_pass->($node, 'local', $cycle->{ende});
            $add->($result);
            $progress += $result->{erzeugt} // 0;
            $failed = 1 if $result->{verworfen} || $result->{node_nicht_verfuegbar};
            return $finish->() if $result->{zeitfenster_abgelaufen};
        }

        unless ($progress) {
            my $pending = 0;
            my $pending_hash = $state->{$pending_collection} // {};
            for my $entry (values %$pending_hash) {
                next unless ref($entry) eq 'HASH' && ref($entry->{job}) eq 'HASH';
                my $job = $entry->{job};
                next unless grep { $_ eq $job->{model_phase} } ('external', 'hybrid', 'local');
                my $failed_at = $entry->{failed_at};
                next unless defined $failed_at && (ref($failed_at) eq '' && ($failed_at =~ /^\d+(?:\.\d+)?$/ || $failed_at =~ /^-?\d+(?:\.\d+)?$/)) && $failed_at !~ /^-?0+\.?0*$/;
                next unless $failed_at >= $cycle->{start};
                $pending = 1;
                last;
            }
            unless ($failed || $pending) {
                last;
            }
            my $remaining = $cycle->{ende} - $clock->();
            last if $remaining <= 0;
            $sleep->(300 < $remaining ? $remaining : 300);
        }
    }

    return $finish->();
}

1;
