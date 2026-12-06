# Modellphasen und Node-Zuordnung

Die Modellmigration umfasst den Gateway-Manager, seine Worker und den Observer,
den separaten Docker-Manager sowie den Projects-Workflow. Die drei Phasen und
ihre Modellfolgen stehen in der Notion-Entwicklungsumgebung und im jeweiligen
`model_phases.py`-Betriebsstand. Diese Datei beschreibt den geprüften Code;
die Verfügbarkeit einzelner Nodes, Provider und Modelle ist gesondert zu prüfen.

## Ausführung

1. Die externe Modellkette wird pro Node einmal angewendet.
2. Die Hybridkette bearbeitet danach ausstehende Aufträge; ein vollständiger
   Fehlschlag der externen Kette verhindert den Übergang nicht.
3. Für das verbleibende Bearbeitungsfenster werden lokale Modelle verwendet.

Ein erfolgreich abgeschlossenes Quell-Ziel-Paar wird in späteren Phasen des
gleichen Zyklus nicht erneut übersetzt. Bei einem ungeklärten Node-Ergebnis ist
der Status desselben Versuchs abzufragen; ein erneuter Versand ist nicht allein
aufgrund eines Verbindungsverlusts zulässig. Modellliste, Versuchsanzahl und
Timeout gehören zum Auftrag. `ABSTRACTIONS_MODELL` überschreibt die Auswahl.

## Provider und Betriebsorte

- Der produktive Worker löst Modellkennungen über `model_provider.py` auf:
  `openai/` verwendet OpenAI, `ollama/` einen lokalen Anbieter und andere
  externe Kennungen OpenRouter. Für `openrouter/auto` bleibt die Kennung
  vollständig erhalten. `ABSTRACTIONS_LOCAL_PROVIDER=docker` wählt den Docker
  Model Runner und bildet bekannte Ollama-Namen auf Docker-Modellnamen ab;
  `ABSTRACTIONS_LOCAL_API_BASE` kann den lokalen Endpunkt ersetzen.
- Ollama unterstützt eine OpenAI-kompatible Chat-Completions-Schnittstelle;
  Docker Model Runner stellt eine eigene OpenAI-kompatible Schnittstelle mit
  eigenen Modellkennungen bereit. Die jeweils erreichbare Adresse ist aus der
  konkreten Host- oder Containerumgebung zu bestimmen.
- `OPENROUTER_API_KEY`, `OPENAI_API_KEY` und `OLLAMA_API_KEY` sind für Gateway,
  Docker und Nodes entsprechend der Entwicklungsdokumentation vorzusehen.
  Ihre Werte gehören nicht in Aufträge oder Dokumentation.
- Der Windows-Docker-Node und der eigenständige `abstractions-manager` sind
  getrennte Container und müssen separat betrachtet und nachgewiesen werden.
- Der Gateway-Planer sieht lokale Modellphasen für `node1` und `node2` vor.
  Die Auswahl und tatsächliche Erreichbarkeit der übrigen Worker sind davon
  unabhängig. Eine Modellvorgabe ersetzt die Phasenauswahl; reine Worker
  erhalten keine lokalen Modellkennungen.
- Der bestehende Gateway-Manager verwendet einen System-Crontab-Eintrag; der
  Observer ist ein separater OpenClaw-Cron. Änderungen an Ausführung und
  Zustellung müssen den jeweiligen tatsächlichen Betriebsweg berücksichtigen.

## Herstellerreferenzen

