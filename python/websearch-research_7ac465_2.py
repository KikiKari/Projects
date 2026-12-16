#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "5a65ddad6cb5ca6b0e0a4c950a10fe47e489c8f5862579050772b94d3dca3b4b", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "python"}
# websearch-research.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime


def shell_date() -> str:
    now = datetime.now().astimezone()
    return now.strftime("%a %b ") + f"{now.day:2d}" + now.strftime(" %H:%M:%S %Z %Y")


def jq_raw(value):
    if value is None or value is False:
        return "Keine Ergebnisse"
    if isinstance(value, str):
        return value
    if value is True:
        return "true"
    if isinstance(value, (int, float)):
        return str(value)
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def extract_content(body: bytes):
    try:
        text = body.decode("utf-8")
    except UnicodeDecodeError:
        return None

    try:
        data = json.loads(text)
    except json.JSONDecodeError:
        return None

    if data is None:
        return "Keine Ergebnisse"
    if not isinstance(data, dict):
        return None

    choices = data.get("choices")
    if not isinstance(choices, list) or not choices:
        return "Keine Ergebnisse"

    choice = choices[0]
    if not isinstance(choice, dict):
        return "Keine Ergebnisse"

    message = choice.get("message")
    if not isinstance(message, dict):
        return "Keine Ergebnisse"

    return jq_raw(message.get("content"))


def request_openrouter(payload: dict, content_type: str | None):
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    headers = {
        "Authorization": f"Bearer {os.environ.get('OPENROUTER_API_KEY', '')}",
        "Accept": "*/*",
    }
    if content_type is not None:
        headers["Content-Type"] = content_type

    request = urllib.request.Request(
        "https://openrouter.ai/api/v1/chat/completions",
        data=data,
        headers=headers,
        method="POST",
    )

    try:
        with urllib.request.urlopen(request) as response:
            body = response.read()
    except urllib.error.HTTPError as error:
        try:
            body = error.read()
        except Exception:
            return None
    except Exception:
        return None

    return extract_content(body)


def main() -> int:
    query = sys.argv[1] if len(sys.argv) > 1 else ""
    output_dir = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else "./research"

    if not query:
        print(f'Verwendung: {sys.argv[0]} "Problem Beschreibung" [OUTPUT_DIR]')
        return 1

    os.makedirs(output_dir, exist_ok=True)
    output_file = os.path.join(
        output_dir,
        f"incident_{datetime.now().strftime('%Y%m%d_%H%M%S')}.md",
    )

    with open(output_file, "w", encoding="utf-8") as file:
        file.write("# Incident Research\n")
        file.write(f"Datum: {shell_date()}\n")
        file.write(f"Query: {query}\n")
        file.write("\n")

        # 1. EXA für schnelle Recherche
        file.write("## 1. Schnelle Recherche (EXA)\n")
        content = request_openrouter(
            {
                "model": "openai/gpt-5.4-mini",
                "messages": [{"role": "user", "content": query}],
                "plugins": [{"id": "web", "engine": "exa", "max_results": 5}],
            },
            content_type="application/json",
        )
        if content is not None:
            file.write(content + "\n")

        file.write("\n")
        file.write("---\n")

        # 2. Verifizierte Quellen (Perplexity) falls verfügbar
        file.write("## 2. Verifizierte Fakten (Perplexity)\n")
        content = request_openrouter(
            {
                "model": "perplexity/sonar:online",
                "messages": [{"role": "user", "content": f"{query} troubleshooting"}],
            },
            content_type=None,
        )
        if content is not None:
            file.write(content + "\n")

        file.write("\n")

    print(f"Gespeichert in: {output_file}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
