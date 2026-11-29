# Script Abstractions — Status

**Letzter Lauf:** 2026-11-23 21:35 UTC

Jede Quelldatei der drei Repositories wird in sechs Zielsprachen portiert.
Es werden vollstaendige Uebersetzungen abgelegt; Erzeugnisse ohne gueltige
Syntax oder mit Platzhaltern werden verworfen.

## Bestand

| Zielsprache | Dateien |
|---|---:|
| javascript | 974 |
| perl5 | 1115 |
| powershell | 1073 |
| python | 1061 |
| shell | 689 |
| tcl | 1159 |
| **gesamt** | **6071** |

## Quellen

| Prioritaet | Quelldateien | Bedeutung |
|---|---:|---|
| high | 152 | Betriebsscripte aus scripts-Verzeichnissen |
| medium | 6377 | uebriger ausfuehrbarer Code |
| low | 72 | Markup und Stilvorlagen |
| **gesamt** | **6601** | nach Inhalt dedupliziert |

Noch offene Sprachpaare: **31601**

## Letzter Lauf

- bearbeitete Quelldateien: 40
- erzeugte Uebersetzungen: 171
- verworfen: 29

## Herkunft

- `KikiKari/OpenClaw` — main, gateway1, gateway2
- `KikiKari/Projects` — alle Branches
- `KikiKari/Onboarding` — main

Erzeugt von `abstractions/ABSTRACTIONS_MANAGER.py`.

## Modellphasen: Gateway-Konfiguration

Die produktive Gateway-Datei `skills/script-abstractions-manager/scripts/model_phases.py` definiert derzeit diese Reihenfolge (Modellkennungen einschließlich Anbieterpräfix):

- Extern: `openai/gpt-6.1-terra` → `openrouter/qwen/qwen3-coder` → `openrouter/deepseek/deepseek-v3` → `openrouter/qwen/qwen3-235b-a22b-2507` → `openai/gpt-5.6-terra` → `openrouter/meta-llama/llama-4-maverick` → `openai/gpt-5.4-mini` → `openai/gpt-5.6-luna` → `openai/gpt-5.6-sol` → `openrouter/auto`.
- Hybrid: `openrouter/qwen/qwen3-235b-a22b-2507` → `openrouter/qwen/qwen3-coder` → `openrouter/deepseek/deepseek-v3` → `openai/gpt-6.1-terra` → `openai/gpt-5.6-terra` → `ollama/deepcoder:14b-preview-q4_K_M` → `ollama/gemma4:12b` → `ollama/ministral-3:14b` → `ollama/deepseek-r1:8b` → `ollama/ministral-3:8b` → `ollama/nemotron-3-nano:4b` → `openrouter/auto`.
- Lokal: `ollama/deepcoder:14b-preview-q4_K_M` → `ollama/gemma4:12b` → `ollama/ministral-3:14b` → `ollama/deepseek-r1:8b` → `ollama/ministral-3:8b` → `ollama/qwen3:8b` → `ollama/nemotron-3-nano:4b` → `ollama/gemma4:e4b` → `ollama/llama3.2:3b`.

**Node-Zuordnung:** Das Gateway (Node1) und Node2 stellen lokale Ollama-Modelle bereit. Node3, Node4, Node5-Abstractions und Node6 arbeiten als eigenständige Worker ohne eigenen Ollama-Dienst; sie verwenden für ihre Aufträge die geeigneten externen Modelle. Node5-Abstractions ist der zusätzliche pluginfähige Windows-Node-Host für `abstractions.translate.v1`; der native Windows-Companion ist davon getrennt. Die eigenständigen Windows-Docker-Container `abstractions-manager` und `openclaw-node` verwenden den Docker Model Runner mit `ai/`-Modellkennungen und einer eigenen, vom Gateway getrennten Modellsteuerung. `ABSTRACTIONS_MODELL` kann die Standardauswahl ersetzen; Modellliste, Versuchsanzahl und Timeout werden im Auftrag übergeben. Eine Syntaxprüfung ist eine fachliche Prüfung der jeweiligen Programmiersprache.