- [Skills](https://docs.openclaw.ai/tools/skills/) und [Skills CLI](https://docs.openclaw.ai/cli/skills/)
- [Cron CLI](https://docs.openclaw.ai/cli/cron/), [Jobs verwalten](https://docs.openclaw.ai/automation/cron-jobs/managing-jobs/), [Fehlersuche](https://docs.openclaw.ai/automation/cron-jobs/troubleshooting/), [Zeitpläne](https://docs.openclaw.ai/automation/cron-jobs/schedules/) und [Zustellung](https://docs.openclaw.ai/automation/cron-jobs/delivery/)
- [WebChat](https://docs.openclaw.ai/web/webchat/), [Channel-Routing](https://docs.openclaw.ai/channels/channel-routing/), [Slack-Zugriff](https://docs.openclaw.ai/channels/slack/access-control/) und [Benachrichtigungen](https://docs.openclaw.ai/web/notifications)
- [Sitzungen](https://docs.openclaw.ai/concepts/session/)
- [Ollama: OpenAI-Kompatibilität](https://docs.ollama.com/api/openai-compatibility) und [Docker Model Runner API](https://docs.docker.com/ai/model-runner/api-reference/)

Die Herstellerseiten können neuere Versionen als die auf dem Gateway
installierte Version beschreiben. Vor Änderungen an Cron, Skills, Routing oder
Sitzungen ist die tatsächlich installierte CLI-Version maßgeblich.

## Modellketten im Gateway-Betrieb

Die Reihenfolge stammt aus `model_phases.py`. `ABSTRACTIONS_MODELL` kann die Auswahl ersetzen. Der Gateway-Planer filtert lokale Modelle bei reinen Workern.

### Externe Phase

1. `openrouter/deepseek/deepseek-v4.1-flash-1017`
2. `openrouter/z-ai/glm-5.3`
3. `openrouter/qwen/qwen3-coder-next`
4. `openrouter/nvidia/nemotron-3-ultra-550b-a55b:free`
5. `openai/gpt-6-luna`
6. `openrouter/auto`

### Hybride Phase

1. `openrouter/z-ai/glm-5.3`
2. `openrouter/deepseek/deepseek-v4.1-flash-1017`
3. `openrouter/qwen/qwen3-coder-next`
4. `ollama/ministral-3:14b`
5. `ollama/gemma4:12b`
6. `openrouter/nvidia/nemotron-3-ultra-550b-a55b:free`
7. `openai/gpt-6-luna`
8. `openrouter/auto`

### Lokale Phase

1. `ollama/ministral-3:14b`
2. `ollama/gemma4:12b`
3. `ollama/qwen3:8b`
4. `ollama/ministral-3:8b`

### Lokale Modellnamen

`model_provider.py` enthält folgende Resolverzuordnungen. Die zusätzliche Aliasauflösung erweitert nicht die aktive Phasenkette; das Embedding-Modell ist kein Generierungsmodell. `ollama/qwen3-coder:30b` bleibt ausschließlich als expliziter Kompatibilitätsalias auflösbar und gehört keiner Standardkette an.

| Ollama-Kennung | Docker Model Runner |
| --- | --- |
| `ollama/qwen3-coder:30b` | `ai/qwen3-coder:30B` |
| `ollama/gemma4:12b` | `ai/gemma4:12b` |
| `ollama/ministral-3:14b` | `ai/ministral3:14B` |
| `ollama/qwen3:8b` | `ai/qwen3:8b` |
| `ollama/ministral-3:8b` | `ai/ministral3:8B` |
| `ollama/deepcoder:14b-preview-q4_K_M` | `ai/deepcoder-preview:14B-Q4_K_M` |
| `ollama/deepseek-r1:8b` | `ai/deepseek-r1-distill-llama:8B-Q4_K_M` |
| `ollama/embeddinggemma-2:270m` | `ai/embeddinggemma-2` |

`ABSTRACTIONS_LOCAL_PROVIDER=docker` aktiviert diese Zuordnung für Ollama-Kennungen. `ai/`-Kennungen bleiben direkt verwendbar. `ABSTRACTIONS_LOCAL_API_BASE` ersetzt den Standardendpunkt. Der separate Docker-Modellkoordinator verwendet Port 18793 und schützt den Wechsel aktiver Generierungsmodelle; die Gateway-Ollama-Steuerung ist davon getrennt. `openclaw.json` legt Agenten- und Anbieter-Einstellungen fest.

## Node-Auswahl nach Auftragsgewicht

Die bevorzugte Reihenfolge des Gateway-Managers lautet für schwere Aufträge `node1`, `node2`, `node5`, `node6`; für mittlere `node1`, `node2`, `node3`, `node6`; für leichte `node2`, `node1`, `node3`, `node4`. Weitere Nodes werden anschließend berücksichtigt, sofern sie verfügbar und geeignet sind. Verbindung, angekündigter Befehl und Speicherreserve bestimmen die tatsächliche Eignung. Lokale Phasen sieht der Gateway-Planer für `node1` und `node2` vor.
