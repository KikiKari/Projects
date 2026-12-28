# Modellphasen und Node-Zuordnung

Die Modellmigration umfasst den Gateway-Manager, seine Worker und den Observer, den separaten Docker-Manager sowie den Projects-Workflow. Die drei Phasen und ihre Modellfolgen stehen in der Notion-Entwicklungsumgebung und im jeweiligen `model_phases.py`-Betriebsstand.

## Ausführung

1. Die externe Modellkette wird pro Node einmal angewendet.
2. Die Hybridkette bearbeitet danach ausstehende Aufträge; ein vollständiger Fehlschlag der externen Kette verhindert den Übergang nicht.
3. Für das verbleibende Bearbeitungsfenster werden lokale Modelle verwendet.

Ein erfolgreich abgeschlossenes Quell-Ziel-Paar wird in späteren Phasen des gleichen Zyklus nicht erneut übersetzt. Bei einem ungeklärten Node-Ergebnis ist der Status desselben Versuchs abzufragen; ein erneuter Versand ist nicht allein aufgrund eines Verbindungsverlusts zulässig. Modellliste, Versuchsanzahl und Timeout gehören zum Auftrag. `ABSTRACTIONS_MODELL` überschreibt die Auswahl.

## Provider und Betriebsorte

- Der produktive Worker löst Modellkennungen über `model_provider.py` auf: `openai/` verwendet OpenAI, `ollama/` einen lokalen Anbieter und andere externe Kennungen OpenRouter. Die Kennungen `openrouter/auto` und `openrouter/auto-code` bleiben vollständig erhalten. `ABSTRACTIONS_LOCAL_PROVIDER=docker` wählt den Docker Model Runner und bildet bekannte Ollama-Namen auf Docker-Modellnamen ab; `ABSTRACTIONS_LOCAL_API_BASE` kann den lokalen Endpunkt ersetzen.
- Ollama unterstützt eine OpenAI-kompatible Chat-Completions-Schnittstelle; Docker Model Runner stellt eine eigene OpenAI-kompatible Schnittstelle mit eigenen Modellkennungen bereit. Die jeweils erreichbare Adresse ist aus der konkreten Host- oder Containerumgebung zu bestimmen.
- `OPENROUTER_API_KEY`, `OPENAI_API_KEY` und `OLLAMA_API_KEY` sind für Gateway, Docker und Nodes entsprechend der Entwicklungsdokumentation vorzusehen. Ihre Werte gehören nicht in Aufträge oder Dokumentation.
- Node 5 (`openclaw-node5-abstractions`) läuft als nativer Windows-Worker. Node 6 (`openclaw-node6`) läuft auf demselben Host im Docker-Container `openclaw-node`. Beide verwenden Docker Model Runner. Der Windows-Companion und der eigenständige Container `abstractions-manager` sind separate Komponenten.
- Der Gateway-Planer sieht lokale Modellphasen für `node1`, `node2`, `node5` und `node6` vor. Node 3 und Node 4 verwenden externe Modelle.
- Der bestehende Gateway-Manager verwendet einen System-Crontab-Eintrag; der Observer ist ein separater OpenClaw-Cron. Änderungen an Ausführung und Zustellung müssen den jeweiligen tatsächlichen Betriebsweg berücksichtigen.

## Herstellerreferenzen

