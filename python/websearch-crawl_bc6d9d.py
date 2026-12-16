#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "48e751cc31af72ae46323c0313d6c7df212999cad1d3a47986a50d1dc5317770", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "python"}
# websearch-crawl.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

import datetime
import json
import os
import sys
import time
import urllib.error
import urllib.request

SENTINEL = object()


def parse_json(text):
    try:
        return json.loads(text)
    except Exception:
        return SENTINEL


def jq_raw(value):
    if isinstance(value, str):
        return value
    return json.dumps(value, indent=2, ensure_ascii=False)


def pretty_print_json(text):
    if not text.strip():
        return
    data = parse_json(text)
    if data is SENTINEL:
        print("jq: error: Could not parse JSON", file=sys.stderr)
    else:
        print(json.dumps(data, indent=2, ensure_ascii=False))


def get_firecrawl_api_key():
    key = os.environ.get("FIRECRAWL_API_KEY")
    if key:
        return key

    env_path = os.path.expanduser("~/.openclaw/openclaw.env")
    try:
        with open(env_path, "r", encoding="utf-8", errors="replace") as f:
            lines = [line.rstrip("\n") for line in f if "OPENROUTER" in line]
    except OSError:
        return ""

    values = []
    for line in lines:
        if '"' in line:
            parts = line.split('"')
            if len(parts) > 1:
                values.append(parts[1])
        else:
            values.append(line)
    return "\n".join(values)


def http_request(url, data=None, headers=None):
    try:
        req = urllib.request.Request(
            url,
            data=data,
            headers=headers or {},
            method="POST" if data is not None else "GET",
        )
        with urllib.request.urlopen(req) as resp:
            return resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        try:
            return e.read().decode("utf-8", errors="replace")
        except Exception:
            return ""
    except Exception:
        return ""


def main():
    website_url = sys.argv[1] if len(sys.argv) > 1 else ""
    output_dir = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else "./crawled"
    firecrawl_api_key = get_firecrawl_api_key()

    if not website_url:
        print(f"Verwendung: {sys.argv[0]} <URL> [OUTPUT_DIR]")
        sys.exit(1)

    try:
        os.makedirs(output_dir, exist_ok=True)
    except OSError as e:
        print(f"mkdir: {e}", file=sys.stderr)

    print(f"Crawling {website_url}...")

    payload = json.dumps({
        "url": website_url,
        "limit": 100,
        "scrapeOptions": {"formats": ["markdown"]},
    }).encode("utf-8")

    crawl_response = http_request(
        "https://api.firecrawl.dev/v1/crawl",
        data=payload,
        headers={
            "Authorization": f"Bearer {firecrawl_api_key}",
            "Content-Type": "application/json",
        },
    )

    crawl_data = parse_json(crawl_response)
    crawl_id = None
    if isinstance(crawl_data, dict):
        value = crawl_data.get("id")
        if value is not None and value is not False:
            crawl_id = jq_raw(value)
            if crawl_id == "":
                crawl_id = None

    if not crawl_id:
        print("Fehler: Crawl konnte nicht gestartet werden")
        pretty_print_json(crawl_response)
        sys.exit(1)

    print(f"Crawl ID: {crawl_id}")

    while True:
        status_response = http_request(
            f"https://api.firecrawl.dev/v1/crawl/{crawl_id}",
            headers={"Authorization": f"Bearer {firecrawl_api_key}"},
        )

        status_data = parse_json(status_response)
        if isinstance(status_data, dict):
            status_value = status_data.get("status")
            if status_value is None or status_value is False:
                status = "unknown"
            else:
                status = jq_raw(status_value)
        else:
            status = ""

        print(f"Status: {status}")

        if status == "completed":
            filename = f"{datetime.datetime.now().strftime('%Y%m%d')}_crawl.json"
            path = os.path.join(output_dir, filename)
            try:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(status_response + "\n")
            except OSError as e:
                print(f"{path}: {e}", file=sys.stderr)
            print(f"Gespeichert in {output_dir}")
            break
        elif status == "failed":
            print("Crawl fehlgeschlagen")
            sys.exit(1)

        time.sleep(5)


if __name__ == "__main__":
    main()
