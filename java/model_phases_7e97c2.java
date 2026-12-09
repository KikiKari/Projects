// abstraction-provenance: {"artifact_sha256": "e913b3818e9cab1319371d937d670e6eae0a1efd8064c12a6e66973469eaab34", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "java"}
// model_phases.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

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
                "openai/gpt-6-luna"
        ));
        PHASE_MODELS.put("hybrid", Arrays.asList(
                "ollama/gemma4:12b",
                "ollama/qwen3.5:9b",
                "openai/gpt-6-luna",
                "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
                "openrouter/auto-code"
        ));
        PHASE_MODELS.put("local", Arrays.asList(
                "ollama/mimo-v2.6:9b",
                "ollama/qwen3.5:9b",
                "ollama/gemma4:12b",
                "ollama/qwen3.5:4b",
                "ollama/gemma4:e4b"
        ));
    }

    /**
     * Returns the list of models for a given phase, optionally overridden by a single model.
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
     * Return the next eligible phase for a node within a single cycle.
     *
     * @param nodeState current state of the node
     * @param cycleEnd  end timestamp of the cycle (in ms since epoch)
     * @param now       current timestamp (in ms since epoch)
     * @return the next phase ("external", "hybrid", "local") or null if cycle ended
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
     * Mark an external or hybrid pass complete, including terminal failure.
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
     * @param entry   the job entry (map with 'status', 'job', 'failed_at', 'failure_reason')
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
        String failureReason = (String) entry.get("failure_reason");
        boolean retryableCapacity = "worker_capacity".equals(failureReason);
        if (!"local".equals(phase) && !retryableCapacity) {
            return false;
        }
        if (!old.equals(phase)) {
            return false;
        }
        Object failedAtObj = entry.get("failed_at");
        if (!(failedAtObj instanceof Number) || failedAtObj instanceof Boolean) {
            return false;
        }
        long failedAt = ((Number) failedAtObj).longValue();
        long currentTime = now != null ? now : System.currentTimeMillis();
        return currentTime - failedAt >= TimeUnit.MINUTES.toMillis(5);
    }

    /**
     * Functional interface for runPass callback.
     */
    @FunctionalInterface
    public interface RunPassCallback {
        Map<String, Object> run(String node, String phase, long cycleEnd);
    }

    /**
     * Functional interface for save callback.
     */
    @FunctionalInterface
    public interface SaveCallback {
        void save(Map<String, Object> state);
    }

    /**
     * Runs a resumable per-node pass, then local passes within the cycle.
     *
     * @param state           global state map
     * @param nodes           list of all nodes
     * @param localNodes      list of nodes eligible for local phase
     * @param runPass         callback to execute a pass; returns result map with keys like 'erzeugt', 'uebersprungen', etc.
     * @param save            callback to persist state after modifications
     * @param clock           supplier of current time in ms (default: System::currentTimeMillis)
     * @param sleep           sleep function (default: Thread::sleep)
     * @param duration        cycle duration in ms (default: 6 hours)
     * @param pendingCollection key for pending jobs in state (default: "auftraege")
     * @param priority        optional priority value to store in cycle
     * @return totals map with final counts
     */
    public static Map<String, Object> runGatewayCycle(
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
            cycle.put("nodes", new ArrayList<>(new LinkedHashSet<>(nodes)));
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
        Map<String, Object> finalTotals = totals;
        long[] finalUnassigned = {unassigned};
        Runnable add = (Runnable & java.io.Serializable) () -> {
            // This lambda must be rewritten to avoid capturing mutable state in a lambda
        };

        // We'll inline the add logic directly below.

        // Helper: finish function
        Map<String, Object> finish = () -> {
            long unresolved = 0;
            Map<String, Object> pending = (Map<String, Object>) state.get(pendingCollection);
            if (pending instanceof Map) {
                for (Object entryObj : pending.values()) {
                    if (!(entryObj instanceof Map)) continue;
                    Map<String, Object> entry = (Map<String, Object>) entryObj;
                    Object jobObj = entry.get("job");
                    if (!(jobObj instanceof Map)) continue;
                    Map<String, Object> job = (Map<String, Object>) jobObj;
                    if (!Objects.equals(job.get("model_cycle"), cycle.get("start"))) continue;
                    if (!"completed".equals(entry.get("status")) || !Boolean.TRUE.equals(entry.get("accepted"))) {
                        unresolved++;
                    }
                }
            }

            long unfinishedNodes = 0;
            List<String> cycleNodes = (List<String>) cycle.get("nodes");
            Map<String, Object> cycleStatus = (Map<String, Object>) cycle.get("status");
            for (String node : cycleNodes) {
                Map<String, Object> nodeState = (Map<String, Object>) cycleStatus.getOrDefault(node, new HashMap<>());
                boolean externalDone = Boolean.TRUE.equals(nodeState.get("external_finished"));
                boolean hybridDone = Boolean.TRUE.equals(nodeState.get("hybrid_finished"));
                if (!(externalDone && hybridDone)) {
                    unfinishedNodes++;
                }
            }

            long totalVerworfen = finalUnassigned[0] + unresolved + unfinishedNodes;
            finalTotals.put("verworfen", totalVerworfen);
            return finalTotals;
        };

        while (clock.get() < ((Number) cycle.get("ende")).longValue()) {
            // External and hybrid phases
            for (String phase : Arrays.asList("external", "hybrid")) {
                for (String node : (List<String>) cycle.get("nodes")) {
                    if (clock.get() >= ((Number) cycle.get("ende")).longValue()) {
                        return finish.apply();
                    }
                    Map<String, Object> nodeState = (Map<String, Object>) cycle.get("status");
                    nodeState = (Map<String, Object>) nodeState.computeIfAbsent(node, k -> new HashMap<>());
                    if (Boolean.TRUE.equals(nodeState.get(phase + "_finished"))) {
                        continue;
                    }
                    if ("hybrid".equals(phase) && !Boolean.TRUE.equals(nodeState.get("external_finished"))) {
                        continue;
                    }
                    Map<String, Object> result = runPass.run(node, phase, ((Number) cycle.get("ende")).longValue());
                    // Accumulate totals
                    for (Map.Entry<String, Object> e : result.entrySet()) {
                        String key = e.getKey();
                        Object val = e.getValue();
                        if (val instanceof Number) {
                            long num = ((Number) val).longValue();
                            switch (key) {
                                case "erzeugt":
                                    totals.merge("erzeugt", num, Long::sum);
                                    break;
                                case "uebersprungen":
                                    totals.merge("uebersprungen", num, Long::sum);
                                    break;
                                case "verworfen":
                                    totals.merge("verworfen", num, Long::sum);
                                    break;
                                case "dateien":
                                    totals.merge("dateien", num, Long::sum);
                                    break;
                                case "nicht_zugeordnet":
                                    finalUnassigned[0] += num;
                                    break;
                            }
                        }
                    }
                    if (Boolean.TRUE.equals(result.get("zeitfenster_abgelaufen"))) {
                        return finish.apply();
                    }
                    if (!Boolean.TRUE.equals(result.get("node_nicht_verfuegbar")) &&
                            ((Number) result.getOrDefault("gestartet", 1)).longValue() > 0) {
                        finishPhase(nodeState, phase);
                        save.save(state);
                    }
                }
            }

            long progress = 0;
            boolean failed = false;
            for (String node : (List<String>) cycle.get("nodes")) {
                if (clock.get() >= ((Number) cycle.get("ende")).longValue()) {
                    break;
                }
                if (!localNodes.contains(node) ||
                        !Boolean.TRUE.equals(((Map<String, Object>) cycle.get("status")).getOrDefault(node, new HashMap<>()).get("hybrid_finished"))) {
                    continue;
                }
                Map<String, Object> result = runPass.run(node, "local", ((Number) cycle.get("ende")).longValue());
                for (Map.Entry<String, Object> e : result.entrySet()) {
                    String key = e.getKey();
                    Object val = e.getValue();
                    if (val instanceof Number) {
                        long num = ((Number) val).longValue();
                        switch (key) {
                            case "erzeugt":
                                totals.merge("erzeugt", num, Long::sum);
                                progress += num;
                                break;
                            case "verworfen":
                                totals.merge("verworfen", num, Long::sum);
                                failed = true;
                                break;
                            case "uebersprungen":
                                totals.merge("uebersprungen", num, Long::sum);
                                break;
                            case "dateien":
                                totals.merge("dateien", num, Long::sum);
                                break;
                            case "nicht_zugeordnet":
                                finalUnassigned[0] += num;
                                break;
                        }
                    }
                }
                if (Boolean.TRUE.equals(result.get("zeitfenster_abgelaufen"))) {
                    return finish.apply();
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
                        if (!(failedAtObj instanceof Number) || failedAtObj instanceof Boolean) continue;
                        long failedAt = ((Number) failedAtObj).longValue();
                        if (failedAt >= ((Number) cycle.get("start")).longValue()) {
                            pending = true;
                            break;
                        }
                    }
                }
                if (!failed && !pending) {
                    break;
                }
                long remaining = ((Number) cycle.get("ende")).longValue() - clock.get();
                if (remaining <= 0) {
                    break;
                }
                long sleepMs = Math.min(300_000, remaining);
                sleep.accept(sleepMs);
            }
        }

        return finish.apply();
    }

    // Convenience overloads for default parameters
    public static Map<String, Object> runGatewayCycle(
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

    public static Map<String, Object> runGatewayCycle(
            Map<String, Object> state,
            List<String> nodes,
            List<String> localNodes,
            RunPassCallback runPass,
            SaveCallback save,
            long duration) {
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
                duration,
                "auftraege",
                null
        );
    }

    public static Map<String, Object> runGatewayCycle(
            Map<String, Object> state,
            List<String> nodes,
            List<String> localNodes,
            RunPassCallback runPass,
            SaveCallback save,
            long duration,
            String pendingCollection) {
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
                duration,
                pendingCollection,
                null
        );
    }

    // Functional interfaces
    @FunctionalInterface
    public interface Supplier<T> {
        T get();
    }

    @FunctionalInterface
    public interface Consumer<T> {
        void accept(T t);
    }

    @FunctionalInterface
    public interface Function<T, R> {
        R apply(T t);
    }
}
