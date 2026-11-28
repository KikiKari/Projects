#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "f36fe092e1fae88fe05ae35ef0f7f068be8900198315534362e2a224b5f478f5", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "python"}
# test-embeddings.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import tempfile
import requests

# Ensure PERPLEXITY_API_KEY is set
PERPLEXITY_API_KEY = os.environ.get('PERPLEXITY_API_KEY')
if not PERPLEXITY_API_KEY:
    print("PERPLEXITY_API_KEY is required", file=sys.stderr)
    sys.exit(1)

# Create temporary file path
out = os.path.join(tempfile.gettempdir(), 'perplexity-embeddings-test.json')

# Define payload
payload = {
    "input": [
        "Scientists explore the universe driven by curiosity.",
        "Curiosity compels us to seek explanations, not just observations.",
        "Historical discoveries began with curious questions.",
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
        "Philosophy examines the nature of curiosity."
    ],
    "model": "pplx-embed-v1-4b"
}

# Make API request
headers = {
    "Authorization": f"Bearer {PERPLEXITY_API_KEY}",
    "Content-Type": "application/json"
}

try:
    response = requests.post(
        'https://api.perplexity.ai/v1/embeddings',
        headers=headers,
        json=payload
    )
    
    # Write response to file
    with open(out, 'w') as f:
        f.write(response.text)
    
    code = response.status_code
    
except Exception as e:
    print(f"Error making request: {e}", file=sys.stderr)
    sys.exit(1)

print(f"embeddings_http={code}")

# Read and process the response
try:
    with open(out, 'r') as f:
        data = json.load(f)
except FileNotFoundError:
    data = {}
except json.JSONDecodeError:
    data = {}

# Extract information similar to jq command
result = {
    "keys": list(data.keys()) if isinstance(data, dict) else [],
    "model": data.get("model") if isinstance(data, dict) else None,
    "item_count": len(data.get("data", [])),
    "first_dim": len(data.get("data", [{}])[0].get("embedding", [])) if data.get("data") else 0,
    "error": data.get("error") if isinstance(data, dict) else None
}

print(json.dumps(result, indent=2))
