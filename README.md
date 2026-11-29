# 🤖 Abstractions Manager

**Automatisierter Multi-Node Abstraction Manager.** Portiert OpenClaw-Scripts alle sechs
Stunden per Cron in **16 Zielsprachen**, prüft das Ergebnis gegen die laufende Umgebung und
pflegt daraus einen Status-Report sowie Dokumentations-Datenbanken.

Kein Übersetzer für sich, sondern eine Pipeline mit Zustand: Was schon portiert und geprüft
ist, wird nicht noch einmal angefasst.

---

## Bestehender Managerbestand und Schnellstart

```bash
# Manuell ausfuehren
python3 abstractions/ABSTRACTIONS_MANAGER.py

# Stand ansehen
python3 abstractions/ABSTRACTIONS_MANAGER.py status

# Zustand verwerfen (naechster Lauf portiert alles neu)
python3 abstractions/ABSTRACTIONS_MANAGER.py reset
```

Als Cron alle sechs Stunden:

```
0 */6 * * * /usr/bin/python3 /pfad/zu/ABSTRACTIONS_MANAGER.py
```

Umgebung: `abstractions/.env.example` als Vorlage kopieren. Erstinstallation:
`abstractions/initialize_repo.sh`.

---

## Architektur

<div align="center">

![Rotierende 3D-Ansicht der Architektur](docs/assets/architektur-rotation.gif)

