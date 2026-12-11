#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "ceab1627b29b37538e97a6cc9fcdb43e50b0c5a5a98711054b50800c07a1d422", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "javascript"}
// test-contextualized-embeddings.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('fs');

const apiKey = process.env.PERPLEXITY_API_KEY;
if (!apiKey) {
  console.error('PERPLEXITY_API_KEY is required');
  process.exit(1);
}

const out = (process.env.TMPDIR || '/tmp') + '/perplexity-contextualized-embeddings-test.json';

const payload = JSON.stringify({
  input: [[
    "OpenClaw can route web search through Perplexity.",
    "The Perplexity MCP server exposes search and reasoning tools.",
    "Contextualized embeddings improve document chunk retrieval."
  ]],
  model: "pplx-embed-context-v1-4b"
});

function jqDefault(value, fallback) {
  return (value === undefined || value === null || value === false) ? fallback : value;
}

function jqLength(value) {
  if (value === null || value === undefined) return 0;
  if (Array.isArray(value)) return value.length;
  if (typeof value === 'string') return Array.from(value).length;
  if (typeof value === 'object') return Object.keys(value).length;
  if (typeof value === 'number') return Math.abs(value);
  throw new Error('length cannot be applied to boolean');
}

function jqKeys(value) {
  if (Array.isArray(value)) return value.map((_, i) => i);
  if (value && typeof value === 'object') return Object.keys(value).sort();
  throw new Error('keys cannot be applied to ' + (value === null ? 'null' : typeof value));
}

(async () => {
  const res = await fetch('https://api.perplexity.ai/v1/contextualizedembeddings', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json'
    },
    body: payload
  });

  const body = await res.text();
  fs.writeFileSync(out, body);

  console.log(`contextualized_embeddings_http=${res.status}`);

  const json = JSON.parse(body);

  const data = jqDefault(json.data, []);
  const first = Array.isArray(data) ? data[0] : undefined;
  const firstData = jqDefault(first && first.data, []);

  const summary = {
    keys: jqKeys(json),
    model: jqDefault(json.model, null),
    document_count: jqLength(data),
    first_chunk_count: jqLength(firstData),
    error: jqDefault(json.error, null)
  };

  console.log(JSON.stringify(summary, null, 2));
})().catch(err => {
  console.error(err && err.message ? err.message : err);
  process.exit(1);
});
