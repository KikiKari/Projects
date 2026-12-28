# Abstraction Manager: Architektur und Betrieb

Der Abstraction Manager inventarisiert Skriptquellen, erzeugt Implementierungen in 16 Zielsprachen, prüft Ergebnisse und veröffentlicht akzeptierte Dateien. Diese Referenz beschreibt die implementierten Komponenten im Gateway-Workspace und trennt ihre Betriebswege. Konkrete Befunde, Testresultate, Entscheidungen und Laufstände stehen in Linear. Die öffentliche Produktbeschreibung steht in [Abstraction Manager Dokumentation](https://app.notion.com/p/4168d8ad3db981cd9ab4e7935df22343); Modellfolgen und Provider-Zuordnungen stehen in [Modellphasen und Node-Zuordnung](https://app.notion.com/p/4288d8ad3db98125a962e3f774c3f4c5).

## Workspace und OpenClaw

Der Gateway-Workspace ist `/home/openclaw/.openclaw/workspace`. OpenClaw behandelt ihn als privaten Arbeits- und Kontextbereich. Gateway-Konfiguration, Zugangsdaten, Sitzungen und Schedulerzustand liegen getrennt unter `/home/openclaw/.openclaw`; die anwendungseigenen Datenbanken und Logs liegen im Workspace. 

Der aktive Skill ist `skills/script-abstractions-manager/SKILL.md`, mit Implementierung unter `scripts/`. Workspace-Skills haben gegenüber gleichnamigen verwalteten oder mitgelieferten Skills Vorrang; Sichtbarkeit hängt zusätzlich von Agent-Konfiguration und Voraussetzungen ab. `openclaw skills info script-abstractions-manager` und `openclaw skills check` prüfen die effektive Installation. `AGENTS.md` enthält dauerhafte Arbeitsregeln; laufbezogene Nachweise werden dort nicht abgelegt.

OpenClaw dokumentiert Zeitpläne als persistente Automationen; `openclaw cron` bleibt laut aktueller Herstellerreferenz ein Alias. Für Betriebseingriffe gelten die installierte CLI und ihre Hilfe. Der bestehende Observer-Zeitplan wird über OpenClaw verwaltet, nicht durch direkte SQLite-Änderungen. Seine aktuell verwendete Schedulerablage ist `/home/openclaw/.openclaw/state/openclaw.sqlite`, Tabelle `cron_jobs`. Anwendungseigene Fälligkeit, Shell-Prozess, Agent-Turn und Schedulerlauf sind getrennte Zustände. Ein Exec-Timeout beendet oder bestätigt nicht automatisch einen entfernten Übersetzungsversuch.

Herstellerreferenzen: [Workspace](https://docs.openclaw.ai/concepts/agent-workspace), [Skills](https://docs.openclaw.ai/tools/skills), [Automationen](https://docs.openclaw.ai/automation/cron-jobs), [Exec](https://docs.openclaw.ai/tools/exec). 

## Betriebswege und Zeitpläne

| Komponente | Einstieg | Zeitplan und Aufgabe |
| --- | --- | --- |
| Gateway-Manager | `/home/openclaw/.openclaw/scripts/abstractions-manager-cron.sh` → `skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py` | System-Crontab, sechs Stunden; Inventar, Node-Auswahl, Modellphasen, Prüfung, Veröffentlichung |
| Eigenständiger Docker-Manager | Container `abstractions-manager` | Eigener Zwölf-Stunden-Zyklus ohne notwendige Gateway-Verbindung |
| Projects Actions | `Projects@main:.github/workflows/abstraktionen.yml` | Sechs Stunden oder manuell; aktuelle Managerdateien aus `OpenClaw@gateway1`, direkte Provider-Ausführung im Runner |
| Observer | `work/abstractions-observer/run-observer.sh` → `abstractions_observer.py` | OpenClaw-Job `abstractions-observer-openrouter-auto`, alle drei Stunden; Quellenindex, Actions, Vercel, Katalog, Pool und Linear-Koordination |
| Actions-Watchdog | `work/abstractions-observer/run-actions-deadline-watchdog.sh` | Separater Einstieg für aktive Workflow-Fristen und Batch-Wakeup; vom regulären Observer-Zyklus unabhängig |

Der Observer-Agent verwendet OpenRouter Auto unabhängig von der Übersetzungsmodellkette. Das Startskript lädt die vorhandene Laufzeitumgebung. Die Prozesssperre `db/abstractions-observer.lock` verhindert kollidierende Observer- und manuelle Reviewläufe. Ein bereits gestarteter Prozess verwendet seine geladene Fassung bis zum Ende.

## Quelleninventar und Identität

`git_source_inventory.py` und der Manager erfassen konfigurierte Repository-Branches, darunter OpenClaw, Projects und Onboarding. Im Gateway-Betrieb kommen geeignete Workspace-Dateien rekursiv hinzu. `work` und `backups` sind auf jeder Ebene ausgeschlossen; weitere Filter betreffen Abhängigkeiten, Zustand, geschützte Inhalte, bereits erfasste Repositorybäume und Ausgabepools. Inhaltsgleiche Quellen werden dedupliziert. Quellen über 200.000 Bytes bleiben im Inventar sichtbar und werden nicht an Modelle geschickt.

Commitgebundene Quellbäume unter `git/quellen/` sind Eingaben mit Herkunft und keine bearbeitbaren Gateway-Dokumentationskopien. Inventar und Arbeitsfortschritt werden getrennt geführt. Vor Übersetzung bindet der Quellvertrag Repository, Pfad, Commit und SHA-256; geänderte Bytes werden nicht unter einer alten Identität ausgeführt. Erfasste Zugangsdaten führen zum Ausschluss der konkreten Quellfassung. Ausschlussdatensätze enthalten Herkunft und Hash, keine Secretwerte oder Quelltexte.

`source_index.py` und `runner_source_index.py` erzeugen Indizes nach Repository, Branch und Commit. Actions stellt `source-index.json` als `openclaw-source-index-v1-<run_id>-<run_attempt>` bereit. Der Observer vergleicht nur passende Commitidentitäten; ein misslungener Refresh wird nicht durch einen als aktuell behaupteten alten Spiegel ersetzt.

## Sprachen und Ergebnisprüfung

| Verzeichnis | Sprache | Prüfung |
| --- | --- | --- |
| `python` | Python | Python-Compile/Syntaxprüfung |
| `javascript` | JavaScript | Konfigurierter JavaScript-Prüfer |
| `perl5` | Perl 5 | Perl-Syntaxprüfung mit benötigten Modulen |
| `perl6` | Raku / Perl 6 | Raku-Prüfer |
| `powershell` | PowerShell | ScriptBlock-Parser |
| `shell` | Shell | Shell-Syntaxprüfung |
| `tcl` | Tcl | Vollständigkeit mit `info complete` |
| `ruby` | Ruby | Ruby-Syntaxprüfung |
| `lua` | Lua | Lua-Prüfer |
| `go` | Go | Konfigurierter Go-Prüfer |
| `java`, `c`, `cpp`, `php`, `fsharp`, `css` | Java, C, C++, PHP, F#, CSS | Tree-sitter-Grammatik der jeweiligen Sprache |

Die konkreten Prüfbefehle stehen in `PRUEFBEFEHLE`, die Parser-Sprachen in `PARSER_SPRACHEN` des Managers. Tree-sitter benötigt sowohl das Python-Paket als auch verfügbare Grammatiken im Kontext des ausführenden Interpreters und Dienstkontos. PHP muss mit `<?php` beginnen. CSS wird aus HTML mit vorhandenen Stilinformationen abgeleitet; HTML ohne Stile ist kein geeignetes CSS-Quell-Ziel-Paar.

Platzhalter, auffällig unvollständige Antworten und fehlgeschlagene oder nicht ausführbare Syntaxprüfungen werden abgelehnt. Fehlende Bibliotheken oder Grammatiken werden als eigene Diagnose erfasst, nicht als bestandene Prüfung. Diagnosefelder können Prüfer, Exitcode, Ausnahme, Meldung, Zeile, Spalte und Ausschnitt enthalten. Syntaxprüfung, vollständige Kompilierung und funktionale Gleichwertigkeit werden getrennt beurteilt.

## Modellphasen, Provider und Nodes

`model_phases.py` definiert extern → hybrid → lokal. Externe und hybride Phase werden je geeignetem Node einmal abgeschlossen, auch bei terminalem Fehlschlag; lokale Durchläufe nutzen die verbleibende Zykluszeit. Bereits akzeptierte Quell-Ziel-Paare werden nicht erneut übersetzt. Ein unbekannter Versuch wird vom Transport abgeglichen, nicht durch den Phasenplaner neu versandt. Bestätigte Kapazitätsablehnungen können nach Freigabe und Cooldown erneut bewertet werden. `ABSTRACTIONS_MODELL` ersetzt die Modellauswahl.

`model_provider.py` löst `openai/` nach OpenAI, `ollama/` zum lokalen Anbieter und externe Kennungen nach OpenRouter auf; `openrouter/auto` bleibt vollständig erhalten. `ABSTRACTIONS_LOCAL_PROVIDER=docker` verwendet Docker Model Runner. Die gemeinsamen internen Modellnamen werden vor der API-Anfrage exakt aufgelöst. Der Request enthält die vollständige Docker-Kennung einschließlich Namespace und Tag; Groß-/Kleinschreibung wird nicht geraten. Der Standardendpunkt aus Docker-Desktop-Containern ist `http://model-runner.docker.internal/engines/v1`; `ABSTRACTIONS_LOCAL_API_BASE` erhält einen abweichend konfigurierten Endpunkt, einschließlich eines vorhandenen Modellkoordinators. Der Windows-Container-Updater prüft vor Änderungen aus beiden Containern `/models` auf diese exakten IDs, ergänzt die Resolver-Zuordnung und legt Docker-Routing in den installierten Containerkopien fest. Nach der Aktualisierung prüft er eine echte Chat-Anfrage je Container. Fehlende Modelle oder ein nicht erreichbarer Endpunkt brechen die Vorprüfung ab. Die gemeinsame Gateway-/ARM64-Konfiguration bleibt Ollama. Herstellerreferenz: [Docker Model Runner API](https://docs.docker.com/ai/model-runner/api-reference/#model-name-format). `OPENROUTER_API_KEY`, `OPENAI_API_KEY` und `OLLAMA_API_KEY` werden im ausführenden System bereitgestellt und nicht in Aufträgen oder Dokumenten gespeichert.

Gateway und Node 2 verwenden Ollama für lokale Modellphasen. Node 5 (`openclaw-node5-abstractions`) läuft als nativer Windows-Worker. Node 6 (`openclaw-node6`) läuft auf demselben Host im Docker-Container `openclaw-node`. Beide verwenden Docker Model Runner. Der Windows-Companion und der eigenständige Container `abstractions-manager` sind separate Komponenten. Node 3 und Node 4 verwenden externe Modelle. [Vollständige Modellphasen](MODELLMIGRATION.md). Erreichbarkeit, gepaarte Geräteidentität, Übersetzungskommando und aktuelle Speichertelemetrie entscheiden über die Auswahl.

Die implementierten Managergrenzen sind 40 GiB auf dem Gateway-Workspace-Dateisystem und 1 GiB je entferntem Node. Ein Wert genau am Grenzwert genügt; fehlende oder über fünf Minuten alte Messungen schließen den Node aus. Node 5 verwendet die explizite Zuordnung seines Windows-Transporthosts und dessen verbundenen Gerätepartner. Hostwerte belegen nicht die Reserve jedes Containers oder Volumes. 

Der separate Docker-Modellkoordinator verwendet TCP-Port 18793 und nicht gestreamte `/engines/v1/chat/completions`. Er lässt gleichzeitige Anfragen desselben Generierungsmodells zu, wartet vor Modellwechsel auf aktive Anfragen und erhält Embedding-Modelle. 

## Dauerhafter Gateway-Transport

`gateway_transport.py` sendet vollständige Quell-Ziel-Aufträge über die Gateway-authentifizierte Route `/plugins/abstractions-transport`. Das Plugin bindet Geräteidentität, Auftrag, Versuch, Anfragehash und Antwort. `ABSTRACTIONS_NODE`, `ABSTRACTIONS_PYTHON` und `ABSTRACTIONS_WORKER` bestimmen den lokalen Worker.

`node-command.mjs` speichert Versuche atomar unter `ABSTRACTIONS_TRANSPORT_STATE_DIR` oder `~/.openclaw/abstractions-transport/<node>/`. Ein bei Wiederanlauf als `running` gespeicherter Versuch wird `unknown` mit `node_process_restarted`. Ein Verbindungsverlust führt zur Abfrage desselben Versuchs am selben Gerät; weder erneuter Versand noch Node-Wechsel erfolgen allein wegen eines Timeouts. Terminale Ergebnisse und Freigabe bleiben getrennt. Die Workerdiagnose `provider-errors-v2` ist eine Vertragskennung; fehlende oder abweichende Kennungen erzeugen eigene Befunde und ersetzen keinen Dateihashvergleich.

## Actions: direkter Runner und separater Batchweg

Der aktuelle Projects-Workflow lädt `ABSTRACTIONS_MANAGER.py`, `model_phases.py` und `model_provider.py` aus `OpenClaw@gateway1`. `runner_manager.py prepare` inventarisiert und plant Aufträge. Der aktuelle `runner_direct.py` verarbeitet sie im Runner mit bis zu zehn Threads, 60 Sekunden je Modellanfrage und zwei Versuchen je Modell. Er prüft Quellhash und erzeugte Syntax, schreibt akzeptierte Dateien und aktualisiert den Managerzustand. Seine Modellanfrage verwendet die Managerauswahl; die mehrphasige Gateway-Zyklussteuerung wird dadurch nicht automatisch ausgeführt.

Der Workflow läuft auf `ubuntu-latest`, verwendet ein Joblimit von 300 Minuten, sichert Quellspiegel und Zustand über Actions-Cache und veröffentlicht Änderungen nach `Projects@abstractions`. Ein Lauf ohne neuen Ausgabecommit ist im aktuellen Workflow ein Fehler. Warteschlangenzeit, Vorbereitung, Modellanfragen, Prüfung, Veröffentlichung und Deployment besitzen getrennte Zustände und Zeitbudgets.

Zusätzlich implementiert der lokale Observer den Gateway-Batchweg: `github_actions_inbox.py` prüft Anfragen, `batch_preparer.py` bindet Quellen, `batch_coordinator.py`, `batch_executor.py`, `batch_state.py` und `actions_batch_service.py` verwalten Teilaufträge, Claims, Node-Status und Freigaben. `secure_result_channel.py`, `batch_results.py`, `github_result_outbox.py`, `runner_result_client.py` und `runner_apply.py` liefern signierte und verschlüsselte Ergebnisse, gebunden an Lauf, Versuch, Workflow-Commit und Anfrage. `runner_manager.py receive` wartet bis zu 18.000 Sekunden. Die lokale Datei `projects-workflow.yml` ist eine Vorlage für diesen separaten Weg; sie ist nicht die aktuelle Projects-Workflowkonfiguration.

`decision_policy.py` entscheidet nur über implementierte Katalogaktionen: konkrete Zugangsdatenquelle ausschließen sowie nach Hashprüfung zu große, ungültig UTF-8-kodierte oder für ein Ziel ungeeignete Quellen abweisen. Andere zulässige Teilaufträge bleiben ausführbar. Nur nie beanspruchte `pending`-Aufträge dürfen nach erneuter Geräte-, Kapazitäts- und Integritätsprüfung umverteilt werden; übermittelte und unbekannte Versuche behalten ihre Identität.

## Observer, Anbieterantworten und Fehlerkatalog

`abstractions_observer.py` koordiniert Beobachtung, `observation_queue.py` den SQLite-Zustand in `db/abstractions_observer.sqlite3`. Veröffentlichungen werden nach Repository und Commit, Actions-Batches zusätzlich nach `run_id` und `run_attempt`, Teilaufträge nach Job-/Attempt-ID und Anfragehash verfolgt. Fälligkeit, Versuche, Claims und Abschlussstatus werden dauerhaft gespeichert. Unvollständige Komponenten ergeben einen Teilzustand und keinen Gesamterfolg.

`provider_catalog.py` definiert Code, Priorität, Aktion und technische Einordnung. [Fehlerkatalog](https://app.notion.com/p/4288d8ad3db981418d83d1b3eec38b2a) bildet diese Regeln ab. Die SQLite-Indizes `observer_language_catalog`, Fehler-/Aktionskatalog und Issue-Index sind erweiterbar. Unbekannte Codes bleiben untersuchbare Beobachtungen. Ein Katalogeintrag führt allein keine Korrektur aus.

Providerdiagnosen unterscheiden Authentifizierung, Berechtigung, Billing, Rate-/Nutzungslimit, Modellverfügbarkeit, Datenschutzvorgabe, Server-/Transportfehler, Timeout und leere, ungültige, zu große oder unvollständige Antworten. HTTP-Status, ein zulässiger strukturierter `error_code` und sichere Diagnosefelder bleiben zugeordnet; Secretwerte und unkontrollierte Rohantworten werden nicht protokolliert. `provider_invalid_response` allein benennt keine Ursache. HTTP 402 ohne eindeutigen Anbieterfehlercode bleibt `provider_http_error` beziehungsweise `payment_required_unclassified`; `HTTP_ERROR_ASSESSMENTS` unterscheidet Quota-, Kredit-, Zugangsdaten- und Modellcodes. Billing-Bezeichnungen bleiben konkret, etwa `provider_billing`, `provider_billing_limit` oder `payment_required` mit Aktion `review_billing`.

`openrouter_credit_monitor.py` prüft Gateway-Guthaben getrennt von Node-Zugängen. Ein positiver Gateway-Wert belegt keine identischen Node-Zugangsdaten. Die Batchpolitik kann nach neuerer positiver Prüfung höchstens einen noch unbeanspruchten Probeauftrag je geprüftem Node zulassen; erneuter Billingfehler sperrt ihn wieder. Vorhandene fehlgeschlagene und unbekannte Versuche werden nicht umgeschrieben.

`dependabot_monitor.py` unterscheidet leere vollständig erfolgreiche Alertlisten, deaktivierte Alerts, fehlende Berechtigung und API-Fehler. `vercel_runtime.py` unterscheidet Buildstatus, Runtimefehler, fehlende Zugangsdaten, CLI-Ausfall, ungültiges Format, Retentiongrenze, abgeschnittene oder nur teilweise gelesene Seiten. Fehlende Logs oder leere Buildereignisse belegen keine Fehlerfreiheit. Deployment und Commitstatus werden ihrer tatsächlichen Repository- und Projektidentität zugeordnet.

## Linear-Koordination in drei Schritten (Phasen)

`linear_worker.py` liest Issues seitenweise, berücksichtigt bestehende und archivierte Einträge und speichert Metadaten und Katalogcodes im lokalen Issue-Index. Der Index selbst speichert keine vollständigen Beschreibungen; die gesonderten Triage-Sicherungen enthalten dagegen bewusst die autorisierten Quellinhalte. API-Fehler erhalten Cursor und Outbox. Linear-Nutzungsgrenzen können auch mit GraphQL-Fehlern bei HTTP 400 auftreten.

1. Der Reporter speichert Laufbefunde in `observer_triage_events` und `observer_triage_outbox`. Laufkennung und deterministischer Marker erlauben Wiederaufnahme nach verlorener Antwort. Erst bestätigte Rücklesung markiert die Zustellung als `sent`. Im Sammelmodus werden Nicht-Syntax-Befunde nicht zusätzlich als Einzelissues angelegt. `linear_run_triage.py` ist eine lesende Kompatibilitätsschicht; frühere automatische Duplikatarchivierung oder Actions-Einzelumwandlung ist deaktiviert.
2. `linear_review.py` übernimmt autorisierte Sammeltriagen in das bestehende normale Issue **Observer: Triage Status**, Status **In Review**. Die persistente Fälligkeit beträgt drei Stunden; bei unvollständiger Verarbeitung fünf Minuten bis zum nächsten verfügbaren Start. Die Tabelle enthält sechs Spalten: Fehlertyp, Priorität (Befund / ursprüngliche Tickets), Anzahl, Eindeutig, Wiederholungen und Zuletzt aufgetreten (Last Seen). Der Zeitpunkt ist das Maximum der belegten Observer-Zeitpunkte je Typ. Auch die Syntax-Typzählung und jede Diagnosegruppe enthalten Last Seen. Die Anzeige verwendet Europe/Berlin mit CET/CEST; erneutes Rendern setzt keinen neuen Zeitpunkt. Historische Quellticket-Zeitstempel dienen nur als Rückfall, wenn kein passender gespeicherter Laufzeitpunkt vorliegt. Anzahl zählt übernommene Einträge, Eindeutig deren Quellidentitäten, Wiederholungen die Differenz. Originalbezeichnungen und Prioritäten einschließlich Billing bleiben erhalten. Es gibt keine einzelnen Sammeltriage-Befunddetails, langen Issue-ID-Listen oder zusätzlichen Quellnotizen. Nach vollständiger Sicherung, bestätigter Übernahme und unveränderter Rücklesung werden die autorisierten Sammeltriagen gelöscht. Löschbelege verhindern Wiederanlage nach verlorenen API-Antworten.
3. `syntax_review.py` übernimmt aktive Issues der Typen `language_syntax_validation_failed` und `syntax_checker_missing_dependency`; Titelvarianten dependency, dependencys und dependencies werden erkannt. Typzählung und einmalige Diagnosegruppen mit Befunddetails stehen im selben Review. Gruppiert wird nach Sprache und gleicher Diagnose, fehlende Abhängigkeiten nach Modul. Wiederholungen zählen erfasste Quelltickets und neue eindeutig identifizierte Observer-Ereignisse; historische Outbox-Zeilen werden nicht erneut als Ereignisse gezählt. Details sind kompakt und Markdown-maskiert; vollständige Originale bleiben über Links erreichbar. Erst bestätigte Übernahme und erneute Prüfung von Review und unveränderter Quelle erlauben die Archivierung. Ohne Archivfunktion oder bei API-Fehler bleibt die Quelle stehen; es gibt keinen Lösch-Fallback. Verlorene Archivierungsantworten werden durch Rücklesung geklärt.

Andere Einzelissues werden durch die Review-Koordination nicht verändert. Benutzerdefinierter Titel und Inhalte außerhalb der erzeugten Tabellen bleiben erhalten; entfernte Quellnotizen werden nicht wieder eingefügt. `observer_review_control`, `observer_review_sources`, `observer_review_snapshots`, `observer_syntax_sources`, `observer_syntax_snapshots` und `observer_syntax_observations` speichern Fälligkeit, Herkunft, Vollsicherungen, Zählgrundlagen und Lösch-/Archivierungszustand. Datenbank und Outboxes gemeinsam sichern.

## Slack und Dokumentationszuordnung

Der Observer ordnet Beobachtungen dem zuständigen Linear-Projekt zu. Projektaktivitäten und Issue-Benachrichtigungen können über die vorhandene Linear-Slack-Integration an konfigurierte Channels wie `#amd-gateway` oder `#workspace` gelangen.  Syntaxkonsolidierung erzeugt keine zusätzlichen Projektaktivitäten oder Slackmeldungen. Der Entwicklungsauftrag ist kein allgemeines Auffangissue für alle Laufmeldungen.

Linear enthält Auftrag, konkrete Entscheidungen, Befunde, Prüfungen, Status und Verlauf. Development Ops enthält interne Architektur, technische Referenzen und reproduzierbare Bedienung. Öffentliche Produktseiten enthalten Funktionen und Nutzung. Historische Protokolle, Backups, generierte Ergebnisse und commitgebundene Quellbäume behalten ihre Herkunft; sie werden nicht als aktive Betriebsanweisung weitergeschrieben.

## Ausgabe-, Katalogpool und Veröffentlichung

`OpenClaw@gateway1` enthält Gateway-Implementierung. `Projects@abstractions` enthält zusätzliche Ergebnisse, Ansichten, Mermaid-/Three.js-Dateien und Generatoren. `OpenClaw@gateway1-abstractions`, lokal `git/OpenClaw-gateway1-abstractions`, ist der versionierte Ausgabe- und Katalogpool; [README](https://github.com/KikiKari/OpenClaw/blob/gateway1-abstractions/README.md) und `STATUS.md` haben unterschiedliche Aufgaben: Katalogbedienung und automatisch erzeugter Bestand/Laufstatus.

`projects_pool_sync.py` übernimmt Sprachdateien einseitig aus Projects. Inhaltsgleiche Dateien werden dedupliziert, Pfadkollisionen mit abweichenden Bytes als Varianten erhalten; OpenClaw-exklusive Dateien werden nicht zurückgeschrieben. Ein exklusiver Dateilock und SQLite-Claim von 35 Minuten schützen den Abgleich. Der Pool prüft 40 GiB Reserve, verwendet regulären Push ohne Force und erhält Quell-/Ziel-SHA. Fälligkeit nach Erfolg: drei Stunden, nach Fehler: fünf Minuten; ein Folgeprozess muss tatsächlich starten.

`github_publisher.py` veröffentlicht akzeptierte Gateway-Ergebnisse; ausstehende Veröffentlichung kann mit `--nur-veroeffentlichen` fortgesetzt werden. Vercel bezieht den Katalog aus dem konfigurierten Produktionsbranch `gateway1-abstractions`. Commit, Push, Deploymentzustand und tatsächlich ausgelieferter Alias sind getrennt zu prüfen. [Katalog](https://abstractions-two.vercel.app/) und [3D-Architektur](https://abstractions-two.vercel.app/3d.html) sind Produktansichten.

## Hilfsskripte, Containerrezepte und Entwicklungsentwürfe

`abstraction-manager/gateway_actions.py` implementiert einen weiteren lokalen HTTP-Einstieg auf Loopback-Port 18818: authentifiziertes `POST /runs` mit Laufkennung, Priorität und ein bis 40 Quellen sowie `GET /runs/<id>`. SQLite speichert Laufparameter und Zustand unter `~/.openclaw/state/actions-manager/runs.sqlite3`. Identische Läufe werden nicht erneut gestartet; veränderte Parameter zur gleichen ID werden abgewiesen. Beim Prozessneustart werden zuvor angenommene/laufende Einträge `unknown`. Der Wrapperaufruf hat eine Grenze von 19.500 Sekunden. Dieser Hilfseinstieg ist nicht der direkte aktuelle Projects-Workflow.

`abstraction-manager/container/compose.yaml`, `Dockerfile` und `run.sh` sind lokale Containerrezepte. Der Loop verlangt vorhandene OpenRouter-/GitHub-Zugänge und verwendet standardmäßig 43.200 Sekunden Pause nach einem Lauf (`ABSTRACTIONS_INTERVAL_SECONDS`). Das externe Volume `abstractions-manager_abstractions-state` hält den Workspace; das Rezept startet als eigener Benutzer und begrenzt Docker-Logdateien.  Die konkrete Modell-, Grammatik- und Werkzeugausstattung ist dem verwendeten Image und dessen Umgebung zuzuordnen.

`abstraction-manager/runner-setup/setup-runners.sh` ist ein separater administrativer Installer für repositorygebundene Runnerkonten und Dienste. Er prüft vorhandene Runner, Konten und Zielpfade vor Einrichtung und bezieht das Runnerarchiv mit festem Versions-/Prüfsummenbezug. 

`abstraction-manager/development/` bewahrt Rekonstruktionen, Rolloutwerkzeuge und isolierte Transporttests. `work/abstractions-observer/source-contract-v2-draft/` ist ein Entwurf, kein automatisch geladener Ersatz aktiver Module. `*.before-*`, Sicherungen und weitere Arbeitsbäume bleiben historische beziehungsweise separate Fassungen. Die Workspace-Dokumentationszuordnung erfasst diese Dateien mit ihrer Rolle; sie ersetzt keine commitgebundene Eingabe oder aktive Implementierung durch einen Entwurf.

## Fristen und Wiederaufnahme

| Grenze | Geltungsbereich |
| --- | --- |
| 240 Sekunden, drei Versuche je Modell | Gateway-Manager: Standardparameter einer Modellanfrage |
| 60 Sekunden, zwei Versuche je Modell | Aktueller direkter Actions-Runner |
| 30 Sekunden | Manager-Syntaxprüfungen |
| 300 Minuten | Aktueller Projects-Übersetzungsjob; keine Begrenzung der vorherigen GitHub-Warteschlange |
| 18.000 Sekunden | Separater Gateway-Batch-Empfang im lokalen Runner-Code |
| 20 MiB, 288 Versuche | Observer-Grenzen für einzelne Antwort-/Logarchive und Beobachtungsversuche |
| Drei Stunden / fünf Minuten | Review- und Poolfälligkeit regulär / nach offenem Fehler; kein eigener Prozessstart |

Gitoperationen, Provideranfragen, Node-Abfrage, Batchempfang, Workflow und OpenClaw-Agent-Turn haben jeweils eigene Fristen. Bei API-Fehlern bleiben Quellen, Cursor, Claims und Ausgänge erhalten. Ein unbekannter Nodeversuch wird anhand derselben Identität abgefragt. Für das Review prüft die Rücklesung Inhalte und Spaltenstruktur, akzeptiert aber harmlose Markdown-Serializerunterschiede. Konkrete Testbefehle und Betriebseinstiege stehen in [Betrieb und reproduzierbare Prüfungen](https://github.com/KikiKari/OpenClaw/blob/gateway1/docs/abstractions/OPERATIONS.md); vollständige technische Zuordnung in `abstraction-manager/DOKUMENTATIONSINDEX.md`.
