# Modellmigration: technische Arbeitsgrundlage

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

## Abgleich vor einer Übernahme

Der isolierte Git-Arbeitsbaum und der laufende Gateway-Arbeitsbaum haben
unterschiedliche Stände. Der Gateway-Arbeitsbaum enthält bereits Änderungen an
Manager, Transport und Worker; der Observer liegt dort zusätzlich im
Workspace. Diese Änderungen sind bei der Implementierung zu erhalten und
dürfen nicht durch ältere Checkout-Dateien ersetzt werden. Aus den gelieferten
Screenshots und Logs abgeleitete Zustände sind Momentaufnahmen. Die gemeldeten
Verbindungsfehler wurden laut Nutzer bereits behoben.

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

Die Reihenfolge stammt aus `model_phases.py`. Eine Modellkennung belegt nicht, dass das Modell aktuell verfügbar ist. `ABSTRACTIONS_MODELL` ersetzt die jeweilige Liste. Bei reinen Workern filtert der Manager lokale Kennungen.

### Externe Phase

1. `openai/gpt-6.1-terra`
2. `openrouter/qwen/qwen3-coder`
3. `openrouter/deepseek/deepseek-v3`
4. `openrouter/qwen/qwen3-235b-a22b-2507`
5. `openai/gpt-5.6-terra`
6. `openrouter/meta-llama/llama-4-maverick`
7. `openai/gpt-5.4-mini`
8. `openai/gpt-5.6-luna`
9. `openai/gpt-5.6-sol`
10. `openrouter/auto`

### Hybride Phase

1. `openrouter/qwen/qwen3-235b-a22b-2507`
2. `openrouter/qwen/qwen3-coder`
3. `openrouter/deepseek/deepseek-v3`
4. `openai/gpt-6.1-terra`
5. `openai/gpt-5.6-terra`
6. `ollama/deepcoder:14b-preview-q4_K_M`
7. `ollama/gemma4:12b`
8. `ollama/ministral-3:14b`
9. `ollama/deepseek-r1:8b`
10. `ollama/ministral-3:8b`
11. `ollama/nemotron-3-nano:4b`
12. `openrouter/auto`

### Lokale Phase

1. `ollama/deepcoder:14b-preview-q4_K_M`
2. `ollama/gemma4:12b`
3. `ollama/ministral-3:14b`
4. `ollama/deepseek-r1:8b`
5. `ollama/ministral-3:8b`
6. `ollama/qwen3:8b`
7. `ollama/nemotron-3-nano:4b`
8. `ollama/gemma4:e4b`
9. `ollama/llama3.2:3b`

## Node-Auswahl nach Auftragsgewicht

Die bevorzugte Reihenfolge des Gateway-Managers lautet für schwere Aufträge `node1`, `node2`, `node5`, `node6`; für mittlere `node1`, `node2`, `node3`, `node6`; für leichte `node2`, `node1`, `node3`, `node4`. Weitere Nodes werden anschließend berücksichtigt, sofern sie verfügbar und geeignet sind. Verbindung, angekündigter Befehl und Speicherreserve bestimmen die tatsächliche Eignung. Lokale Phasen sieht der Gateway-Planer für `node1` und `node2` vor.
