#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "bb7aaf73648b8f439ad03179d49dace55048434c8e395577317ad1406396c5b7", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "javascript"}
// test-embeddings.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import os from 'os';
import https from 'https';
import { spawnSync } from 'child_process';

const apiKey = process.env.PERPLEXITY_API_KEY;
if (!apiKey) {
  console.error('PERPLEXITY_API_KEY is required');
  process.exit(1);
}

const out = `${process.env.TMPDIR || '/tmp'}/perplexity-embeddings-test.json`;

const payload = JSON.stringify({
  input: [
    "Scientists explore the universe driven by curiosity.",
    "Curiosity compels us to seek explanations, not just observations.",
    "Historical discoveries began with curious questions.",
    "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
    "Philosophy examines the nature of curiosity."
  ],
  model: "pplx-embed-v1-4b"
});

const options = {
  hostname: 'api.perplexity.ai',
  port: 443,
  path: '/v1/embeddings',
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${apiKey}`,
    'Content-Type': 'application/json',
    'Content-Length': payload.length
  }
};

const req = https.request(options, (res) => {
  const chunks = [];
  
  res.on('data', (chunk) => {
    chunks.push(chunk);
  });
  
  res.on('end', () => {
    const data = Buffer.concat(chunks);
    fs.writeFileSync(out, data);
    
    console.log(`embeddings_http=${res.statusCode}`);
    
    try {
      const jsonData = JSON.parse(data.toString());
      const result = {
        keys: Object.keys(jsonData),
        model: jsonData.model || null,
        item_count: (jsonData.data || []).length,
        first_dim: ((jsonData.data || [])[0]?.embedding || []).length,
        error: jsonData.error || null
      };
      console.log(JSON.stringify(result, null, 2));
    } catch (err) {
      console.error('Failed to parse JSON response');
      process.exit(1);
    }
  });
});

req.on('error', (error) => {
  console.error('Request failed:', error.message);
  process.exit(1);
});

req.write(payload);
req.end();
