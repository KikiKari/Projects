// abstraction-provenance: {"artifact_sha256": "c0505a81776e907194e21727c754316fafff601f1693dabfa1b2ed7b7cff76bd", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "java"}
// spawn_agent.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.*;

public class SpawnAgent {
    private static final Path WORKSPACE = Paths.get(System.getProperty("user.home"), ".openclaw", "workspace");
    
    // Verfügbare Modelle - hier simuliert, da die Python-Bibliothek nicht verfügbar ist
    private static final Set<String> MODELS = new HashSet<>(Arrays.asList(
        "openrouter/anthropic/claude-haiku-4.5",
        "openai/gpt-4",
        "openai/gpt-3.5-turbo"
        // Weitere Modelle könnten hier konfiguriert werden
    ));
    
    /**
     * Hilft beim Spawnen von Sub-Agents
     */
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
            
            Map<String, Object> config = new LinkedHashMap<>();
            config.put("task", task);
            
            if (label != null && !label.isEmpty()) {
                config.put("label", label);
            }
            if (model != null && MODELS.contains(model)) {
                config.put("model", model);
            }
            if (thinking != null && !thinking.isEmpty()) {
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
                    System.out.printf("    %s=\"%s\"%n", entry.getKey(), value);
                } else {
                    System.out.printf("    %s=%s%n", entry.getKey(), value);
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
            
            StringBuilder cmd = new StringBuilder(String.format("/subagents spawn %s \"%s\"", label, task));
            if (model != null && !model.isEmpty()) {
                cmd.append(String.format(" --model %s", model));
            }
            if (config.containsKey("thinking")) {
                cmd.append(String.format(" --thinking %s", config.get("thinking")));
            }
            
            System.out.println("\n💬 Slash Command:");
            System.out.println("=".repeat(50));
            System.out.println(cmd.toString());
            System.out.println("=".repeat(50));
        }
    }
    
    public static void main(String[] args) {
        // Argument Parser simulieren
        Map<String, String> parsedArgs = parseArguments(args);
        
        if (parsedArgs.containsKey("help")) {
            printHelp();
            return;
        }
        
        // Pflichtargument prüfen
        if (!parsedArgs.containsKey("task")) {
            System.err.println("Fehler: --task/-t ist ein Pflichtargument");
            printHelp();
            System.exit(1);
            return;
        }
        
        // Konfiguration erstellen
        Map<String, Object> config = SubAgentSpawner.getSpawnConfig(
            parsedArgs.get("task"),
            parsedArgs.get("label"),
            parsedArgs.get("model"),
            parsedArgs.get("thinking"),
            parsedArgs.containsKey("timeout") ? Integer.parseInt(parsedArgs.get("timeout")) : 900,
            parsedArgs.containsKey("thread"),
            parsedArgs.getOrDefault("mode", "run")
        );
        
        // Ausgabe
        System.out.println("✅ Sub-Agent Konfiguration:");
        try {
            System.out.println(toJson(config));
        } catch (Exception e) {
            System.err.println("Fehler bei der JSON-Ausgabe: " + e.getMessage());
        }
        
        String outputFormat = parsedArgs.getOrDefault("output", "tool");
        switch (outputFormat) {
            case "tool":
                SubAgentSpawner.printSpawnCommand(config);
                break;
            case "slash":
                SubAgentSpawner.printSlashCommand(config);
                break;
            case "json":
                System.out.println("\n📄 JSON:");
                try {
                    String jsonOutput = toJson(config);
                    System.out.println(jsonOutput);
                    
                    // Speichere als Datei
                    String fileName = "subagent_" + config.getOrDefault("label", "spawn") + ".json";
                    Path outputPath = Paths.get("/tmp", fileName);
                    try (FileWriter writer = new FileWriter(outputPath.toFile())) {
                        writer.write(jsonOutput);
                    }
                    System.out.println("💾 Gespeichert: " + outputPath);
                } catch (Exception e) {
                    System.err.println("Fehler beim Speichern: " + e.getMessage());
                }
                break;
        }
    }
    
    private static Map<String, String> parseArguments(String[] args) {
        Map<String, String> result = new HashMap<>();
        
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            if ("-h".equals(arg) || "--help".equals(arg)) {
                result.put("help", "true");
                return result;
            } else if ("-t".equals(arg) || "--task".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("task", args[++i]);
                }
            } else if ("-l".equals(arg) || "--label".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("label", args[++i]);
                }
            } else if ("-m".equals(arg) || "--model".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("model", args[++i]);
                }
            } else if ("--thinking".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("thinking", args[++i]);
                }
            } else if ("--timeout".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("timeout", args[++i]);
                }
            } else if ("--thread".equals(arg)) {
                result.put("thread", "true");
            } else if ("--mode".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("mode", args[++i]);
                }
            } else if ("-o".equals(arg) || "--output".equals(arg)) {
                if (i + 1 < args.length) {
                    result.put("output", args[++i]);
                }
            }
        }
        
        return result;
    }
    
    private static void printHelp() {
        System.out.println("Sub-Agent Spawn Helper");
        System.out.println();
        System.out.println("Optionen:");
        System.out.println("  -h, --help              Zeige diese Hilfe");
        System.out.println("  --task TASK, -t TASK    Aufgabenbeschreibung");
        System.out.println("  --label LABEL, -l LABEL Optionaler Label");
        System.out.println("  --model MODEL, -m MODEL KI-Modell");
        System.out.println("  --thinking {low,medium,high}");
        System.out.println("                          Thinking Level");
        System.out.println("  --timeout TIMEOUT       Timeout in Sekunden (default: 900)");
        System.out.println("  --thread                Thread-Binding aktivieren");
        System.out.println("  --mode {run,session}    Run mode (default: run)");
        System.out.println("  --output {tool,slash,json}, -o {tool,slash,json}");
        System.out.println("                          Output format (default: tool)");
        System.out.println();
        System.out.println("Beispiele:");
        System.out.println("  SpawnAgent -t \"Analyze logs\"");
        System.out.println("  SpawnAgent -t \"Code review\" -m openrouter/anthropic/claude-haiku-4.5 --timeout 1800");
        System.out.println("  SpawnAgent -t \"Batch process\" -l \"batch-worker\" --thread");
    }
    
    private static String toJson(Map<String, Object> map) throws Exception {
        StringBuilder sb = new StringBuilder();
        sb.append("{\n");
        boolean first = true;
        for (Map.Entry<String, Object> entry : map.entrySet()) {
            if (!first) sb.append(",\n");
            sb.append("  \"").append(entry.getKey()).append("\": ");
            Object value = entry.getValue();
            if (value instanceof String) {
                sb.append("\"").append(value).append("\"");
            } else {
                sb.append(value);
            }
            first = false;
        }
        sb.append("\n}");
        return sb.toString();
    }
}
