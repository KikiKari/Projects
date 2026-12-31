#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "27308f8dc14a6d910985f9523c6724bf9a1f6f44cc9edc08b75a151a1b9bedec", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "shell"}
# model_phases.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

declare -A PHASE_MODELS=(
    ["external"]="openrouter/deepseek/deepseek-v4.1-flash-1017 openrouter/z-ai/glm-5.3 openrouter/qwen/qwen3-coder-next openrouter/nvidia/nemotron-3-ultra-550b-a55b:free openai/gpt-6-luna"
    ["hybrid"]="ollama/gemma4:12b ollama/qwen3.5:9b openai/gpt-6-luna openrouter/nvidia/nemotron-3-ultra-550b-a55b:free openrouter/auto-code"
    ["local"]="ollama/mimo-v2.6:9b ollama/qwen3.5:9b ollama/gemma4:12b ollama/qwen3.5:4b ollama/gemma4:e4b"
)

models_for_phase() {
    local phase="$1"
    local override="${2:-}"
    if [[ -z "${PHASE_MODELS[$phase]:-}" ]]; then
        printf 'unknown translation phase\n' >&2
        return 1
    fi
    if [[ -n "$override" ]]; then
        printf '%s\n' "$override"
    else
        printf '%s\n' "${PHASE_MODELS[$phase]}"
    fi
}

next_phase() {
    local -n node_state="$1"
    local cycle_end="$2"
    local now="$3"
    if (( now >= cycle_end )); then
        printf '\n'
        return 0
    fi
    if [[ "${node_state[external_finished]:-0}" != "1" ]]; then
        printf 'external\n'
    elif [[ "${node_state[hybrid_finished]:-0}" != "1" ]]; then
        printf 'hybrid\n'
    else
        printf 'local\n'
    fi
}

finish_phase() {
    local -n node_state="$1"
    local phase="$2"
    case "$phase" in
        external)
            node_state[external_finished]=1
            ;;
        hybrid)
            if [[ "${node_state[external_finished]:-0}" != "1" ]]; then
                printf 'external phase has not finished\n' >&2
                return 1
            fi
            node_state[hybrid_finished]=1
            ;;
        local)
            ;;
        *)
            printf 'unknown translation phase\n' >&2
            return 1
            ;;
    esac
}

