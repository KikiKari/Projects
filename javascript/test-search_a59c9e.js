#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "1b20afcc8b7dc20bea16cb73ef35c62b8f3a6d6117a7f9edc60e13df8c8f7495", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "javascript"}
// test-search.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import os from 'os';
import { spawnSync } from 'child_process';

const apiKey = process.env.PERPLEXITY_API_KEY;
if (!apiKey) {
  console.error('PERPLEXITY_API_KEY is required');
  process.exit(1);
}

const query = process.argv[2] || 'Perplexity API Platform';
const maxResults = process.env.PERPLEXITY_MAX_RESULTS ? parseInt(process.env.PERPLEXITY_MAX_RESULTS) : 3;
const maxTokensPerPage = process.env.PERPLEXITY_MAX_TOKENS_PER_PAGE ? parseInt(process.env.PERPLEXITY_MAX_TOKENS_PER_PAGE) : 256;
const out = (process.env.TMPDIR || '/tmp') + '/perplexity-search-test.json';

const postData = JSON.stringify({
  query: query,
  max_results: maxResults,
  max_tokens_per_page: maxTokensPerPage
});

const curl = spawnSync('curl', [
  '-sS',
  '-o', out,
  '-w', '%{http_code}',
  '-X', 'POST',
  'https://api.perplexity.ai/search',
  '-H', `Authorization: Bearer ${apiKey}`,
  '-H', 'Content-Type: application/json',
  '-d', postData
], { encoding: 'utf8' });

const code = curl.stdout.trim();
console.log(`search_http=${code}`);

const jq = spawnSync('jq', [
  '{keys: keys, result_count: ((.results // .data // []) | length), first: ((.results // .data // [])[0] // null)}',
  out
], { encoding: 'utf8' });

console.log(jq.stdout);
