<?php
// abstraction-provenance: {"artifact_sha256": "def250f55d3ad0a9396b07a16beaa0977d2fd025f54f1816d99312f475976b42", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "php"}
// spawn_agent.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * Sub-Agent spawner - Einfache CLI für sessions_spawn
 */

class SubAgentSpawner {
    private static $models;

    public static function loadModels(): array {
        $configPath = getenv('OPENCLAW_CONFIG') ?: '/home/openclaw/.openclaw/openclaw.json';
        
        try {
            $configContent = file_get_contents($configPath);
            if ($configContent === false) {
                throw new Exception("Cannot read file: $configPath");
            }
            
            $config = json_decode($configContent, true);
            if (json_last_error() !== JSON_ERROR_NONE) {
                throw new Exception("JSON decode error: " . json_last_error_msg());
            }
            
            $modelConfig = $config['agents']['defaults']['model'];
            $candidates = array_merge([$modelConfig['primary']], $modelConfig['fallbacks']);
        } catch (Exception $error) {
            throw new RuntimeException("Modellkonfiguration kann nicht geladen werden: $configPath: " . $error->getMessage());
        }
        
        $models = [];
        foreach ($candidates as $model) {
            if (is_string($model) && !empty($model) && !str_starts_with($model, 'anthropic/')) {
                $models[] = $model;
            }
        }
        
        $models = array_values(array_unique($models));
        
        if (empty($models)) {
            throw new RuntimeException("Keine allgemein verfügbaren Modelle in $configPath");
        }
        
        return $models;
    }

    public static function getSpawnConfig(
        string $task,
        ?string $label = null,
        ?string $model = null,
        ?string $thinking = null,
        ?int $timeout = null,
        bool $thread = false,
        string $mode = "run"
    ): array {
        $config = [
            "task" => $task
        ];
        
        if ($label) {
            $config["label"] = $label;
        }
        if ($model && in_array($model, self::$models)) {
            $config["model"] = $model;
        }
        if ($thinking) {
            $config["thinking"] = $thinking;
        }
        if ($timeout) {
            $config["runTimeoutSeconds"] = $timeout;
        }
        if ($thread) {
            $config["thread"] = true;
            if ($mode === "run") {
                $config["mode"] = "session";  // thread requires session mode
            }
        } else {
            $config["mode"] = $mode;
        }
            
        return $config;
    }
    
    public static function printSpawnCommand(array $config) {
        echo "\n🛠️  Tool-Aufruf:\n";
        echo str_repeat("=", 50) . "\n";
        echo "sessions_spawn(\n";
        foreach ($config as $key => $value) {
            if (is_string($value)) {
                echo "    $key=\"$value\"\n";
            } else {
                echo "    $key=" . json_encode($value) . "\n";
            }
        }
        echo ")\n";
        echo str_repeat("=", 50) . "\n";
    }
    
    public static function printSlashCommand(array $config) {
        $task = $config["task"] ?? "";
        $label = $config["label"] ?? "agent";
        $model = $config["model"] ?? "";
        
        $cmd = "/subagents spawn $label \"$task\"";
        if ($model) {
            $cmd .= " --model $model";
        }
        if (isset($config["thinking"])) {
            $cmd .= " --thinking " . $config["thinking"];
        }
            
        echo "\n💬 Slash Command:\n";
        echo str_repeat("=", 50) . "\n";
        echo "$cmd\n";
        echo str_repeat("=", 50) . "\n";
    }
}

function main() {
    global $argv;
    
    // Initialize models
    SubAgentSpawner::$models = SubAgentSpawner::loadModels();
    
    $shortopts = "t:l:m:o:";
    $longopts = [
        "task:",
        "label:",
        "model:",
        "thinking:",
        "timeout:",
        "thread",
        "mode:",
        "output:"
    ];
    
    $options = getopt($shortopts, $longopts);
    
    // Show help if no arguments or help requested
    if (!$options || isset($options['h']) || isset($options['help'])) {
        echo <<<EOT
Sub-Agent Spawn Helper

Optionen:
  --task, -t          Aufgabenbeschreibung (erforderlich)
  --label, -l         Optionaler Label
  --model, -m         KI-Modell
  --thinking          Thinking Level (low, medium, high)
  --timeout           Timeout in Sekunden (default: 900)
  --thread            Thread-Binding aktivieren
  --mode              Run mode (run, session) (default: run)
  --output, -o        Output format (tool, slash, json) (default: tool)

Beispiele:
  {$argv[0]} --task "Analyze logs" 
  {$argv[0]} --task "Code review" --model openai/gpt-5.6-sol --timeout 1800
  {$argv[0]} --task "Batch process" --label "batch-worker" --thread

EOT;
        exit(0);
    }
    
    // Required argument check
    if (!isset($options['task']) && !isset($options['t'])) {
        fwrite(STDERR, "Fehler: --task/-t ist erforderlich\n");
        exit(1);
    }
    
    $task = $options['task'] ?? $options['t'];
    $label = $options['label'] ?? $options['l'] ?? null;
    $model = $options['model'] ?? $options['m'] ?? null;
    $thinking = $options['thinking'] ?? null;
    $timeout = isset($options['timeout']) ? (int)$options['timeout'] : 900;
    $thread = isset($options['thread']);
    $mode = $options['mode'] ?? 'run';
    $output = $options['output'] ?? $options['o'] ?? 'tool';
    
    // Validate model choice
    if ($model && !in_array($model, SubAgentSpawner::$models)) {
        fwrite(STDERR, "Fehler: Ungültiges Modell '$model'. Erlaubte Werte: " . implode(', ', SubAgentSpawner::$models) . "\n");
        exit(1);
    }
    
    // Validate thinking choice
    if ($thinking && !in_array($thinking, ['low', 'medium', 'high'])) {
        fwrite(STDERR, "Fehler: Ungültiger Thinking-Wert '$thinking'. Erlaubte Werte: low, medium, high\n");
        exit(1);
    }
    
    // Validate mode choice
    if (!in_array($mode, ['run', 'session'])) {
        fwrite(STDERR, "Fehler: Ungültiger Mode-Wert '$mode'. Erlaubte Werte: run, session\n");
        exit(1);
    }
    
    // Validate output choice
    if (!in_array($output, ['tool', 'slash', 'json'])) {
        fwrite(STDERR, "Fehler: Ungültiger Output-Wert '$output'. Erlaubte Werte: tool, slash, json\n");
        exit(1);
    }
    
    $config = SubAgentSpawner::getSpawnConfig(
        $task,
        $label,
        $model,
        $thinking,
        $timeout,
        $thread,
        $mode
    );
    
    echo "✅ Sub-Agent Konfiguration:\n";
    echo json_encode($config, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE) . "\n";
    
    switch ($output) {
        case 'tool':
            SubAgentSpawner::printSpawnCommand($config);
            break;
        case 'slash':
            SubAgentSpawner::printSlashCommand($config);
            break;
        case 'json':
            echo "\n📄 JSON:\n";
            echo json_encode($config, JSON_PRETTY_PRINT) . "\n";
            
            // Speichere als Datei
            $labelForFile = $config['label'] ?? 'spawn';
            $outputFile = "/tmp/subagent_$labelForFile.json";
            file_put_contents($outputFile, json_encode($config, JSON_PRETTY_PRINT));
            echo "💾 Gespeichert: $outputFile\n";
            break;
    }
}

main();
