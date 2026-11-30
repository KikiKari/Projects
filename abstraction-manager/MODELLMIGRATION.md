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
