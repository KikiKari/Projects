// abstraction-provenance: {"artifact_sha256": "bd43a411f35ef2d93d431ce30dcf23364c7231aaab59f18c0bcd29502e29a691", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "go"}
// spawn_agent.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

const WORKSPACE = "/home/openclaw/.openclaw/workspace"

// Mocking the configured_models function since we don't have access to Python's implementation
func configuredModels() []string {
	// This would normally load from a configuration file or database
	return []string{
		"openrouter/anthropic/claude-haiku-4.5",
		"openrouter/google/gemini-pro",
		"openai/gpt-4",
	}
}

type SubAgentSpawner struct{}

func (s *SubAgentSpawner) GetSpawnConfig(
	task string,
	label string,
	model string,
	thinking string,
	timeout int,
	thread bool,
	mode string,
) map[string]interface{} {
	config := make(map[string]interface{})
	config["task"] = task

	if label != "" {
		config["label"] = label
	}
	
	models := configuredModels()
	modelFound := false
	for _, m := range models {
		if m == model {
			modelFound = true
			break
		}
	}
	if model != "" && modelFound {
		config["model"] = model
	}
	
	if thinking != "" {
		config["thinking"] = thinking
	}
	
	if timeout > 0 {
		config["runTimeoutSeconds"] = timeout
	}
	
	if thread {
		config["thread"] = true
		if mode == "run" {
			config["mode"] = "session" // thread requires session mode
		}
	} else {
		config["mode"] = mode
	}
	
	return config
}

func (s *SubAgentSpawner) PrintSpawnCommand(config map[string]interface{}) {
	fmt.Println("\n🛠️  Tool-Aufruf:")
	fmt.Println(strings.Repeat("=", 50))
	fmt.Println("sessions_spawn(")
	for key, value := range config {
		switch v := value.(type) {
		case string:
			fmt.Printf("    %s=\"%s\"\n", key, v)
		default:
			fmt.Printf("    %s=%v\n", key, v)
		}
	}
	fmt.Println(")")
	fmt.Println(strings.Repeat("=", 50))
}

func (s *SubAgentSpawner) PrintSlashCommand(config map[string]interface{}) {
	task := ""
	if t, ok := config["task"].(string); ok {
		task = t
	}
	
	label := "agent"
	if l, ok := config["label"].(string); ok && l != "" {
		label = l
	}
	
	model := ""
	if m, ok := config["model"].(string); ok {
		model = m
	}
	
	cmd := fmt.Sprintf("/subagents spawn %s \"%s\"", label, task)
	if model != "" {
		cmd += fmt.Sprintf(" --model %s", model)
	}
	if thinking, ok := config["thinking"].(string); ok && thinking != "" {
		cmd += fmt.Sprintf(" --thinking %s", thinking)
	}
	
	fmt.Println("\n💬 Slash Command:")
	fmt.Println(strings.Repeat("=", 50))
	fmt.Println(cmd)
	fmt.Println(strings.Repeat("=", 50))
}

func main() {
	var (
		task     string
		label    string
		model    string
		thinking string
		timeout  int
		thread   bool
		mode     string
		output   string
	)
	
	flag.StringVar(&task, "task", "", "Aufgabenbeschreibung")
	flag.StringVar(&task, "t", "", "Aufgabenbeschreibung (shorthand)")
	flag.StringVar(&label, "label", "", "Optionaler Label")
	flag.StringVar(&label, "l", "", "Optionaler Label (shorthand)")
	
	models := configuredModels()
	modelStr := strings.Join(models, ", ")
	flag.StringVar(&model, "model", "", "KI-Modell ("+modelStr+")")
	flag.StringVar(&model, "m", "", "KI-Modell ("+modelStr+") (shorthand)")
	
	flag.StringVar(&thinking, "thinking", "", "Thinking Level (low, medium, high)")
	flag.IntVar(&timeout, "timeout", 900, "Timeout in Sekunden (default: 900)")
	flag.BoolVar(&thread, "thread", false, "Thread-Binding aktivieren")
	flag.StringVar(&mode, "mode", "run", "Run mode (run, session)")
	flag.StringVar(&output, "output", "tool", "Output format (tool, slash, json)")
	flag.StringVar(&output, "o", "tool", "Output format (tool, slash, json) (shorthand)")
	
	flag.Usage = func() {
		fmt.Fprintf(os.Stderr, "Sub-Agent Spawn Helper\n\n")
		fmt.Fprintf(os.Stderr, "Usage:\n")
		flag.PrintDefaults()
		fmt.Fprintf(os.Stderr, "\nBeispiele:\n")
		fmt.Fprintf(os.Stderr, "  %s -t \"Analyze logs\" \n", os.Args[0])
		fmt.Fprintf(os.Stderr, "  %s -t \"Code review\" -m openrouter/anthropic/claude-haiku-4.5 --timeout 1800\n", os.Args[0])
		fmt.Fprintf(os.Stderr, "  %s -t \"Batch process\" -l \"batch-worker\" --thread\n", os.Args[0])
	}
	
	flag.Parse()
	
	if task == "" {
		fmt.Fprintln(os.Stderr, "Fehler: --task/-t ist erforderlich")
		flag.Usage()
		os.Exit(1)
	}
	
	spawner := &SubAgentSpawner{}
	config := spawner.GetSpawnConfig(
		task,
		label,
		model,
		thinking,
		timeout,
		thread,
		mode,
	)
	
	fmt.Println("✅ Sub-Agent Konfiguration:")
	jsonData, _ := json.MarshalIndent(config, "", "  ")
	fmt.Println(string(jsonData))
	
	switch output {
	case "tool":
		spawner.PrintSpawnCommand(config)
	case "slash":
		spawner.PrintSlashCommand(config)
	case "json":
		fmt.Println("\n📄 JSON:")
		jsonOutput, _ := json.Marshal(config)
		fmt.Println(string(jsonOutput))
		
		// Speichere als Datei
		labelOrSpawn := "spawn"
		if l, ok := config["label"].(string); ok && l != "" {
			labelOrSpawn = l
		}
		outputFile := filepath.Join("/tmp", fmt.Sprintf("subagent_%s.json", labelOrSpawn))
		file, err := os.Create(outputFile)
		if err != nil {
			fmt.Printf("Fehler beim Erstellen der Datei: %v\n", err)
			os.Exit(1)
		}
		defer file.Close()
		
		encoder := json.NewEncoder(file)
		encoder.SetIndent("", "  ")
		err = encoder.Encode(config)
		if err != nil {
			fmt.Printf("Fehler beim Schreiben der Datei: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("💾 Gespeichert: %s\n", outputFile)
	}
}
