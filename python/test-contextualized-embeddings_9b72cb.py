#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "ac965a7bd46dab92bed0ca88d834729cad6424cd63bd8be880afcb08894aad15", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "python"}
# test-contextualized-embeddings.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import tempfile
import requests

# Ensure PERPLEXITY_API_KEY is set
perplexity_api_key = os.environ.get('PERPLEXITY_API_KEY')
if not perplexity_api_key:
    print("PERPLEXITY_API_KEY is required", file=sys.stderr)
    sys.exit(1)

# Create temporary output file
out = os.path.join(tempfile.gettempdir(), 'perplexity-contextualized-embeddings-test.json')

# Prepare payload
payload = {
    "input": [
        [
            "OpenClaw can route web search through Perplexity.",
            "The Perplexity MCP server exposes search and reasoning tools.",
            "Contextualized embeddings improve document chunk retrieval."
        ]
    ],
    "model": "pplx-embed-context-v1-4b"
}

# Set headers
headers = {
    "Authorization": f"Bearer {perplexity_api_key}",
    "Content-Type": "application/json"
}

# Make the request
try:
    response = requests.post(
        "https://api.perplexity.ai/v1/contextualizedembeddings",
        headers=headers,
        json=payload
    )
    
    # Write response to file
    with open(out, 'w') as f:
        f.write(response.text)
    
    # Print HTTP status code
    print(f"contextualized_embeddings_http={response.status_code}")
    
    # Parse response for summary
    try:
        data = response.json()
    except json.JSONDecodeError:
        data = {}
    
    # Extract summary information
    summary = {
        "keys": list(data.keys()) if isinstance(data, dict) else [],
        "model": data.get("model") if isinstance(data, dict) else None,
        "document_count": len(data.get("data", [])) if isinstance(data, dict) else 0,
        "first_chunk_count": len(data.get("data", [{}])[0].get("data", [])) if isinstance(data, dict) and data.get("data") and len(data["data"]) > 0 else 0,
        "error": data.get("error") if isinstance(data, dict) else None
    }
    
    # Print summary as JSON
    print(json.dumps(summary, indent=2))
    
except requests.exceptions.RequestException as e:
    print(f"contextualized_embeddings_http=0")
    print(json.dumps({
        "keys": [],
        "model": None,
        "document_count": 0,
        "first_chunk_count": 0,
        "error": str(e)
    }, indent=2))
