// abstraction-provenance: {"artifact_sha256": "0bdfcfbf2267bf5fb9dc133c32dd8b7c7491dff873284426db0db4c6b76c85bb", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "go"}
// spawn_agent.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
)

// Config represents the structure of openclaw.json
type Config struct {
	Agents struct {
		Defaults struct {
			Model struct {
				Primary   interface{}   `json:"primary"`
				Fallbacks []interface{} `json:"fallbacks"`
			} `json:"model"`
		} `json:"defaults"`
	} `json:"agents"`
}

var models []string

func loadModels() ([]string, error) {
	configPath := os.Getenv("OPENCLAW_CONFIG")
	if configPath == "" {
		configPath = "/home/openclaw/.openclaw/openclaw.json"
	}

	data, err := ioutil.ReadFile(configPath)
	if err != nil {
		return nil, fmt.Errorf("Modellkonfiguration kann nicht geladen werden: %s: %v", configPath, err)
	}

	var config Config
	if err := json.Unmarshal(data, &config); err != nil {
		return nil, fmt.Errorf("Modellkonfiguration kann nicht geladen werden: %s: %v", configPath, err)
	}

	modelConfig := config.Agents.Defaults.Model
	candidates := make([]interface{}, 0)
	
	// Handle primary model
	if modelConfig.Primary != nil {
		candidates = append(candidates, modelConfig.Primary)
	}
	
	// Handle fallbacks
	for _, fallback := range modelConfig.Fallbacks {
		candidates = append(candidates, fallback)
	}

	seen := make(map[string]bool)
	models := make([]string, 0)
	
	for _, candidate := range candidates {
		if model, ok := candidate.(string); ok {
			if model != "" && !strings.HasPrefix(model, "anthropic/") {
				if !seen[model] {
					seen[model] = true
					models = append(models, model)
				}
			}
		}
	}

	if len(models) == 0 {
		return nil, fmt.Errorf("Keine allgemein verfügbaren Modelle in %s", configPath)
	}

	return models, nil
}

// SubAgentSpawner helps with spawning sub-agents
type SubAgentSpawner struct{}

// SpawnConfig holds configuration for sessions_spawn
type SpawnConfig struct {
	Task              string `json:"task"`
	Label             string `json:"label,omitempty"`
	Model             string `json:"model,omitempty"`
	Thinking          string `json:"thinking,omitempty"`
	RunTimeoutSeconds int    `json:"runTimeoutSeconds,omitempty"`
	Thread            bool   `json:"thread,omitempty"`
	Mode              string `json:"mode,omitempty"`
}

// GetSpawnConfig creates configuration for sessions_spawn
func (s *SubAgentSpawner) GetSpawnConfig(task, label, model, thinking string, timeout int, thread bool, mode string) SpawnConfig {
	config := SpawnConfig{
		Task: task,
	}

	if label != "" {
		config.Label = label
	}
	
	// Check if model is valid
	validModel := false
	for _, m := range models {
		if model == m {
			validModel = true
			break
		}
	}
	
	if model != "" && validModel {
		config.Model = model
	}
	
	if thinking != "" {
		config.Thinking = thinking
	}
	
	if timeout > 0 {
		config.RunTimeoutSeconds = timeout
	}
	
	if thread {
		config.Thread = true
		if mode == "run" {
			config.Mode = "session" // thread requires session mode
		} else {
			config.Mode = mode
		}
	} else {
		config.Mode = mode
	}
	
	return config
}

// PrintSpawnCommand prints the equivalent tool command
func (s *SubAgentSpawner) PrintSpawnCommand(config SpawnConfig) {
	fmt.Println("\n🛠️  Tool-Aufruf:")
	fmt.Println(strings.Repeat("=", 50))
	fmt.Println("sessions_spawn(")
	
	// Print each field that has a value
	v := map[string]interface{}{
		"task":              config.Task,
		"label":             config.Label,
		"model":             config.Model,
		"thinking":          config.Thinking,
		"runTimeoutSeconds": config.RunTimeoutSeconds,
		"thread":            config.Thread,
		"mode":              config.Mode,
	}
	
	for key, value := range v {
		switch val := value.(type) {
		case string:
			if val != "" {
				fmt.Printf("    %s=\"%s\"\n", key, val)
			}
		case int:
			if val > 0 {
				fmt.Printf("    %s=%d\n", key, val)
			}
		case bool:
			if val {
				fmt.Printf("    %s=%t\n", key, val)
			}
		}
	}
	
	fmt.Println(")")
	fmt.Println(strings.Repeat("=", 50))
}

