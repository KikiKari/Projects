<?php
// abstraction-provenance: {"artifact_sha256": "ca9e51e607382068d12a9af0ce53704cf9e270f642a8950df4a179916851b716", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "php"}
// spawn_agent.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * Sub-Agent spawner - Einfache CLI für sessions_spawn
 */

// WORKSPACE-Pfad definieren
define('WORKSPACE', '/home/openclaw/.openclaw/workspace');

// WORKSPACE zum Include-Pfad hinzufügen, falls noch nicht vorhanden
if (strpos(get_include_path(), WORKSPACE) === false) {
    set_include_path(WORKSPACE . PATH_SEPARATOR . get_include_path());
}

// Versuche, die benötigten Funktionen/Klassen zu laden
// Da PHP keine direkte Entsprechung zu Python-Imports hat,
// müssen wir annehmen, dass die benötigte Logik bereits eingebunden ist
// oder über Autoloading verfügbar ist

// Verfügbare Modelle - hier simuliert, da kein direkter Zugriff auf Python-Module
// In einer echten Implementierung müsste dies durch eine entsprechende PHP-Funktion ersetzt werden
function configured_models() {
    // Beispielhafte Liste von Modellen
    return [
        'openrouter/anthropic/claude-haiku-4.5',
        'openrouter/google/gemini-pro',
        'openai/gpt-4',
        'mistral/mistral-large'
    ];
}

// Fehlerklasse simulieren
class ModelConfigError extends Exception {}

try {
    $MODELS = configured_models();
} catch (Exception $exc) {
    fwrite(STDERR, "Modellkonfiguration kann nicht geladen werden: " . $exc->getMessage() . "\n");
    exit(1);
}

class SubAgentSpawner {
    /**
     * Erstellt Konfiguration für sessions_spawn
     */
    public static function getSpawnConfig(
        string $task,
        ?string $label = null,
        ?string $model = null,
        ?string $thinking = null,
        ?int $timeout = null,
        bool $thread = false,
        string $mode = "run"
    ): array {
        global $MODELS;
        
        $config = [
            "task" => $task
        ];
        
        if ($label) {
            $config["label"] = $label;
        }
        if ($model && in_array($model, $MODELS)) {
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
    
    /**
     * Gibt das equivalente Tool-Kommando aus
     */
    public static function printSpawnCommand(array $config): void {
        echo "\n🛠️  Tool-Aufruf:\n";
        echo str_repeat("=", 50) . "\n";
        echo "sessions_spawn(\n";
        foreach ($config as $key => $value) {
            if (is_string($value)) {
                echo "    {$key}=\"{$value}\"\n";
            } else {
                echo "    {$key}=" . json_encode($value) . "\n";
            }
        }
        echo ")\n";
        echo str_repeat("=", 50) . "\n";
    }
    
    /**
     * Gibt das equivalente Slash-Kommando aus
     */
    public static function printSlashCommand(array $config): void {
        $task = $config["task"] ?? "";
        $label = $config["label"] ?? "agent";
        $model = $config["model"] ?? "";
        
        $cmd = "/subagents spawn {$label} \"{$task}\"";
        if ($model) {
            $cmd .= " --model {$model}";
        }
        if (isset($config["thinking"])) {
            $cmd .= " --thinking {$config['thinking']}";
        }
            
        echo "\n💬 Slash Command:\n";
        echo str_repeat("=", 50) . "\n";
        echo "{$cmd}\n";
        echo str_repeat("=", 50) . "\n";
    }
}

function main(): void {
    global $argv, $MODELS;
    
    // Argumente parsen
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
    
    // Hilfstext anzeigen, wenn keine Optionen angegeben wurden
    if (!$options) {
        echo <<<HELP
Sub-Agent Spawn Helper

Verwendung:
  {$argv[0]} --task <aufgabe> [optionen]

Optionen:
  -t, --task <text>          Aufgabenbeschreibung
  -l, --label <text>         Optionaler Label
  -m, --model <modell>       KI-Modell
  --thinking <wert>          Thinking Level (low|medium|high)
  --timeout <sekunden>       Timeout in Sekunden (default: 900)
  --thread                   Thread-Binding aktivieren
  --mode <modus>             Run mode (run|session) [default: run]
  -o, --output <format>      Output format (tool|slash|json) [default: tool]

Beispiele:
  {$argv[0]} --task "Analyze logs" 
  {$argv[0]} --task "Code review" --model openrouter/anthropic/claude-haiku-4.5 --timeout 1800
  {$argv[0]} --task "Batch process" --label "batch-worker" --thread

HELP;
        exit(0);
    }
    
    // Erforderliche Parameter prüfen
    $task = $options['task'] ?? $options['t'] ?? null;
    if (!$task) {
        fwrite(STDERR, "Fehler: --task/-t ist erforderlich\n");
        exit(1);
    }
    
    // Optionale Parameter
    $label = $options['label'] ?? $options['l'] ?? null;
    $model = $options['model'] ?? $options['m'] ?? null;
    $thinking = $options['thinking'] ?? null;
    $timeout = isset($options['timeout']) ? (int)$options['timeout'] : 900;
    $thread = isset($options['thread']);
    $mode = $options['mode'] ?? 'run';
    $output = $options['output'] ?? $options['o'] ?? 'tool';
    
    // Denken-Level validieren
    if ($thinking && !in_array($thinking, ['low', 'medium', 'high'])) {
        fwrite(STDERR, "Fehler: --thinking muss eines sein von: low, medium, high\n");
        exit(1);
    }
    
    // Modell validieren
    if ($model && !in_array($model, $MODELS)) {
        fwrite(STDERR, "Fehler: Ungültiges Modell. Verfügbare Modelle:\n");
        foreach ($MODELS as $m) {
            fwrite(STDERR, "  - {$m}\n");
        }
        exit(1);
    }
    
    // Mode validieren
    if (!in_array($mode, ['run', 'session'])) {
        fwrite(STDERR, "Fehler: --mode muss eines sein von: run, session\n");
        exit(1);
    }
    
    // Output-Format validieren
    if (!in_array($output, ['tool', 'slash', 'json'])) {
        fwrite(STDERR, "Fehler: --output/-o muss eines sein von: tool, slash, json\n");
        exit(1);
    }
    
    // Konfiguration erstellen
    $spawner = new SubAgentSpawner();
    $config = $spawner::getSpawnConfig(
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
            $spawner::printSpawnCommand($config);
            break;
        case 'slash':
            $spawner::printSlashCommand($config);
            break;
        case 'json':
            echo "\n📄 JSON:\n";
            echo json_encode($config) . "\n";
            
            // Speichere als Datei
            $labelForFilename = $config['label'] ?? 'spawn';
            $outputFile = "/tmp/subagent_{$labelForFilename}.json";
            file_put_contents($outputFile, json_encode($config, JSON_PRETTY_PRINT));
            echo "💾 Gespeichert: {$outputFile}\n";
            break;
    }
}

main();
