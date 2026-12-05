// abstraction-provenance: {"artifact_sha256": "83926cdc0509e8fd9fc6724e0303b519676407fc0d3b61afff2d46d1f8677d4c", "source_sha256": "b8fef3b9f2a5373a9e6ced956f6d1f260a240de0014647dd93e280886e792eb5", "target_language": "java"}
// model_phases.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import java.util.*;
import java.util.concurrent.TimeUnit;

/**
 * Configured translation model chains for each execution phase.
 */
public class ModelPhases {

    private static final Map<String, List<String>> PHASE_MODELS = new HashMap<>();

    static {
        PHASE_MODELS.put("external", Arrays.asList(
                "openrouter/deepseek/deepseek-v4.1-flash-1017",
                "openrouter/z-ai/glm-5.3",
                "openrouter/qwen/qwen3-coder-next",
                "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
                "openai/gpt-6-luna",
                "openrouter/auto"
        ));
        PHASE_MODELS.put("hybrid", Arrays.asList(
                "openrouter/z-ai/glm-5.3",
                "openrouter/deepseek/deepseek-v4.1-flash-1017",
                "openrouter/qwen/qwen3-coder-next",
                "ollama/qwen3-coder:30b",
                "ollama/gemma4:12b",
                "ollama/ministral-3:14b",
                "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
                "openai/gpt-6-luna",
                "openrouter/auto"
        ));
        PHASE_MODELS.put("local", Arrays.asList(
                "ollama/qwen3-coder:30b",
                "ollama/gemma4:12b",
                "ollama/ministral-3:14b",
                "ollama/qwen3:8b",
                "ollama/ministral-3:8b",
                "ollama/gemma4:e4b",
                "ollama/nemotron-3-nano:4b"
        ));
    }

    /**
     * Returns the list of models for the given phase, optionally overridden by a single model.
     *
     * @param phase   the phase name
     * @param override optional override model; if non-null, returns a list containing only this model
     * @return list of model identifiers
     * @throws IllegalArgumentException if phase is unknown
     */
    public static List<String> modelsForPhase(String phase, String override) {
        if (!PHASE_MODELS.containsKey(phase)) {
            throw new IllegalArgumentException("unknown translation phase");
        }
        return override != null ? Collections.singletonList(override) : new ArrayList<>(PHASE_MODELS.get(phase));
    }

    /**
     * Returns the next eligible phase for a node within a single cycle.
     *
     * @param nodeState current state of the node
     * @param cycleEnd  end timestamp of the cycle (in ms since epoch)
     * @param now       current timestamp (in ms since epoch)
     * @return the next phase ("external", "hybrid", "local") or null if cycle has ended
     */
    public static String nextPhase(Map<String, Object> nodeState, long cycleEnd, long now) {
        if (now >= cycleEnd) {
            return null;
        }
        if (!Boolean.TRUE.equals(nodeState.get("external_finished"))) {
            return "external";
        }
        if (!Boolean.TRUE.equals(nodeState.get("hybrid_finished"))) {
            return "hybrid";
        }
        return "local";
    }

    /**
     * Marks an external or hybrid pass as complete, including terminal failure.
     *
     * @param nodeState current state of the node
     * @param phase     the phase to finish
     * @throws IllegalArgumentException if phase is unknown or if hybrid is finished before external
     */
    public static void finishPhase(Map<String, Object> nodeState, String phase) {
        if ("external".equals(phase)) {
            nodeState.put("external_finished", true);
        } else if ("hybrid".equals(phase)) {
            if (!Boolean.TRUE.equals(nodeState.get("external_finished"))) {
                throw new IllegalArgumentException("external phase has not finished");
            }
            nodeState.put("hybrid_finished", true);
        } else if (!"local".equals(phase)) {
            throw new IllegalArgumentException("unknown translation phase");
        }
    }

    /**
     * Determines whether a failed job entry can be retried in the given phase.
     *
     * @param entry   the job entry
     * @param phase   the target phase
     * @param now     current timestamp (in ms since epoch); if null, uses System.currentTimeMillis()
     * @return true if retry is allowed, false otherwise
     */
    public static boolean canRetryFailed(Map<String, Object> entry, String phase, Long now) {
        if (!(entry instanceof Map) || !"failed".equals(entry.get("status"))) {
            return false;
        }
        Object jobObj = entry.get("job");
        if (!(jobObj instanceof Map)) {
            return false;
        }
        Map<String, Object> job = (Map<String, Object>) jobObj;
        String old = (String) job.get("model_phase");
        if (("external".equals(old) && "hybrid".equals(phase)) ||
            ("hybrid".equals(old) && "local".equals(phase))) {
            return true;
        }
        Object failedAtObj = entry.get("failed_at");
        if (!(failedAtObj instanceof Number) || (failedAtObj instanceof Boolean)) {
            return false;
        }
        long failedAt = ((Number) failedAtObj).longValue();
        long nowMs = now != null ? now : System.currentTimeMillis();
        boolean retryableCapacity = "worker_capacity".equals(entry.get("failure_reason"));
        return old != null && old.equals(phase) &&
                ("local".equals(phase) || retryableCapacity) &&
                (nowMs - failedAt >= TimeUnit.MINUTES.toMillis(5));
    }