// PrintSlashCommand prints the equivalent slash command
func (s *SubAgentSpawner) PrintSlashCommand(config SpawnConfig) {
	task := config.Task
	label := "agent"
	if config.Label != "" {
		label = config.Label
	}
	model := config.Model

	cmd := fmt.Sprintf("/subagents spawn %s \"%s\"", label, task)
	if model != "" {
		cmd += fmt.Sprintf(" --model %s", model)
	}
	if config.Thinking != "" {
		cmd += fmt.Sprintf(" --thinking %s", config.Thinking)
	}

	fmt.Println("\n💬 Slash Command:")
	fmt.Println(strings.Repeat("=", 50))
	fmt.Println(cmd)
	fmt.Println(strings.Repeat("=", 50))
}

func main() {
	// Load models at startup
	var err error
	models, err = loadModels()
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler: %v\n", err)
		os.Exit(1)
	}

	// Parse command line arguments manually since we don't have argparse
	args := os.Args[1:]
	
	var task, label, model, thinking, mode, output string
	var timeout int = 900
	var thread bool
	
	// Simple argument parsing
	for i := 0; i < len(args); i++ {
		arg := args[i]
		switch arg {
		case "--task", "-t":
			if i+1 < len(args) {
				task = args[i+1]
				i++
			}
		case "--label", "-l":
			if i+1 < len(args) {
				label = args[i+1]
				i++
			}
		case "--model", "-m":
			if i+1 < len(args) {
				model = args[i+1]
				i++
			}
		case "--thinking":
			if i+1 < len(args) {
				thinking = args[i+1]
				i++
			}
		case "--timeout":
			if i+1 < len(args) {
				fmt.Sscanf(args[i+1], "%d", &timeout)
				i++
			}
		case "--thread":
			thread = true
		case "--mode":
			if i+1 < len(args) {
				mode = args[i+1]
				i++
			}
		case "--output", "-o":
			if i+1 < len(args) {
				output = args[i+1]
				i++
			}
		}
	}
	
	// Set defaults
	if mode == "" {
		mode = "run"
	}
	if output == "" {
		output = "tool"
	}
	
	// Validate required arguments
	if task == "" {
		fmt.Println("Verwendung: spawn_agent.go --task <Aufgabe> [Optionen]")
		fmt.Println("Benötigt: --task (-t)")
		os.Exit(1)
	}
	
	// Validate model choice
	if model != "" {
		valid := false
		for _, m := range models {
			if model == m {
				valid = true
				break
			}
		}
		if !valid {
			fmt.Printf("Ungültiges Modell: %s\nVerfügbare Modelle: %s\n", model, strings.Join(models, ", "))
			os.Exit(1)
		}
	}
	
	// Validate thinking level
	if thinking != "" {
		validThinking := []string{"low", "medium", "high"}
		valid := false
		for _, t := range validThinking {
			if thinking == t {
				valid = true
				break
			}
		}
		if !valid {
			fmt.Printf("Ungültiges Thinking-Level: %s\nGültige Werte: low, medium, high\n", thinking)
			os.Exit(1)
		}
	}
	
	// Validate mode
	if mode != "run" && mode != "session" {
		fmt.Printf("Ungültiger Modus: %s\nGültige Werte: run, session\n", mode)
		os.Exit(1)
	}
	
	// Validate output format
	if output != "tool" && output != "slash" && output != "json" {
		fmt.Printf("Ungültiges Output-Format: %s\nGültige Werte: tool, slash, json\n", output)
		os.Exit(1)
	}
	
	spawner := &SubAgentSpawner{}
	config := spawner.GetSpawnConfig(task, label, model, thinking, timeout, thread, mode)
	
	// Print configuration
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
		fmt.Println(string(jsonData))
		
		// Save to file
		filenameLabel := "spawn"
		if config.Label != "" {
			filenameLabel = config.Label
		}
		outputFile := filepath.Join("/tmp", fmt.Sprintf("subagent_%s.json", filenameLabel))
		
		file, err := os.Create(outputFile)
		if err != nil {
			fmt.Printf("Fehler beim Erstellen der Datei: %v\n", err)
			return
		}
		defer file.Close()
		
		encoder := json.NewEncoder(file)
		encoder.SetIndent("", "  ")
		if err := encoder.Encode(config); err != nil {
			fmt.Printf("Fehler beim Schreiben der Datei: %v\n", err)
			return
		}
		fmt.Printf("💾 Gespeichert: %s\n", outputFile)
	}
}
