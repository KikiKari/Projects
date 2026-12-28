# Abstraction Manager

Der Ausgabebranch enthält Portierungen in 16 Zielsprachen. Die GitHub-Actions-Verarbeitung wird über [`abstraktionen.yml`](https://github.com/KikiKari/Projects/blob/main/.github/workflows/abstraktionen.yml) auf `main` gestartet, planmäßig alle sechs Stunden oder manuell. Der direkte Runner `abstractions/runtime/runner_direct.py` verarbeitet Quellen, Modellantworten, Syntaxprüfung, Caches und Ausgabecommit.

Die Ergebnisse werden zusätzlich im [OpenClaw-Ausgabepool](https://github.com/KikiKari/OpenClaw/tree/gateway1-abstractions) zusammengeführt. Der [Katalog](https://abstractions-two.vercel.app/) bietet Sprachfilter, Dateisuche und Quelltextansicht.

## Architektur

![Rotierende 3D-Ansicht](docs/assets/architektur-rotation.gif)

[Interaktive 3D-Ansicht](https://abstractions-two.vercel.app/3d.html)

![Isometrische Architektur](docs/assets/architektur-iso.png)

Die Grafiken werden aus `docs/architektur.json` erzeugt:

```sh
python tools/render_3d.py docs/architektur.json docs/assets
```

## Abläufe

```mermaid
flowchart LR
    A[GitHub Actions] --> B[Quelleninventar]
    B --> C[Modellanfrage]
    C --> D[Syntaxprüfung]
    D --> E[Ausgabecommit]
    E --> F[OpenClaw-Ausgabepool]
    F --> G[Katalog]
```

## Abstraction Manager und Observer

Der Gateway-Manager verarbeitet die konfigurierten Quellen in einem Sechs-Stunden-Zyklus und verteilt Übersetzungsaufträge an die OpenClaw-Nodes. Der eigenständige Windows-Docker-Manager arbeitet in einem eigenen Zwölf-Stunden-Zyklus. Übersetzungen werden für die konfigurierten Zielsprachen erstellt und auf Syntax geprüft.

Der Observer läuft getrennt im Drei-Stunden-Takt ohne Chat-Zustellung. Er erfasst Zustände von Aufträgen, Transport, Anbietern und Veröffentlichungen und ordnet sie anhand seines erweiterbaren Fehlerkatalogs ein. Ein Katalogeintrag löst für sich keine automatische Korrektur aus.

## Modellphasen des Gateway-Managers

Node 5 (`openclaw-node5-abstractions`) läuft als nativer Windows-Worker. Node 6 (`openclaw-node6`) läuft auf demselben Host im Docker-Container `openclaw-node`. Beide verwenden Docker Model Runner. Der Windows-Companion und der eigenständige Container `abstractions-manager` sind separate Komponenten.

Gateway und Node 2 verwenden Ollama. Node 3 und Node 4 verwenden externe Modelle.

### Grundreihenfolge

- **Extern:** `openrouter/deepseek/deepseek-v4.1-flash-1017` → `openrouter/z-ai/glm-5.3` → `openrouter/qwen/qwen3-coder-next` → `openai/gpt-6-luna`.
- **Hybrid:** `ollama/gemma4:12b` → `ollama/qwen3.5:9b` → `openai/gpt-6-luna` → `openrouter/auto-code`.
- **Lokal:** `ollama/mimo-v2.6:9b` → `ollama/qwen3.5:9b` → `ollama/gemma4:12b` → `ollama/qwen3.5:4b` → `ollama/gemma4:e4b`.

### Modellphasen auf Node 5 und Node 6

Beide Worker überspringen `ollama/gemma4:12b` und verwenden für MiMo das Q4_K_M-Distillat. Ohne Modellvorgabe gelten nach der Filterung und Namensauflösung folgende Reihenfolgen.

- **Extern für beide Worker** `openrouter/deepseek/deepseek-v4.1-flash-1017` → `openrouter/z-ai/glm-5.3` → `openrouter/qwen/qwen3-coder-next` → `openai/gpt-6-luna`
- **Hybrid auf Node 5** `ai/qwen3.5:9b` → `openai/gpt-6-luna` → `openrouter/auto-code`
- **Lokal auf Node 5** `hf.co/bartowski/MiMo-V2.6-Distill-Qwen-9B-GGUF:Q4_K_M` → `ai/qwen3.5:9b` → `ai/qwen3.5:4b` → `ai/gemma4:e4b`
- **Hybrid auf Node 6** `docker.io/ai/qwen3.5:9b` → `openai/gpt-6-luna` → `openrouter/auto-code`
- **Lokal auf Node 6** `hf.co/bartowski/MiMo-V2.6-Distill-Qwen-9B-GGUF:Q4_K_M` → `docker.io/ai/qwen3.5:9b` → `docker.io/ai/qwen3.5:4b` → `docker.io/ai/gemma4:e4b`

[Modellphasen und Node-Zuordnung](https://app.notion.com/p/4288d8ad3db98125a962e3f774c3f4c5)
