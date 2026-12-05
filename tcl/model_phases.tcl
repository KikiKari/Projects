#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "87e0b63f9567aece54fa4fd2d546304e5704d4af769bcc6df8ec478a6acd5ff6", "source_sha256": "b8fef3b9f2a5373a9e6ced956f6d1f260a240de0014647dd93e280886e792eb5", "target_language": "tcl"}
# model_phases.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Configured translation model chains for each execution phase.

package require Tcl 8.6

array set PHASE_MODELS {
    external {
        openrouter/deepseek/deepseek-v4.1-flash-1017
        openrouter/z-ai/glm-5.3
        openrouter/qwen/qwen3-coder-next
        openrouter/nvidia/nemotron-3-ultra-550b-a55b:free
        openai/gpt-6-luna
        openrouter/auto
    }
    hybrid {
        openrouter/z-ai/glm-5.3
        openrouter/deepseek/deepseek-v4.1-flash-1017
        openrouter/qwen/qwen3-coder-next
        ollama/qwen3-coder:30b
        ollama/gemma4:12b
        ollama/ministral-3:14b
        openrouter/nvidia/nemotron-3-ultra-550b-a55b:free
        openai/gpt-6-luna
        openrouter/auto
    }
    local {
        ollama/qwen3-coder:30b
        ollama/gemma4:12b
        ollama/ministral-3:14b
        ollama/qwen3:8b
        ollama/ministral-3:8b
        ollama/gemma4:e4b
        ollama/nemotron-3-nano:4b
    }
}

proc models_for_phase {phase {override {}}} {
    global PHASE_MODELS
    if {![info exists PHASE_MODELS($phase)]} {
        error "unknown translation phase"
    }
    if {$override ne {}} {
        return [list $override]
    } else {
        return $PHASE_MODELS($phase)
    }
}

proc next_phase {node_state cycle_end now} {
    if {$now >= $cycle_end} {
        return {}
    }
    if {![dict exists $node_state external_finished] || ![dict get $node_state external_finished]} {
        return external
    }
    if {![dict exists $node_state hybrid_finished] || ![dict get $node_state hybrid_finished]} {
        return hybrid
    }
    return local
}

proc finish_phase {node_state phase} {
    if {$phase eq "external"} {
        dict set node_state external_finished 1
    } elseif {$phase eq "hybrid"} {
        if {![dict exists $node_state external_finished] || ![dict get $node_state external_finished]} {
            error "external phase has not finished"
        }
        dict set node_state hybrid_finished 1
    } elseif {$phase ne "local"} {
        error "unknown translation phase"
    }
}

proc can_retry_failed {entry phase {now {}}} {
    if {![dict exists $entry status] || [dict get $entry status] ne "failed"} {
        return 0
    }
    if {![dict exists $entry job]} {
        return 0
    }
    set job [dict get $entry job]
    if {![dict exists $job model_phase]} {
        return 0
    }
    set old [dict get $job model_phase]
    if {($old eq "external" && $phase eq "hybrid") || ($old eq "hybrid" && $phase eq "local")} {
        return 1
    }
    if {$old ne $phase} {
        return 0
    }
    if {$phase ne "local"} {
        if {![dict exists $entry failure_reason] || [dict get $entry failure_reason] ne "worker_capacity"} {
            return 0
        }
    }
    if {![dict exists $entry failed_at]} {
        return 0
    }
    set failed_at [dict get $entry failed_at]
    if {![string is double -strict $failed_at] && ![string is integer -strict $failed_at]} {
        return 0
    }
    if {[string is boolean -strict $failed_at]} {
        return 0
    }
    if {$now eq {}} {
        set now [clock seconds]
    }
    return [expr {int($now - $failed_at) >= 300}]
}