- [Skills](https://docs.openclaw.ai/tools/skills/) und [Skills CLI](https://docs.openclaw.ai/cli/skills/)
- [Cron CLI](https://docs.openclaw.ai/cli/cron/), [Jobs verwalten](https://docs.openclaw.ai/automation/cron-jobs/managing-jobs/), [Fehlersuche](https://docs.openclaw.ai/automation/cron-jobs/troubleshooting/), [Zeitpläne](https://docs.openclaw.ai/automation/cron-jobs/schedules/) und [Zustellung](https://docs.openclaw.ai/automation/cron-jobs/delivery/)
- [WebChat](https://docs.openclaw.ai/web/webchat/), [Channel-Routing](https://docs.openclaw.ai/channels/channel-routing/), [Slack-Zugriff](https://docs.openclaw.ai/channels/slack/access-control/) und [Benachrichtigungen](https://docs.openclaw.ai/web/notifications)
- [Sitzungen](https://docs.openclaw.ai/concepts/session/)
- [Ollama: OpenAI-Kompatibilität](https://docs.ollama.com/api/openai-compatibility) und [Docker Model Runner API](https://docs.docker.com/ai/model-runner/api-reference/)

Die Herstellerseiten können neuere Versionen als die auf dem Gateway installierte Version beschreiben. Vor Änderungen an Cron, Skills, Routing oder Sitzungen ist die tatsächlich installierte CLI-Version maßgeblich.

## Grundreihenfolge des Gateway-Managers

Die Reihenfolge stammt aus `model_phases.py`. Eine Vorgabe über `ABSTRACTIONS_MODELL` kann die Auswahl ersetzen.

### Externe Phase

1. `openrouter/deepseek/deepseek-v4.1-flash-1017`
2. `openrouter/z-ai/glm-5.3`
3. `openrouter/qwen/qwen3-coder-next`
4. `openai/gpt-6-luna`

### Hybride Phase

1. `ollama/gemma4:12b`
2. `ollama/qwen3.5:9b`
3. `openai/gpt-6-luna`
4. `openrouter/auto-code`

### Lokale Phase

1. `ollama/mimo-v2.6:9b`
2. `ollama/qwen3.5:9b`
3. `ollama/gemma4:12b`
4. `ollama/qwen3.5:4b`
5. `ollama/gemma4:e4b`

### Modellphasen auf Node 5 und Node 6

Beide Worker überspringen `ollama/gemma4:12b` und verwenden für MiMo das Q4_K_M-Distillat. Ohne Modellvorgabe gelten nach der Filterung und Namensauflösung folgende Reihenfolgen.

- **Extern für beide Worker** `openrouter/deepseek/deepseek-v4.1-flash-1017` → `openrouter/z-ai/glm-5.3` → `openrouter/qwen/qwen3-coder-next` → `openai/gpt-6-luna`
- **Hybrid auf Node 5** `ai/qwen3.5:9b` → `openai/gpt-6-luna` → `openrouter/auto-code`
- **Lokal auf Node 5** `hf.co/bartowski/MiMo-V2.6-Distill-Qwen-9B-GGUF:Q4_K_M` → `ai/qwen3.5:9b` → `ai/qwen3.5:4b` → `ai/gemma4:e4b`
- **Hybrid auf Node 6** `docker.io/ai/qwen3.5:9b` → `openai/gpt-6-luna` → `openrouter/auto-code`
- **Lokal auf Node 6** `hf.co/bartowski/MiMo-V2.6-Distill-Qwen-9B-GGUF:Q4_K_M` → `docker.io/ai/qwen3.5:9b` → `docker.io/ai/qwen3.5:4b` → `docker.io/ai/gemma4:e4b`

### Lokale Modellnamen

`model_provider.py` enthält folgende Resolverzuordnungen. Die zusätzliche Aliasauflösung erweitert nicht die aktive Phasenkette; das Embedding-Modell ist kein Generierungsmodell.

| Ollama-Kennung | Docker Model Runner auf Node 5 |
| --- | --- |
| `ollama/mimo-v2.6:9b` | `hf.co/bartowski/MiMo-V2.6-Distill-Qwen-9B-GGUF:Q4_K_M` |
| `ollama/qwen3.5:9b` | `ai/qwen3.5:9b` |
| `ollama/gemma4:12b` | Vom Worker ausgeschlossen |
| `ollama/qwen3.5:4b` | `ai/qwen3.5:4b` |
| `ollama/gemma4:e4b` | `ai/gemma4:e4b` |

`ABSTRACTIONS_LOCAL_PROVIDER=docker` aktiviert diese Zuordnung für Ollama-Kennungen. `ai/`-Kennungen bleiben direkt verwendbar. `ABSTRACTIONS_LOCAL_API_BASE` ersetzt den Standardendpunkt. Der separate Docker-Modellkoordinator verwendet Port 18793 und schützt den Wechsel aktiver Generierungsmodelle; die Gateway-Ollama-Steuerung ist davon getrennt. `openclaw.json` legt Agenten- und Anbieter-Einstellungen fest.

## Node-Auswahl nach Auftragsgewicht

Der Gateway-Manager prüft Verbindung, Übersetzungskommando und Speicherreserve. Node 5 und Node 6 sind eigenständige Übersetzungsziele. Für lokale Phasen kommen die Nodes 1, 2, 5 und 6 infrage.

| **Auftragstyp** | **Node-Reihenfolge** | **Weitere Nodes** | **Lokale Phasen** |
| --- | --- | --- | --- |
| **Schwere Aufträge** | `node2`, `node1` | `node6`, `node5` | `node1`, `node2`, `node5`, `node6` |
| **Mittlere Aufträge** | `node2`, `node3`,  `node4` | `node6`, `node5` | `node1`, `node2`, `node5`, `node6` |
| **Leichte Aufträge** | `node3`, `node4`, `node2`, `node1` | `node6`, `node5` | `node1`, `node2`, `node5`, `node6` |