**[▶ Interaktive 3D-Ansicht öffnen](https://abstractions-two.vercel.app/3d.html)** — ziehen zum Drehen, Rad zum Zoomen,
Umschalter zwischen isometrisch und perspektivisch.

</div>

### Isometrische Ansicht

![Isometrische Schichtansicht](docs/assets/architektur-iso.png)

| Schicht | Wo | Verantwortung |
|---|---|---|
| **Eingaben** | `.env.example`, `initialize_repo.sh` | Quell-Scripts und Umgebung |
| **Portierung** | `create_abstraction.py`, `json_processor.js` | ein Script in zehn Zielsprachen übersetzen |
| **Verwaltung** | `db_manager.py`, `logger.py`, `exceptions.py` | Zustand halten, protokollieren, Fehler benennen |
| **Prüfung** | `check-live.js`, `CODE_REVIEW_FULL.md` | funktioniert das Portierte überhaupt |
| **Ausgabe** | Status-Report, Doku-Datenbanken | was ist wo in welchem Zustand |

Eigene Exception-Klassen (`exceptions.py`) statt roher `Exception` sind kein Stilfrage:
Ein Cron-Lauf ohne Aufsicht muss im Protokoll unterscheidbar machen, ob eine Zielsprache
fehlschlug, die Datenbank klemmte oder die Eingabe kaputt war.

Beide Bilder entstehen aus `docs/architektur.json`:

```bash
python tools/render_3d.py docs/architektur.json docs/assets
```

---

## Abläufe

### Ein Cron-Lauf

```mermaid
sequenceDiagram
    autonumber
    participant C as Cron (alle 6 h)
    participant M as ABSTRACTIONS_MANAGER.py
    participant S as State / db_manager
    participant A as create_abstraction.py
    participant L as logger.py

    C->>M: Lauf starten
    M->>S: letzten Zustand laden
    S-->>M: welche Scripts, welche Sprachen, welcher Stand
    loop je Script ohne aktuelle Portierung
        M->>A: portieren
        alt Portierung gelingt
            A-->>M: Ergebnis je Zielsprache
            M->>S: Stand fortschreiben
            M->>L: Erfolg protokollieren
        else Zielsprache scheitert
            A-->>M: eigene Exception mit Sprache und Grund
            M->>L: Fehler protokollieren, Lauf geht weiter
            Note over M: Eine gescheiterte Sprache darf<br/>die anderen nicht mitreissen.
        end
    end
    M-->>C: Status-Report
```

### Zustand, Statusabfrage, Reset

```mermaid
sequenceDiagram
    autonumber
    actor N as Nutzer
    participant M as ABSTRACTIONS_MANAGER.py
    participant S as State

    alt Status abfragen
        N->>M: status
        M->>S: lesen
        S-->>M: je Script: Sprachen fertig / offen / gescheitert
        M-->>N: Uebersicht
    else manuell ausfuehren
        N->>M: run
        M->>M: derselbe Ablauf wie im Cron
        M-->>N: Bericht
    else zuruecksetzen
        N->>M: reset
        M->>S: Stand verwerfen
        Note over S: Danach portiert der naechste Lauf<br/>alles neu — das ist teuer und<br/>deshalb ein eigener Befehl.
        M-->>N: Zustand geleert
    end
```

### Warum die Portierung geprüft wird

```mermaid
sequenceDiagram
    autonumber
    participant A as create_abstraction.py
    participant K as check-live.js
    participant R as CODE_REVIEW_FULL.md

    A-->>K: portierte Fassung
    K->>K: gegen die laufende Umgebung pruefen
    alt laeuft
        K-->>A: als fertig markieren
    else laeuft nicht
        K-->>A: als gescheitert markieren, mit Grund
    end
    Note over A,R: Uebersetzter Code, der nie ausgefuehrt<br/>wurde, ist eine Vermutung. Der Live-Check<br/>macht daraus eine Aussage.
```


---

## Die Bausteine

| Datei | Aufgabe |
|---|---|
| `ABSTRACTIONS_MANAGER.py` | Ablaufsteuerung, Cron-Einstieg, `status` und `reset` |
| `create_abstraction.py` | die eigentliche Portierung je Zielsprache |
| `db_manager.py` | Zustand und Dokumentations-Datenbanken |
| `json_processor.js` | Verarbeitung im Node-Teil der Kette |
| `check-live.js` | prüft die portierte Fassung gegen die laufende Umgebung |
| `logger.py` | Protokoll, das einen unbeaufsichtigten Lauf nachvollziehbar macht |
| `exceptions.py` | eigene Fehlerklassen statt roher `Exception` |
| `CODE_REVIEW_FULL.md` | vollständige Durchsicht des Codes |
| `ABSTRACTIONS_MANAGER.md` | ausführliche Beschreibung der Steuerung |

Im Branch liegt außerdem `python-hardener-workspace/` — die Eval-Suite, mit der die
Härtung der erzeugten Skripte gemessen wurde.

---

## Warum eigene Fehlerklassen

Ein Lauf ohne Aufsicht ist nur so gut wie sein Protokoll. `exceptions.py` unterscheidet, ob

- eine **Zielsprache** fehlschlug (neun andere laufen weiter),
- die **Datenbank** klemmte (Lauf abbrechen, Zustand nicht verfälschen),
- die **Eingabe** kaputt war (Script überspringen, melden).

Mit einer rohen `Exception` stünde in allen drei Fällen dieselbe Zeile im Log — und der
nächste Lauf würde denselben Fehler wieder machen.

---

## Aufbau

```
abstractions/ABSTRACTIONS_MANAGER.py    Ablaufsteuerung
abstractions/create_abstraction.py      Portierung
abstractions/db_manager.py              Zustand und Doku-DB
abstractions/json_processor.js          Node-Teil der Kette
abstractions/check-live.js              Live-Pruefung
abstractions/logger.py                  Protokoll
abstractions/exceptions.py              Fehlerklassen
abstractions/initialize_repo.sh         Erstinstallation
abstractions/.env.example               Umgebungsvorlage
abstractions/python-hardener-workspace/ Eval-Suite der Haertung
public/3d.html                          interaktive Architekturansicht
tools/render_3d.py                      erzeugt Standbild und GIF
docs/architektur.json                   Schichtbeschreibung
```

---

## Grenzen

- **Portierung ist keine Übersetzung.** Was in einer Sprache idiomatisch ist, ist es in der
  nächsten nicht. Der Live-Check sagt, ob es läuft — nicht, ob es schön ist.
- **Die Zielsprachen werden unabhängig behandelt.** Der Lauf ist deshalb so gebaut, dass eine
  gescheiterte Sprache die anderen nicht mitreißt.
- **`reset` ist teuer.** Danach wird alles neu portiert. Deshalb ein eigener Befehl und keine
  Option.
- **Sechs Stunden sind ein Kompromiss.** Häufiger kostet Kontingent, seltener lässt Stände
  veralten.

## Abstraction Manager: Betrieb und Entwicklungsstand

Der Manager unterstützt 16 Zielsprachen: JavaScript, Perl 5, PowerShell, Python, Shell, Tcl, Raku, Ruby, Lua, Go, Java, C, C++, PHP, F# und CSS. Alle Projects-Branches dienen als Quellen; CSS berücksichtigt HTML mit vorhandenen Stilen.

Die Übersetzung verwendet drei Modellphasen: eine externe Kette pro Node, einen hybriden Durchlauf und lokale Modelle für die verbleibende Zykluszeit, soweit der jeweilige Betriebsort lokale Modelle bereitstellt. Die Modellreihenfolgen und Node-Zuordnungen stehen in der [Abstraction Manager – Entwicklungsumgebung](https://app.notion.com/p/4168d8ad3db980e58e8ddf225d6d4aa0). `ABSTRACTIONS_MODELL` ersetzt bei Bedarf die Standardauswahl; Zugangsdaten stammen aus der Umgebung.

`OpenClaw@gateway1` enthält Gateway-Manager und Transport. `Projects@abstractions` ist zusätzliche Arbeits- und Veröffentlichungsfläche; fehlende Übersetzungsinhalte werden einseitig unter Erhalt von Varianten nach `OpenClaw@gateway1-abstractions` übernommen. Der eigenständige Container arbeitet im Zwölf-Stunden-Takt, der Gateway-Manager im Sechs-Stunden-Takt und der Observer-Cron im Drei-Stunden-Takt.

```mermaid
flowchart LR
  S[Projects Quellen] --> R[Runner Manager]
  R --> G[Gateway Koordination]
  G --> W[Worker Nodes]
  W --> G
  G -->|authentifizierte Ergebnisse| R
  R --> P[Projects abstractions]
  P --> O[Observer und Abgleich]
  O --> K[OpenClaw gateway1-abstractions]
  K --> V[Automatisches Deployment]
```

Der [Projects-Workflow auf main](https://github.com/KikiKari/Projects/blob/main/.github/workflows/abstraktionen.yml) verwendet den neuen Runner-Manager. Ein produktiver Gesamtlauf mit Node-Ausführung und authentifizierter Rückgabe ist noch nachzuweisen. Ein manueller Gateway-Observer-Lauf ist abgeschlossen und in der Datenbank erfasst.

Der [aktuelle Arbeitsstand](https://github.com/KikiKari/OpenClaw/tree/gateway1-abstractions#aktueller-arbeitsstand) zählt versionierte Dateien automatisch; [STATUS.md](https://github.com/KikiKari/OpenClaw/blob/gateway1-abstractions/STATUS.md) enthält Laufdetails. Bestehende Mermaid-Abläufe, Three.js-Ansicht, Grafiken und Generatoren bleiben erhalten.


## Quellenindex und Observer

Der Manager verarbeitet Quellen aus den konfigurierten Repositories einschließlich aller Projects-Branches für 16 Zielsprachen. Projects@abstractions ist eine zusätzliche Arbeits- und Veröffentlichungsfläche; OpenClaw@gateway1 enthält den Gateway-Manager und OpenClaw@gateway1-abstractions den veröffentlichten Katalog. Der einseitige Abgleich ergänzt fehlende Projects-Übersetzungen im OpenClaw-Ausgabezweig und erhält Varianten, Mermaid, Three.js, Ansichten, Grafiken und Generatoren.

Der Projects-Runner stellt einen commitgebundenen Quellenindex als Actions-Artefakt bereit. Der Observer aktualisiert seinen Index im Drei-Stunden-Takt und vergleicht Repository, Branch und Commit; abweichende Commits bleiben getrennt. Der Manager verwendet indizierte Checkouts mit 1.800 Sekunden Zeitlimit und bricht bei fehlgeschlagenem Spiegelabgleich ab.

Observer-Befunde aus Actions, Vercel und Anbieterantworten werden projektbezogenen Linear-Issues zugeordnet; kritische Befunde können Projektaktivitäten erzeugen. Issue-Benachrichtigungen an Slack sind belegt. Der produktive Projects-Lauf mit Node-Ausführung, authentifizierter Rückgabe und Indexabgleich wird gesondert nachgewiesen. Laufzeit-Secrets stammen aus bestehenden Umgebungen.


## Abstraction Manager – Betriebswege

[Projects@abstractions](https://github.com/KikiKari/Projects/tree/abstractions) ist Arbeits- und zusätzliche Veröffentlichungsfläche. [OpenClaw@gateway1](https://github.com/KikiKari/OpenClaw/tree/gateway1) enthält Gateway-Manager und Komponenten. [OpenClaw@gateway1-abstractions](https://github.com/KikiKari/OpenClaw/tree/gateway1-abstractions) ist Ausgabe- und Katalogpool. Der Observer übernimmt fehlende Projects-Übersetzungen einseitig in den Pool, dedupliziert identische Inhalte und erhält abweichende Varianten. Eine Rücksynchronisierung nach Projects findet nicht statt; Mermaid, Three.js, Ansichten, Grafiken und Generatoren in Projects bleiben erhalten.

Der Projects-Workflow auf main läuft alle sechs Stunden oder manuell. Er stellt Quellenindex und Gateway-Auftrag bereit; OpenClaw-Nodes bearbeiten zugewiesene Teilaufträge, deren authentifizierte Rückgabe vor Veröffentlichung geprüft wird. Der unabhängige lokale Docker-Container arbeitet in seinem eigenen Zwölf-Stunden-Takt. Die 16 Zielsprachen umfassen JavaScript, Perl 5, PowerShell, Python, Shell, Tcl, Raku, Ruby, Lua, Go, Java, C, C++, PHP, F# und CSS.

Der getrennte Observer wird alle drei Stunden aufgerufen und ordnet GitHub-Actions-, Vercel-, Index- und Batchzustände nach Lauf, Commit, Repository und Projekt zu. Er berücksichtigt Dependabot, API-Transport, Berechtigungen, Rate- und Nutzungslimits, Billing und einen erweiterbaren Fehlerkatalog. Linear-Issues werden projektbezogen dedupliziert und priorisiert; die Observer-Entwicklung wird getrennt geführt. Projektaktivitäten können über konfigurierte Linear-Slack-Verknüpfungen zugestellt werden. Der lokale Poolabgleich ist nach Erfolg für drei Stunden und nach Fehler für fünf Minuten vorgesehen; laufende Prozesse verwenden ihre geladene Fassung.

Checkout mit isoliertem Git-Index und exakten Dateinamen hat ein Limit von 3.000 Sekunden. Der aktuelle Workflow begrenzt den Ergebnisempfang anhand der verbleibenden Jobzeit und meldet seinen Wartestatus. Ein Abgleich ohne neue Inhalte erzeugt keinen neuen Commit. Lauf, Artefakte, Node-Ausführung, authentifizierte Rückgabe und Veröffentlichung werden getrennt nachgewiesen.

## Observer: Triage und Wiederaufnahme

Der Gateway-Observer bündelt die Befunde eines Laufs in einer dauerhaften Outbox und erstellt pro Lauf mit Befunden ein priorisiertes Linear-Triage-Issue. Offene Zusammenfassungen werden bei späteren Läufen erneut übertragen und anhand einer stabilen Kennung sowie bestätigter Rücklesung abgeglichen. Erst danach können identische, unveränderte Kopien ohne zusätzliche Bearbeitungsmetadaten automatisch archiviert werden. Abweichende und lediglich ähnliche Issues bleiben bestehen.

Qualitäts-, Sicherheits- und weitere Einzelbefunde werden zusätzlich wiederaufnehmbar und priorisiert bestehenden oder neuen Issues im zuständigen Projekt zugeordnet; wiederholte Workflow-Abbrüche bleiben in der Sammeltriage. Der Fehlerkatalog stellt Bewertungs- und Handlungsoptionen bereit. Bei nachgewiesenen Zugangsdaten in einer anhand von Commit und Hash bestätigten Quelle schließt die lokale Batch-Vorbereitung genau diese Quellfassung aus. Der Teilauftrag endet als fehlgeschlagen; andere Teilaufträge können weiterlaufen. Weitere automatische Korrekturen und Ausschlussarten sind dadurch noch nicht abgedeckt.

## Modellphasen: Gateway-Konfiguration

Die produktive Gateway-Datei `skills/script-abstractions-manager/scripts/model_phases.py` definiert derzeit diese Reihenfolge (Modellkennungen einschließlich Anbieterpräfix):

- Extern: `openai/gpt-6.1-terra` → `openrouter/qwen/qwen3-coder` → `openrouter/deepseek/deepseek-v3` → `openrouter/qwen/qwen3-235b-a22b-2507` → `openai/gpt-5.6-terra` → `openrouter/meta-llama/llama-4-maverick` → `openai/gpt-5.4-mini` → `openai/gpt-5.6-luna` → `openai/gpt-5.6-sol` → `openrouter/auto`.
- Hybrid: `openrouter/qwen/qwen3-235b-a22b-2507` → `openrouter/qwen/qwen3-coder` → `openrouter/deepseek/deepseek-v3` → `openai/gpt-6.1-terra` → `openai/gpt-5.6-terra` → `ollama/deepcoder:14b-preview-q4_K_M` → `ollama/gemma4:12b` → `ollama/ministral-3:14b` → `ollama/deepseek-r1:8b` → `ollama/ministral-3:8b` → `ollama/nemotron-3-nano:4b` → `openrouter/auto`.
- Lokal: `ollama/deepcoder:14b-preview-q4_K_M` → `ollama/gemma4:12b` → `ollama/ministral-3:14b` → `ollama/deepseek-r1:8b` → `ollama/ministral-3:8b` → `ollama/qwen3:8b` → `ollama/nemotron-3-nano:4b` → `ollama/gemma4:e4b` → `ollama/llama3.2:3b`.

**Node-Zuordnung:** Das Gateway (Node1) und Node2 stellen lokale Ollama-Modelle bereit. Node3, Node4, Node5-Abstractions und Node6 arbeiten als eigenständige Worker ohne eigenen Ollama-Dienst; sie verwenden für ihre Aufträge die geeigneten externen Modelle. Node5-Abstractions ist der zusätzliche pluginfähige Windows-Node-Host für `abstractions.translate.v1`; der native Windows-Companion ist davon getrennt. Die eigenständigen Windows-Docker-Container `abstractions-manager` und `openclaw-node` verwenden den Docker Model Runner mit `ai/`-Modellkennungen und einer eigenen, vom Gateway getrennten Modellsteuerung. `ABSTRACTIONS_MODELL` kann die Standardauswahl ersetzen; Modellliste, Versuchsanzahl und Timeout werden im Auftrag übergeben. Eine Syntaxprüfung ist eine fachliche Prüfung der jeweiligen Programmiersprache.
