#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "60dbe0ac8d191c80f7c86d1a6d239aa7f7124efdfb5b242c3aa1db28fea0c973", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "javascript"}
// model_phases.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

"use strict";

const PHASE_MODELS = {
    external: [
        "openrouter/deepseek/deepseek-v4.1-flash-1017",
        "openrouter/z-ai/glm-5.3",
        "openrouter/qwen/qwen3-coder-next",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openai/gpt-6-luna",
    ],
    hybrid: [
        "ollama/gemma4:12b", "ollama/qwen3.5:9b",
        "openai/gpt-6-luna",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openrouter/auto-code",
    ],
    local: [
        "ollama/mimo-v2.6:9b", "ollama/qwen3.5:9b", "ollama/gemma4:12b",
        "ollama/qwen3.5:4b", "ollama/gemma4:e4b",
    ],
};

function modelsForPhase(phase, override = null) {
    if (!(phase in PHASE_MODELS)) {
        throw new Error("unknown translation phase");
    }
    return override ? [override] : [...PHASE_MODELS[phase]];
}

function nextPhase(nodeState, cycleEnd, now) {
    if (now >= cycleEnd) {
        return null;
    }
    if (!nodeState.external_finished) {
        return "external";
    }
    if (!nodeState.hybrid_finished) {
        return "hybrid";
    }
    return "local";
}

function finishPhase(nodeState, phase) {
    if (phase === "external") {
        nodeState.external_finished = true;
    } else if (phase === "hybrid") {
        if (!nodeState.external_finished) {
            throw new Error("external phase has not finished");
        }
        nodeState.hybrid_finished = true;
    } else if (phase !== "local") {
        throw new Error("unknown translation phase");
    }
}

function canRetryFailed(entry, phase, now = null) {
    if (!entry || typeof entry !== "object" || entry.status !== "failed") {
        return false;
    }
    const job = entry.job;
    if (!job || typeof job !== "object") {
        return false;
    }
    const old = job.model_phase;
    if ((old === "external" && phase === "hybrid") ||
        (old === "hybrid" && phase === "local")) {
        return true;
    }
    const failedAt = entry.failed_at;
    const retryableCapacity = entry.failure_reason === "worker_capacity";
    const currentTime = now !== null ? now : Date.now() / 1000;
    return old === phase &&
        (phase === "local" || retryableCapacity) &&
        typeof failedAt === "number" &&
        !Number.isNaN(failedAt) &&
        currentTime - failedAt >= 300;
}

function runGatewayCycle(state, nodes, localNodes, runPass, save, {
    clock = () => Date.now() / 1000,
    sleep = (ms) => new Promise(resolve => setTimeout(resolve, ms)),
    duration = 6 * 60 * 60,
    pendingCollection = "auftraege",
    priority = null,
} = {}) {
    if (duration <= 0) {
        throw new Error("cycle duration must be positive");
    }
    const now = clock();
    let cycle = state.modellzyklus;
    if (!cycle || typeof cycle !== "object" || now >= (cycle.ende || 0)) {
        const uniqueNodes = [...new Set(nodes)];
        cycle = {
            start: now,
            ende: now + duration,
            nodes: uniqueNodes,
            status: {},
        };
        if (priority !== null) {
            cycle.prioritaet = priority;
        }
        state.modellzyklus = cycle;
        save(state);
    }
    const totals = { erzeugt: 0, uebersprungen: 0, verworfen: 0, dateien: 0 };
    let unassigned = 0;
    function add(result) {
        for (const key of Object.keys(totals)) {
            totals[key] += result[key] || 0;
        }
        unassigned += result.nicht_zugeordnet || 0;
    }
    async function finish() {
        let unresolved = 0;
        const pending = state[pendingCollection] || {};
        for (const entry of Object.values(pending)) {
            if (!entry || typeof entry !== "object" || !entry.job || typeof entry.job !== "object") {
                continue;
            }
            const job = entry.job;
            if (job.model_cycle !== cycle.start) {
                continue;
            }
            if (entry.status !== "completed" || !entry.accepted) {
                unresolved += 1;
            }
        }
        let unfinishedNodes = 0;
        for (const node of cycle.nodes) {
            const nodeStatus = cycle.status[node] || {};
            if (!nodeStatus.external_finished || !nodeStatus.hybrid_finished) {
                unfinishedNodes += 1;
            }
        }
        totals.verworfen = unassigned + unresolved + unfinishedNodes;
        return totals;
    }

    async function runCycle() {
        while (clock() < cycle.ende) {
            for (const phase of ["external", "hybrid"]) {
                for (const node of cycle.nodes) {
                    if (clock() >= cycle.ende) {
                        return await finish();
                    }
                    const nodeState = cycle.status[node] || (cycle.status[node] = {});
                    if (nodeState[phase + "_finished"]) {
                        continue;
                    }
                    if (phase === "hybrid" && !nodeState.external_finished) {
                        continue;
                    }
                    const result = await runPass(node, phase, cycle.ende);
                    add(result);
                    if (result.zeitfenster_abgelaufen) {
                        return await finish();
                    }
                    if (!result.node_nicht_verfuegbar && (result.gestartet || 1) > 0) {
                        finishPhase(nodeState, phase);
                        save(state);
                    }
                }
            }
            let progress = 0;
            let failed = false;
            for (const node of cycle.nodes) {
                if (clock() >= cycle.ende) {
                    break;
                }
                if (!localNodes.includes(node) || !(cycle.status[node] || {}).hybrid_finished) {
                    continue;
                }
                const result = await runPass(node, "local", cycle.ende);
                add(result);
                progress += result.erzeugt || 0;
                failed = failed || !!(result.verworfen || result.node_nicht_verfuegbar);
                if (result.zeitfenster_abgelaufen) {
                    return await finish();
                }
            }
            if (!progress) {
                const pending = state[pendingCollection] || {};
                const hasPendingFailed = Object.values(pending).some(entry => {
                    if (!entry || typeof entry !== "object" || entry.status !== "failed") {
                        return false;
                    }
                    const job = entry.job;
                    if (!job || typeof job !== "object") {
                        return false;
                    }
                    const modelPhase = job.model_phase;
                    if (!["external", "hybrid", "local"].includes(modelPhase)) {
                        return false;
                    }
                    const failedAt = entry.failed_at;
                    return typeof failedAt === "number" && !Number.isNaN(failedAt) && failedAt >= cycle.start;
                });
                if (!failed && !hasPendingFailed) {
                    break;
                }
                const remaining = cycle.ende - clock();
                if (remaining <= 0) {
                    break;
                }
                await sleep(Math.min(300, remaining) * 1000);
            }
        }
        return await finish();
    }

    return runCycle();
}

module.exports = {
    PHASE_MODELS,
    modelsForPhase,
    nextPhase,
    finishPhase,
    canRetryFailed,
    runGatewayCycle,
};
