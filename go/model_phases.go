// abstraction-provenance: {"artifact_sha256": "29c0e43141db26c2909a4b2d0c5a7bce43ca6e3475ee061e8a43e0fad0a49a86", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "go"}
// model_phases.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

package modelphases

import (
	"errors"
	"time"
)

// Phases der Übersetzung in der Reihenfolge, in der sie durchlaufen werden.
const (
	PhaseExternal = "external"
	PhaseHybrid   = "hybrid"
	PhaseLocal    = "local"
)

// Zeitstempel in Sekunden seit Unix-Epoch (wie time.time() in Python).
type Timestamp = float64

// RetryCooldown ist die Wartezeit in Sekunden, bevor ein fehlgeschlagener
// Auftrag im selben Phase erneut versucht werden darf.
const RetryCooldown = 300

// PhaseModels ordnet jeder Phase die konfigurierte Modellkette zu.
var PhaseModels = map[string][]string{
	"external": {
		"openrouter/deepseek/deepseek-v4.1-flash-1017",
		"openrouter/z-ai/glm-5.3",
		"openrouter/qwen/qwen3-coder-next",
		"openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
		"openai/gpt-6-luna",
	},
	"hybrid": {
		"ollama/gemma4:12b",
		"ollama/qwen3.5:9b",
		"openai/gpt-6-luna",
		"openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
		"openrouter/auto-code",
	},
	"local": {
		"ollama/mimo-v2.6:9b",
		"ollama/qwen3.5:9b",
		"ollama/gemma4:12b",
		"ollama/qwen3.5:4b",
		"ollama/gemma4:e4b",
	},
}

// NodeState ist der persistente Zustand eines Knotens innerhalb eines
// Modellzyklus. Der Aufrufer speichert ihn und vermerkt eine Phase erst,
// nachdem deren Durchlauf beendet wurde.
type NodeState struct {
	ExternalFinished bool `json:"external_finished,omitempty"`
	HybridFinished   bool `json:"hybrid_finished,omitempty"`
}

// Job beschreibt den_attempt-Anteil eines Auftrags.
type Job struct {
	ModelPhase  string    `json:"model_phase,omitempty"`
	ModelCycle  Timestamp `json:"model_cycle,omitempty"`
}

// Entry ist ein ausstehender Auftrag im manager-seitigen Zustand.
type Entry struct {
	Status        string    `json:"status,omitempty"`
	Accepted      bool      `json:"accepted,omitempty"`
	FailedAt      *Timestamp `json:"failed_at,omitempty"`
	FailureReason string    `json:"failure_reason,omitempty"`
	Job           *Job      `json:"job,omitempty"`
}

// StatusEntry ist der je-Knoten-Status im Zyklus.
type StatusEntry = map[string]NodeState

// Cycle ist der persistent gemachte Modellzyklus.
type Cycle struct {
	Start     Timestamp   `json:"start"`
	Ende      Timestamp   `json:"ende"`
	Nodes     []string    `json:"nodes"`
	Status    StatusEntry `json:"status"`
	Prioritaet interface{} `json:"prioritaet,omitempty"`
}

// State ist der über alle Zyklen persistente Zustand des Managers.
type State struct {
	Modellzyklus *Cycle             `json:"modellzyklus,omitempty"`
	Auftraege    map[string]*Entry  `json:"auftraege,omitempty"`
	sonstige     map[string]interface{}
}

// NewState erzeugt einen leeren Zustand.
func NewState() *State {
	return &State{sonstige: map[string]interface{}{}}
}

// Pending liefert die Einträge der benannten Sammlung (z. B. "auftraege").
func (s *State) Pending(name string) map[string]*Entry {
	switch name {
	case "auftraege":
		return s.Auftraege
	default:
		return nil
	}
}

// Pass ist das Ergebnis eines Durchlaufs (Rückgabe von RunPass).
type Pass struct {
	Erzeugt               int
	Uebersprungen         int
	Verworfen             int
	Dateien                int
	Gestartet             int
	NichtZugeordnet       int
	NodeNichtVerfuegbar   bool
	ZeitfensterAbgelaufen bool
}

// RunPassFunc führt einen Durchlauf für Knoten/Phase mit Stichtag aus.
type RunPassFunc func(node string, phase string, cycleEnde Timestamp) PassResult

// PassResult erlaubt nil als Ergebnis.
type PassResult = *Pass

// Clock liefert die aktuelle