proc run_gateway_cycle {state nodes local_nodes run_pass save args} {
    # Parse named arguments
    set defaults {
        clock clock_seconds
        sleep clock_sleep
        duration [expr {6 * 60 * 60}]
        pending_collection auftraege
        priority {}
    }
    array set params $defaults
    array set params $args

    if {$params(duration) <= 0} {
        error "cycle duration must be positive"
    }

    set now [$params(clock)]
    set cycle [dict get $state modellzyklus {}]
    if {![dict exists $cycle] || $now >= [dict get $cycle ende 0]} {
        set cycle [dict create \
            start $now \
            ende [expr {$now + $params(duration)}] \
            nodes [lsort -unique $nodes] \
            status [dict create]]
        if {$params(priority) ne {}} {
            dict lappend cycle prioritaet $params(priority)
        }
        dict set state modellzyklus $cycle
        $save $state
    }

    array set totals {
        erzeugt 0
        uebersprungen 0
        verworfen 0
        dateien 0
    }
    set unassigned 0

    proc add {result} {
        global totals unassigned
        foreach key {erzeugt uebersprungen verworfen dateien} {
            if {[dict exists $result $key]} {
                incr totals($key) [dict get $result $key]
            }
        }
        if {[dict exists $result nicht_zugeordnet]} {
            incr unassigned [dict get $result nicht_zugeordnet]
        }
    }

    proc finish {} {
        global state pending_collection cycle totals unassigned
        set unresolved 0
        set pendingDict [dict get $state $pending_collection {}]
        foreach {key entry} $pendingDict {
            if {![dict exists $entry status] || ![dict exists $entry job]} {
                continue
            }
            set job [dict get $entry job]
            if {![dict exists $job model_cycle] || [dict get $job model_cycle] ne [dict get $cycle start]} {
                continue
            }
            if {[dict get $entry status] ne "completed" || ![dict exists $entry accepted]} {
                incr unresolved
            }
        }
        set unfinished_nodes 0
        foreach node [dict get $cycle nodes] {
            set node_status [dict get $cycle status $node {}]
            set ext_fin [dict exists $node_status external_finished]
            set hyb_fin [dict exists $node_status hybrid_finished]
            if {!($ext_fin && [dict get $node_status external_finished]) || !($hyb_fin && [dict get $node_status hybrid_finished])} {
                incr unfinished_nodes
            }
        }
        dict set totals verworfen [expr {$unassigned + $unresolved + $unfinished_nodes}]
        return [array get totals]
    }

    while {[$params(clock)] < [dict get $cycle ende]} {
        foreach phase {external hybrid} {
            foreach node [dict get $cycle nodes] {
                if {[$params(clock)] >= [dict get $cycle ende]} {
                    return [finish]
                }
                set node_state [dict get $cycle status $node {}]
                if {[dict exists $node_state ${phase}_finished] && [dict get $node_state ${phase}_finished]} {
                    continue
                }
                if {$phase eq "hybrid" && (!([dict exists $node_state external_finished]) || ![dict get $node_state external_finished])} {
                    continue
                }
                set result [$run_pass $node $phase [dict get $cycle ende]]
                add $result
                if {[dict exists $result zeitfenster_abgelaufen]} {
                    return [finish]
                }
                if {![dict exists $result node_nicht_verfuegbar] && [dict get $result gestartet 1] > 0} {
                    finish_phase $node_state $phase
                    $save $state
                }
            }
        }

        set progress 0
        set failed 0
        foreach node [dict get $cycle nodes] {
            if {[$params(clock)] >= [dict get $cycle ende]} {
                break
            }
            if {[lsearch -exact $local_nodes $node] < 0} {
                continue
            }
            set node_status [dict get $cycle status $node {}]
            if {!([dict exists $node_status hybrid_finished] && [dict get $node_status hybrid_finished])} {
                continue
            }
            set result [$run_pass $node local [dict get $cycle ende]]
            add $result
            if {[dict exists $result erzeugt]} {
                incr progress [dict get $result erzeugt]
            }
            if {[dict exists $result verworfen] || [dict exists $result node_nicht_verfuegbar]} {
                set failed 1
            }
            if {[dict exists $result zeitfenster_abgelaufen]} {
                return [finish]
            }
        }

        if {$progress == 0} {
            set pending 0
            set pendingDict [dict get $state $params(pending_collection) {}]
            foreach {key entry} $pendingDict {
                if {![dict exists $entry status] || ![dict exists $entry job] || ![dict exists $entry failed_at]} {
                    continue
                }
                set job [dict get $entry job]
                if {![dict exists $job model_phase]} {
                    continue
                }
                set phase [dict get $job model_phase]
                if {[lsearch -exact {external hybrid local} $phase] < 0} {
                    continue
                }
                set failed_at [dict get $entry failed_at]
                if {![string is double -strict $failed_at] && ![string is integer -strict $failed_at]} {
                    continue
                }
                if {[string is boolean -strict $failed_at]} {
                    continue
                }
                if {[dict get $entry status] ne "failed"} {
                    continue
                }
                if {$failed_at < [dict get $cycle start]} {
                    continue
                }
                set pending 1
                break
            }

            if {!($failed || $pending)} {
                break
            }
            set remaining [expr {[dict get $cycle ende] - [$params(clock)]}]
            if {$remaining <= 0} {
                break
            }
            set delay [expr {min(300, $remaining)}]
            $params(sleep) $delay
        }
    }

    return [finish]
}

# Helper for clock_sleep (Tcl 8.6 does not have built-in sleep)
proc clock_sleep {seconds} {
    after [expr {int($seconds * 1000)}]
    vwait forever
}

# Helper for clock_seconds
proc clock_seconds {} {
    return [clock seconds]
}