can_retry_failed() {
    local -n entry="$1"
    local phase="$2"
    local now="${3:-$(date +%s)}"
    if [[ "${entry[status]:-}" != "failed" ]]; then
        return 1
    fi
    local old="${entry[job_model_phase]:-}"
    if [[ -z "$old" ]]; then
        return 1
    fi
    if [[ "$old" == "external" && "$phase" == "hybrid" ]] || [[ "$old" == "hybrid" && "$phase" == "local" ]]; then
        return 0
    fi
    local failed_at="${entry[failed_at]:-}"
    if [[ ! "$failed_at" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
        return 1
    fi
    local retryable_capacity=0
    if [[ "${entry[failure_reason]:-}" == "worker_capacity" ]]; then
        retryable_capacity=1
    fi
    local diff
    diff=$(awk "BEGIN {print $now - $failed_at}")
    if [[ "$old" == "$phase" ]] && [[ "$phase" == "local" || $retryable_capacity -eq 1 ]] && (( $(awk "BEGIN {print ($diff >= 300)}") )); then
        return 0
    fi
    return 1
}

_state_get() {
    local -n state="$1"
    local key="$2"
    printf '%s\n' "${state[$key]:-}"
}

_state_set() {
    local -n state="$1"
    local key="$2"
    local value="$3"
    state[$key]="$value"
}

_state_unset_prefix() {
    local -n state="$1"
    local prefix="$2"
    local key
    for key in "${!state[@]}"; do
        if [[ "$key" == "$prefix"* ]]; then
            unset "state[$key]"
        fi
    done
}

_state_keys_with_prefix() {
    local -n state="$1"
    local prefix="$2"
    local key
    for key in "${!state[@]}"; do
        if [[ "$key" == "$prefix"* ]]; then
            printf '%s\n' "$key"
        fi
    done
}

run_gateway_cycle() {
    local -n state="$1"
    local -n nodes="$2"
    local -n local_nodes="$3"
    local run_pass_func="$4"
    local save_func="$5"
    local clock_func="${6:-date +%s}"
    local sleep_func="${7:-sleep}"
    local duration="${8:-21600}"
    local pending_collection="${9:-auftraege}"
    local priority="${10:-}"

    if (( duration <= 0 )); then
        printf 'cycle duration must be positive\n' >&2
        return 1
    fi

    local now
    now=$($clock_func)

    local cycle_start cycle_end
    if [[ -z "${state[modellzyklus_start]:-}" ]] || (( now >= ${state[modellzyklus_ende]:-0} )); then
        cycle_start=$now
        cycle_end=$((now + duration))
        _state_set state modellzyklus_start "$cycle_start"
        _state_set state modellzyklus_ende "$cycle_end"
        _state_set state modellzyklus_nodes "${nodes[*]}"
        _state_unset_prefix state "modellzyklus_status_"
        if [[ -n "$priority" ]]; then
            _state_set state modellzyklus_prioritaet "$priority"
        fi
        $save_func state
    else
        cycle_start=${state[modellzyklus_start]}
        cycle_end=${state[modellzyklus_ende]}
    fi

    local erzeugt=0 uebersprungen=0 verworfen=0 dateien=0
    local unassigned=0

    add_result() {
        local -n result="$1"
        erzeugt=$((erzeugt + ${result[erzeugt]:-0}))
        uebersprungen=$((uebersprungen + ${result[uebersprungen]:-0}))
        verworfen=$((verworfen + ${result[verworfen]:-0}))
        dateien=$((dateien + ${result[dateien]:-0}))
        unassigned=$((unassigned + ${result[nicht_zugeordnet]:-0}))
    }

    finish_cycle() {
        local unresolved=0
        local key entry_id field
        declare -A entry_status entry_job_model_cycle entry_accepted
        for key in $(_state_keys_with_prefix state "${pending_collection}_"); do
            entry_id="${key#${pending_collection}_}"
            entry_id="${entry_id%%_*}"
            field="${key#${pending_collection}_${entry_id}_}"
            case "$field" in
                status) entry_status[$entry_id]="${state[$key]}" ;;
                job_model_cycle) entry_job_model_cycle[$entry_id]="${state[$key]}" ;;
                accepted) entry_accepted[$entry_id]="${state[$key]}" ;;
            esac
        done
        for entry_id in "${!entry_status[@]}"; do
            if [[ "${entry_job_model_cycle[$entry_id]:-}" == "$cycle_start" ]] && \
               [[ "${entry_status[$entry_id]}" != "completed" || "${entry_accepted[$entry_id]:-0}" != "1" ]]; then
                ((unresolved++))
            fi
        done

        local unfinished_nodes=0
        local node
        for node in "${nodes[@]}"; do
            local ext_fin hyb_fin
            ext_fin=$(_state_get state "modellzyklus_status_${node}_external_finished")
            hyb_fin=$(_state_get state "modellzyklus_status_${node}_hybrid_finished")
            if [[ "$ext_fin" != "1" || "$hyb_fin" != "1" ]]; then
                ((unfinished_nodes++))
            fi
        done

        verworfen=$((unassigned + unresolved + unfinished_nodes))
        printf 'erzeugt=%d uebersprungen=%d verworfen=%d dateien=%d\n' "$erzeugt" "$uebersprungen" "$verworfen" "$dateien"
    }

    local node phase node_state_key result_key result_val
    declare -A node_state result
    while (( $($clock_func) < cycle_end )); do
        for phase in external hybrid; do
            for node in "${nodes[@]}"; do
                if (( $($clock_func) >= cycle_end )); then
                    finish_cycle
                    return 0
                fi
                node_state_key="modellzyklus_status_${node}_"
                node_state[external_finished]=$(_state_get state "${node_state_key}external_finished")
                node_state[hybrid_finished]=$(_state_get state "${node_state_key}hybrid_finished")
                if [[ "${node_state[${phase}_finished]:-0}" == "1" ]]; then
                    continue
                fi
                if [[ "$phase" == "hybrid" && "${node_state[external_finished]:-0}" != "1" ]]; then
                    continue
                fi
                result=()
                eval "$run_pass_func \"$node\" \"$phase\" \"$cycle_end\" result"
                add_result result
                if [[ "${result[zeitfenster_abgelaufen]:-0}" == "1" ]]; then
                    finish_cycle
                    return 0
                fi
                if [[ "${result[node_nicht_verfuegbar]:-0}" != "1" && "${result[gestartet]:-1}" -gt 0 ]]; then
                    finish_phase node_state "$phase"
                    _state_set state "${node_state_key}${phase}_finished" "1"
                    $save_func state
                fi
            done
        done

        local progress=0 failed=0
        for node in "${nodes[@]}"; do
            if (( $($clock_func) >= cycle_end )); then
                break
            fi
            local is_local=0
            for ln in "${local_nodes[@]}"; do
                if [[ "$ln" == "$node" ]]; then
                    is_local=1
                    break
                fi
            done
            if (( ! is_local )); then
                continue
            fi
            node_state_key="modellzyklus_status_${node}_"
            node_state[hybrid_finished]=$(_state_get state "${node_state_key}hybrid_finished")
            if [[ "${node_state[hybrid_finished]:-0}" != "1" ]]; then
                continue
            fi
            result=()
            eval "$run_pass_func \"$node\" \"local\" \"$cycle_end\" result"
            add_result result
            progress=$((progress + ${result[erzeugt]:-0}))
            if [[ "${result[verworfen]:-0}" -gt 0 || "${result[node_nicht_verfuegbar]:-0}" == "1" ]]; then
                failed=1
            fi
            if [[ "${result[zeitfenster_abgelaufen]:-0}" == "1" ]]; then
                finish_cycle
                return 0
            fi
        done

        if (( progress == 0 )); then
            local pending=0
            declare -A entry_status entry_job_model_phase entry_failed_at
            for key in $(_state_keys_with_prefix state "${pending_collection}_"); do
                entry_id="${key#${pending_collection}_}"
                entry_id="${entry_id%%_*}"
                field="${key#${pending_collection}_${entry_id}_}"
                case "$field" in
                    status) entry_status[$entry_id]="${state[$key]}" ;;
                    job_model_phase) entry_job_model_phase[$entry_id]="${state[$key]}" ;;
                    failed_at) entry_failed_at[$entry_id]="${state[$key]}" ;;
                esac
            done
            for entry_id in "${!entry_status[@]}"; do
                if [[ "${entry_status[$entry_id]}" == "failed" ]] && \
                   [[ "${entry_job_model_phase[$entry_id]}" =~ ^(external|hybrid|local)$ ]] && \
                   [[ "${entry_failed_at[$entry_id]:-}" =~ ^[0-9]+(\.[0-9]+)?$ ]] && \
                   (( $(awk "BEGIN {print (${entry_failed_at[$entry_id]} >= $cycle_start)}") )); then
                    pending=1
                    break
                fi
            done
            if (( ! failed && ! pending )); then
                break
            fi
            local remaining=$((cycle_end - $($clock_func)))
            if (( remaining <= 0 )); then
                break
            fi
            if (( remaining > 300 )); then
                remaining=300
            fi
            $sleep_func "$remaining"
        fi
    done
    finish_cycle
}
