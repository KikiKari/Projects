#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "d93238e1b03b728de5f2ef5fa7c43c603d0ec757796027034411246c3d9e5e78", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "python"}
# test-agent.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import requests

# PERPLEXITY_API_KEY is required
perplexity_api_key = os.getenv('PERPLEXITY_API_KEY')
if not perplexity_api_key:
    raise EnvironmentError("PERPLEXITY_API_KEY is required")

prompt = sys.argv[1] if len(sys.argv) > 1 else "Compare recent open-source LLMs in terms of performance, licensing, and practical use."
out = os.path.join(os.getenv('TMPDIR', '/tmp'), 'perplexity-agent-test.json')

url = "https://api.perplexity.ai/v1/agent"
headers = {
    "Authorization": f"Bearer {perplexity_api_key}",
    "Content-Type": "application/json"
}
data = {
    "preset": "fast-search",
    "input": prompt
}

response = requests.post(url, headers=headers, json=data)
code = response.status_code

with open(out, 'w') as f:
    f.write(response.text)

print(f"agent_http={code}")

response_data = response.json()
result = {
    "keys": list(response_data.keys()),
    "id": response_data.get("id"),
    "status": response_data.get("status"),
    "output_count": len(response_data.get("output", [])),
    "error": response_data.get("error")
}

print(json.dumps(result))
