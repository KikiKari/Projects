// abstraction-provenance: {"artifact_sha256": "15e520e81eff34ecd30291fa9246346590048d6f8f71e5a050b5403a6d932640", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "java"}
// spawn_agent.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import com.google.gson.*;

public class SpawnAgent {
    private static final List<String> MODELS = loadModels();

    /**
     * Sub-Agent spawner - Einfache CLI für sessions_spawn
     */

    public static List<String> loadModels() {
        String configPathStr = System.getenv().getOrDefault("OPENCLAW_CONFIG", "/home/openclaw/.openclaw/openclaw.json");
        Path configPath = Paths.get(configPathStr);
        try {
            String content = Files.readString(configPath);
            JsonObject config = JsonParser.parseString(content).getAsJsonObject();
            JsonObject modelConfig = config.getAsJsonObject("agents").getAsJsonObject("defaults").getAsJsonObject("model");
            String primary = modelConfig.get("primary").getAsString();
            JsonArray fallbacks = modelConfig.getAsJsonArray("fallbacks");

            List<String> candidates = new ArrayList<>();
            candidates.add(primary);
            for (JsonElement fallback : fallbacks) {
                candidates.add(fallback.getAsString());
            }

            LinkedHashSet<String> modelsSet = new LinkedHashSet<>();
            for (String model : candidates) {
                if (model != null && !model.isEmpty() && !model.startsWith("anthropic/")) {
                    modelsSet.add(model);
                }
            }
            List<String> models = new ArrayList<>(modelsSet);

            if (models.isEmpty()) {
                throw new RuntimeException("Keine allgemein verfügbaren Modelle in " + configPath);
            }
            return models;
        } catch (IOException | JsonSyntaxException | NullPointerException e) {
            throw new RuntimeException("Modellkonfiguration kann nicht geladen werden: " + configPath + ": " + e.getMessage(), e);
        }
    }

    static class SubAgentSpawner {
        /**
         * Erstellt Konfiguration für sessions_spawn
         */
        public static Map<String, Object> getSpawnConfig(
                String task,
                String label,
                String model,
                String thinking,
                Integer timeout,
                boolean thread,
                String mode) {

            Map<String, Object> config = new HashMap<>();
            config.put("task", task);

            if (label != null) {
                config.put("label", label);
            }
            if (model != null && MODELS.contains(model)) {
                config.put("model", model);
            }
            if (thinking != null) {
                config.put("thinking", thinking);
            }
            if (timeout != null) {
                config.put("runTimeoutSeconds", timeout);
            }
            if (thread) {
                config.put("thread", true);
                if ("run".equals(mode)) {
                    config.put("mode", "session"); // thread requires session mode
                }
            } else {
                config.put("mode", mode);
            }

            return config;
        }

        /**
         * Gibt das equivalente Tool-Kommando aus
         */
        public static void printSpawnCommand(Map<String, Object> config) {
            System.out.println("\n🛠️  Tool-Aufruf:");
            System.out.println("=".repeat(50));
            System.out.println("sessions_spawn(");
            for (Map.Entry<String, Object> entry : config.entrySet()) {
                Object value = entry.getValue();
                if (value instanceof String) {
                    System.out.println("    " + entry.getKey() + "=\"" + value + "\"");
                } else {
                    System.out.println("    " + entry.getKey() + "=" + value);
                }
            }
            System.out.println(")");
            System.out.println("=".repeat(50));
        }

        /**
         * Gibt das equivalente Slash-Kommando aus
         */
        public static void printSlashCommand(Map<String, Object> config) {
            String task = (String) config.getOrDefault("task", "");
            String label = (String) config.getOrDefault("label", "agent");
            String model = (String) config.getOrDefault("model", "");

            String cmd = "/subagents spawn " + label + " \"" + task + "\"";
            if (!model.isEmpty()) {
                cmd += " --model " + model;
            }
            if (config.containsKey("thinking")) {
                cmd += " --thinking " + config.get("thinking");
            }

            System.out.println("\n💬 Slash Command:");
            System.out.println("=".repeat(50));
            System.out.println(cmd);
            System.out.println("=".repeat(50));
        }
    }

