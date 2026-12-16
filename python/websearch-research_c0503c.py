#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "785c100d00772720d2a4ba14c232ced34e3aaed6c0ebb601c877f5e0dcf87697", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "python"}
# websearch-research.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.sh "Beschreibung des Problems"

import json
import os
import sys
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path


def openrouter_content(payload):
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    request = urllib.request.Request(
        "https://openrouter.ai/api/v1/chat/completions",
        data=data,
        headers={
            "Authorization": f"Bearer {os.environ.get('OPENROUTER_API_KEY', '')}",
            "Content-Type": "application/json",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(request) as response:
            body = response.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as error:
        try:
            body = error.read().decode("utf-8", errors="replace")
        except Exception:
            return "Keine Ergebnisse"
    except Exception:
        return "Keine Ergebnisse"

    try:
        parsed = json.loads(body)
        content = parsed["choices"][0]["message"]["content"]
    except Exception:
        return "Keine Ergebnisse"

    if content is None or content is False:
        return "Keine Ergebnisse"
    if isinstance(content, str):
        return content
    return json.dumps(content, ensure_ascii=False)


def main():
    query = sys.argv[1] if len(sys.argv) > 1 else ""
    output_dir_arg = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else "./research"

    if not query:
        print(f'Verwendung: {sys.argv[0]} "Problem Beschreibung" [OUTPUT_DIR]')
        return 1

    output_dir = Path(output_dir_arg)
    output_dir.mkdir(parents=True, exist_ok=True)

    now = datetime.now().astimezone()
    output_file = output_dir / f"incident_{now:%Y%m%d_%H%M%S}.md"
    datum = f"{now:%a %b} {now.day:2d} {now:%H:%M:%S %Z %Y}"

    with output_file.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write("# Incident Research\n")
        handle.write(f"Datum: {datum}\n")
        handle.write(f"Query: {query}\n")
        handle.write("\n")

        # 1. EXA für schnelle Recherche
        handle.write("## 1. Schnelle Recherche (EXA)\n")
        handle.write(
            openrouter_content(
                {
                    "model": "openai/gpt-5.6-terra",
                    "messages": [{"role": "user", "content": query}],
                    "plugins": [{"id": "web", "engine": "exa", "max_results": 5}],
                }
            )
            + "\n"
        )

        handle.write("\n")
        handle.write("---\n")

        # 2. Verifizierte Quellen (Perplexity) falls verfügbar
        handle.write("## 2. Verifizierte Fakten (Perplexity)\n")
        handle.write(
            openrouter_content(
                {
                    "model": "perplexity/sonar:online",
                    "messages": [
                        {"role": "user", "content": f"{query} troubleshooting"}
                    ],
                }
            )
            + "\n"
        )

        handle.write("\n")

    print(f"Gespeichert in: {output_file}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
