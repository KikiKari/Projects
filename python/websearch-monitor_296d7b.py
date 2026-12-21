#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "88279ab99c6609c5551f9ade69c99876a84177f8fe48acbec38b798e80aadbcb", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "python"}
# websearch-monitor.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.py [TOPIC]

import json
import shutil
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.request import urlopen


DEFAULT_TOPIC = "Linux kernel security updates"


def decode_json_values(text):
    decoder = json.JSONDecoder()
    values = []
    position = 0

    while position < len(text):
        while position < len(text) and text[position].isspace():
            position += 1
        if position == len(text):
            break
        value, position = decoder.raw_decode(text, position)
        values.append(value)

    return values


def jq_raw(value):
    if isinstance(value, str):
        return value
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def jq_interpolation(value):
    if isinstance(value, str):
        return value
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def main():
    topic = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else DEFAULT_TOPIC

    print(f"Prüfe: {topic}")

    tvly = shutil.which("tvly")
    if tvly:
        result = subprocess.run(
            [
                tvly,
                "search",
                topic,
                "--topic",
                "news",
                "--time-range",
                "week",
                "--max-results",
                "5",
                "--include-answer",
                "advanced",
            ],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            check=False,
        )

        try:
            values = decode_json_values(result.stdout)
        except json.JSONDecodeError:
            return

        for value in values:
            answer = value.get("answer") if isinstance(value, dict) else None
            if answer is None:
                answer = "Keine Zusammenfassung verfügbar"
            print(jq_raw(answer))
        return

    url = f"http://localhost:8888/search?q={topic.replace(' ', '+')}&format=json"
    try:
        with urlopen(url) as response:
            payload = response.read().decode("utf-8")
    except HTTPError as error:
        payload = error.read().decode("utf-8", errors="replace")
    except (URLError, OSError, UnicodeDecodeError):
        payload = ""

    try:
        values = decode_json_values(payload)
        for value in values:
            if not isinstance(value, dict) or not isinstance(value.get("results"), list):
                raise ValueError("Ungültige Ergebnisse")
            for item in value["results"][:3]:
                if not isinstance(item, dict):
                    raise ValueError("Ungültiges Ergebnis")
                title = jq_interpolation(item.get("title"))
                result_url = jq_interpolation(item.get("url"))
                print(f"{title}\n{result_url}")
    except (json.JSONDecodeError, ValueError):
        print("SearXNG nicht verfügbar")


if __name__ == "__main__":
    main()