    public static void main(String[] args) {
        if (args.length == 0) {
            printHelp();
            return;
        }

        Map<String, String> parsedArgs = parseArgs(args);

        if (parsedArgs.containsKey("help")) {
            printHelp();
            return;
        }

        String task = parsedArgs.get("task");
        if (task == null || task.isEmpty()) {
            System.err.println("Fehler: --task/-t ist erforderlich");
            System.exit(1);
            return;
        }

        String label = parsedArgs.get("label");
        String model = parsedArgs.get("model");
        String thinking = parsedArgs.get("thinking");
        int timeout = parseIntWithDefault(parsedArgs.get("timeout"), 900);
        boolean thread = "true".equals(parsedArgs.get("thread"));
        String mode = parsedArgs.getOrDefault("mode", "run");
        String output = parsedArgs.getOrDefault("output", "tool");

        Map<String, Object> config = SubAgentSpawner.getSpawnConfig(
                task, label, model, thinking, timeout, thread, mode
        );

        Gson gson = new GsonBuilder().setPrettyPrinting().create();
        System.out.println("✅ Sub-Agent Konfiguration:");
        System.out.println(gson.toJson(config));

        switch (output) {
            case "tool":
                SubAgentSpawner.printSpawnCommand(config);
                break;
            case "slash":
                SubAgentSpawner.printSlashCommand(config);
                break;
            case "json":
                System.out.println("\n📄 JSON:");
                System.out.println(gson.toJson(config));

                String fileName = "subagent_" + (config.containsKey("label") ? config.get("label") : "spawn") + ".json";
                Path outputPath = Paths.get("/tmp", fileName);
                try (FileWriter writer = new FileWriter(outputPath.toFile())) {
                    gson.toJson(config, writer);
                    System.out.println("💾 Gespeichert: " + outputPath);
                } catch (IOException e) {
                    System.err.println("Fehler beim Speichern: " + e.getMessage());
                }
                break;
        }
    }

    private static Map<String, String> parseArgs(String[] args) {
        Map<String, String> parsed = new HashMap<>();
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            if (arg.equals("--help") || arg.equals("-h")) {
                parsed.put("help", "true");
                return parsed;
            } else if (arg.equals("--task") || arg.equals("-t")) {
                if (i + 1 < args.length) {
                    parsed.put("task", args[++i]);
                }
            } else if (arg.equals("--label") || arg.equals("-l")) {
                if (i + 1 < args.length) {
                    parsed.put("label", args[++i]);
                }
            } else if (arg.equals("--model") || arg.equals("-m")) {
                if (i + 1 < args.length) {
                    parsed.put("model", args[++i]);
                }
            } else if (arg.equals("--thinking")) {
                if (i + 1 < args.length) {
                    parsed.put("thinking", args[++i]);
                }
            } else if (arg.equals("--timeout")) {
                if (i + 1 < args.length) {
                    parsed.put("timeout", args[++i]);
                }
            } else if (arg.equals("--thread")) {
                parsed.put("thread", "true");
            } else if (arg.equals("--mode")) {
                if (i + 1 < args.length) {
                    parsed.put("mode", args[++i]);
                }
            } else if (arg.equals("--output") || arg.equals("-o")) {
                if (i + 1 < args.length) {
                    parsed.put("output", args[++i]);
                }
            }
        }
        return parsed;
    }

    private static int parseIntWithDefault(String value, int defaultValue) {
        if (value == null) return defaultValue;
        try {
            return Integer.parseInt(value);
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    private static void printHelp() {
        System.out.println("Sub-Agent Spawn Helper");
        System.out.println();
        System.out.println("Optionen:");
        System.out.println("  --task, -t <string>          Aufgabenbeschreibung (erforderlich)");
        System.out.println("  --label, -l <string>         Optionaler Label");
        System.out.println("  --model, -m <model>          KI-Modell");
        System.out.println("  --thinking <level>           Thinking Level (low|medium|high)");
        System.out.println("  --timeout <seconds>          Timeout in Sekunden (default: 900)");
        System.out.println("  --thread                     Thread-Binding aktivieren");
        System.out.println("  --mode <mode>                Run mode (run|session, default: run)");
        System.out.println("  --output, -o <format>        Output format (tool|slash|json, default: tool)");
        System.out.println("  --help, -h                   Diese Hilfe anzeigen");
        System.out.println();
        System.out.println("Verfügbare Modelle:");
        for (String m : MODELS) {
            System.out.println("  " + m);
        }
        System.out.println();
        System.out.println("Beispiele:");
        System.out.println("  SpawnAgent --task \"Analyze logs\"");
        System.out.println("  SpawnAgent --task \"Code review\" --model openai/gpt-5.6-sol --timeout 1800");
        System.out.println("  SpawnAgent --task \"Batch process\" --label batch-worker --thread");
    }
}