    /**
     * Callback interface for running a pass for a node in a given phase.
     */
    @FunctionalInterface
    public interface RunPassCallback {
        /**
         * Runs a pass for the given node and phase.
         *
         * @param node       node identifier
         * @param phase      phase name
         * @param cycleEnd   end timestamp of the cycle (in ms since epoch)
         * @return result map with keys like "erzeugt", "uebersprungen", "verworfen", "dateien",
         *         "nicht_zugeordnet", "gestartet", "node_nicht_verfuegbar", "zeitfenster_abgelaufen"
         */
        Map<String, Object> run(String node, String phase, long cycleEnd);
    }

    /**
     * Callback interface for persisting state.
     */
    @FunctionalInterface
    public interface SaveCallback {
        void save(Map<String, Object> state);
    }

    /**
     * Runs a full gateway cycle: external and hybrid passes for all nodes, then local passes for eligible nodes.
     *
     * @param state           shared state map (must be mutable and persistable)
     * @param nodes           list of all node identifiers
     * @param localNodes      list of node identifiers eligible for local phase
     * @param runPass         callback to run a pass
     * @param save            callback to persist state
     * @param clock           time source (in ms); defaults to System::currentTimeMillis
     * @param sleep           sleep implementation; defaults to Thread::sleep
     * @param duration        cycle duration in ms; defaults to 6 hours
     * @param pendingCollection key in state for pending jobs; defaults to "auftraege"
     * @param priority        optional priority value to store in cycle
     * @return totals map with keys "erzeugt", "uebersprungen", "verworfen", "dateien"
     */
    public static Map<String, Long> runGatewayCycle(
            Map<String, Object> state,
            List<String> nodes,
            List<String> localNodes,
            RunPassCallback runPass,
            SaveCallback save,
            Supplier<Long> clock,
            Consumer<Long> sleep,
            long duration,
            String pendingCollection,
            Object priority) {

        if (duration <= 0) {
            throw new IllegalArgumentException("cycle duration must be positive");
        }

        long now = clock.get();
        Map<String, Object> cycle = (Map<String, Object>) state.get("modellzyklus");
        if (!(cycle instanceof Map) || now >= ((Number) cycle.getOrDefault("ende", 0L)).longValue()) {
            cycle = new HashMap<>();
            cycle.put("start", now);
            cycle.put("ende", now + duration);
            cycle.put("nodes", new ArrayList<>(new LinkedHashSet<>(nodes))); // deduplicate while preserving order
            cycle.put("status", new HashMap<>());
            if (priority != null) {
                cycle.put("prioritaet", priority);
            }
            state.put("modellzyklus", cycle);
            save.save(state);
        }

        Map<String, Long> totals = new HashMap<>();
        totals.put("erzeugt", 0L);
        totals.put("uebersprungen", 0L);
        totals.put("verworfen", 0L);
        totals.put("dateien", 0L);
        long unassigned = 0;

        // Helper: accumulate result
        Map<String, Long> finalTotals = totals;
        long[] finalUnassigned = {unassigned};
        Map<String, Object> finalCycle = cycle;

        java.util.function.Consumer<Map<String, Object>> add = result -> {
            for (String key : finalTotals.keySet()) {
                Object val = result.get(key);
                if (val instanceof Number) {
                    finalTotals.put(key, finalTotals.get(key) + ((Number) val).longValue());
                }
            }
            Object unassignedVal = result.get("nicht_zugeordnet");
            if (unassignedVal instanceof Number) {
                finalUnassigned[0] += ((Number) unassignedVal).longValue();
            }
        };

        java.util.function.Supplier<Map<String, Long>> finish = () -> {
            long unresolved = 0;
            Map<String, Object> pending = (Map<String, Object>) state.get(pendingCollection);
            if (pending instanceof Map) {
                for (Object entryObj : pending.values()) {
                    if (!(entryObj instanceof Map)) continue;
                    Map<String, Object> entry = (Map<String, Object>) entryObj;
                    Object jobObj = entry.get("job");
                    if (!(jobObj instanceof Map)) continue;
                    Map<String, Object> job = (Map<String, Object>) jobObj;
                    if (!Objects.equals(job.get("model_cycle"), finalCycle.get("start"))) continue;
                    if (!"completed".equals(entry.get("status")) || !Boolean.TRUE.equals(entry.get("accepted"))) {
                        unresolved++;
                    }
                }
            }

            long unfinishedNodes = 0;
            List<String> cycleNodes = (List<String>) finalCycle.get("nodes");
            Map<String, Object> cycleStatus = (Map<String, Object>) finalCycle.get("status");
            for (String node : cycleNodes) {
                Map<String, Object> nodeState = (Map<String, Object>) cycleStatus.getOrDefault(node, new HashMap<>());
                boolean allFinished = true;
                for (String phase : Arrays.asList("external", "hybrid")) {
                    if (!Boolean.TRUE.equals(nodeState.get(phase + "_finished"))) {
                        allFinished = false;
                        break;
                    }
                }
                if (!allFinished) {
                    unfinishedNodes++;
                }
            }

            long totalVerworfen = finalUnassigned[0] + unresolved + unfinishedNodes;
            finalTotals.put("verworfen", totalVerworfen);
            return finalTotals;
        };

        while (clock.get() < ((Number) finalCycle.get("ende")).longValue()) {
            // External and hybrid phases
            for (String phase : Arrays.asList("external", "hybrid")) {
                for (String node : finalCycle.get("nodes")) {
                    if (clock.get() >= ((Number) finalCycle.get("ende")).longValue()) {
                        return finish.get();
                    }
                    Map<String, Object> nodeState = (Map<String, Object>) finalCycle.get("status");
                    nodeState = (Map<String, Object>) nodeState.computeIfAbsent(node, k -> new HashMap<>());
                    if (Boolean.TRUE.equals(nodeState.get(phase + "_finished"))) {
                        continue;
                    }
                    if ("hybrid".equals(phase) && !Boolean.TRUE.equals(nodeState.get("external_finished"))) {
                        continue;
                    }
                    Map<String, Object> result = runPass.run(node, phase, ((Number) finalCycle.get("ende")).longValue());
                    add.accept(result);
                    if (Boolean.TRUE.equals(result.get("zeitfenster_abgelaufen"))) {
                        return finish.get();
                    }
                    if (!Boolean.TRUE.equals(result.get("node_nicht_verfuegbar")) &&
                            ((Number) result.getOrDefault("gestartet", 1)).longValue() > 0) {
                        finishPhase(nodeState, phase);
                        save.save(state);
                    }
                }
            }

            // Local phase
            long progress = 0;
            boolean failed = false;
            for (String node : finalCycle.get("nodes")) {
                if (clock.get() >= ((Number) finalCycle.get("ende")).longValue()) {
                    break;
                }
                if (!localNodes.contains(node) ||
                        !Boolean.TRUE.equals(((Map<String, Object>) finalCycle.get("status")).getOrDefault(node, new HashMap<>()).get("hybrid_finished"))) {
                    continue;
                }
                Map<String, Object> result = runPass.run(node, "local", ((Number) finalCycle.get("ende")).longValue());
                add.accept(result);
                Object erzeugt = result.get("erzeugt");
                if (erzeugt instanceof Number) {
                    progress += ((Number) erzeugt).longValue();
                }
                if (Boolean.TRUE.equals(result.get("verworfen")) ||
                        Boolean.TRUE.equals(result.get("node_nicht_verfuegbar"))) {
                    failed = true;
                }
                if (Boolean.TRUE.equals(result.get("zeitfenster_abgelaufen"))) {
                    return finish.get();
                }
            }

            if (progress == 0) {
                boolean pending = false;
                Map<String, Object> pendingMap = (Map<String, Object>) state.get(pendingCollection);
                if (pendingMap instanceof Map) {
                    for (Object entryObj : pendingMap.values()) {
                        if (!(entryObj instanceof Map)) continue;
                        Map<String, Object> entry = (Map<String, Object>) entryObj;
                        if (!"failed".equals(entry.get("status"))) continue;
                        Object jobObj = entry.get("job");
                        if (!(jobObj instanceof Map)) continue;
                        Map<String, Object> job = (Map<String, Object>) jobObj;
                        String phase = (String) job.get("model_phase");
                        if (!Arrays.asList("external", "hybrid", "local").contains(phase)) continue;
                        Object failedAtObj = entry.get("failed_at");
                        if (!(failedAtObj instanceof Number) || (failedAtObj instanceof Boolean)) continue;
                        long failedAt = ((Number) failedAtObj).longValue();
                        if (failedAt >= ((Number) finalCycle.get("start")).longValue()) {
                            pending = true;
                            break;
                        }
                    }
                }

                if (!failed && !pending) {
                    break;
                }
                long remaining = ((Number) finalCycle.get("ende")).longValue() - clock.get();
                if (remaining <= 0) {
                    break;
                }
                long sleepMs = Math.min(300_000, remaining);
                sleep.accept(sleepMs);
            }
        }

        return finish.get();
    }

    // Convenience overloads with defaults
    public static Map<String, Long> runGatewayCycle(
            Map<String, Object> state,
            List<String> nodes,
            List<String> localNodes,
            RunPassCallback runPass,
            SaveCallback save) {
        return runGatewayCycle(
                state, nodes, localNodes, runPass, save,
                System::currentTimeMillis,
                t -> {
                    try {
                        Thread.sleep(t);
                    } catch (InterruptedException e) {
                        Thread.currentThread().interrupt();
                    }
                },
                TimeUnit.HOURS.toMillis(6),
                "auftraege",
                null
        );
    }
}
