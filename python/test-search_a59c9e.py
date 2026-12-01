#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "b2a1918738221cdd9b9458532dead138839c27f565f43deade923ae41c861767", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "python"}
# test-search.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json
import tempfile
import urllib.request
import urllib.error

def main():
    # Ensure PERPLEXITY_API_KEY is set
    api_key = os.environ.get('PERPLEXITY_API_KEY')
    if not api_key:
        raise ValueError("PERPLEXITY_API_KEY is required")

    # Get command line arguments or defaults
    query = sys.argv[1] if len(sys.argv) > 1 else "Perplexity API Platform"
    
    # Get environment variables or defaults
    max_results = int(os.environ.get('PERPLEXITY_MAX_RESULTS', '3'))
    max_tokens_per_page = int(os.environ.get('PERPLEXITY_MAX_TOKENS_PER_PAGE', '256'))
    
    # Determine output file path
    tmpdir = os.environ.get('TMPDIR', '/tmp')
    out_file = os.path.join(tmpdir, 'perplexity-search-test.json')

    # Prepare request data
    data = {
        'query': query,
        'max_results': max_results,
        'max_tokens_per_page': max_tokens_per_page
    }
    
    # Create JSON payload
    json_data = json.dumps(data).encode('utf-8')
    
    # Create request
    req = urllib.request.Request(
        'https://api.perplexity.ai/search',
        data=json_data,
        headers={
            'Authorization': f'Bearer {api_key}',
            'Content-Type': 'application/json'
        }
    )
    
    # Make request and handle response
    try:
        with urllib.request.urlopen(req) as response:
            http_code = response.getcode()
            response_data = response.read()
            
        # Write response to file
        with open(out_file, 'wb') as f:
            f.write(response_data)
            
    except urllib.error.HTTPError as e:
        http_code = e.code
        response_data = e.read()
        
        # Write response to file even on error
        with open(out_file, 'wb') as f:
            f.write(response_data)
            
    except Exception as e:
        print(f"Error making request: {e}", file=sys.stderr)
        return 1

    # Print HTTP status code
    print(f"search_http={http_code}")
    
    # Process and display results
    try:
        with open(out_file, 'r') as f:
            json_content = json.load(f)
    except json.JSONDecodeError:
        print('{"keys": [], "result_count": 0, "first": null}')
        return 0
    
    # Extract keys
    keys = list(json_content.keys()) if isinstance(json_content, dict) else []
    
    # Get results array (check both 'results' and 'data' fields)
    results = json_content.get('results') or json_content.get('data') or []
    result_count = len(results)
    
    # Get first result
    first_result = results[0] if results else None
    
    # Output processed results
    output = {
        'keys': keys,
        'result_count': result_count,
        'first': first_result
    }
    
    print(json.dumps(output, indent=None))

if __name__ == '__main__':
    sys.exit(main())
