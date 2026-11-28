#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "66c7e25bc6d10b4c1f49dd54cc0b41f140d90c38244da4dc86194366afb6ce18", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "javascript"}
// test-agent.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');
const https = require('https');
const { execSync } = require('child_process');

// PERPLEXITY_API_KEY is required
const perplexityApiKey = process.env.PERPLEXITY_API_KEY;
if (!perplexityApiKey) {
  throw new Error('PERPLEXITY_API_KEY is required');
}

const prompt = process.argv[2] || 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.';
const out = path.join(process.env.TMPDIR || '/tmp', 'perplexity-agent-test.json');

const data = JSON.stringify({
  preset: 'fast-search',
  input: prompt
});

const options = {
  hostname: 'api.perplexity.ai',
  port: 443,
  path: '/v1/agent',
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${perplexityApiKey}`,
    'Content-Type': 'application/json',
    'Content-Length': data.length
  }
};

let code;
let response = '';

const req = https.request(options, (res) => {
  code = res.statusCode;
  res.on('data', (chunk) => {
    response += chunk;
  });
  res.on('end', () => {
    fs.writeFileSync(out, response);

    const result = JSON.parse(response);
    console.log(`agent_http=${code}`);
    console.log(JSON.stringify({
      keys: Object.keys(result),
      id: result.id || null,
      status: result.status || null,
      output_count: (result.output || []).length,
      error: result.error || null
    }));
  });
});

req.on('error', (error) => {
  console.error(error);
});

req.write(data);
req.end();
