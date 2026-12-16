#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "86eff9824152cb128a0204a8d4b3a647cd765889a2b828ca40a542370e9bbf58", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "javascript"}
// websearch-research.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');

function pad2(n) {
  return String(n).padStart(2, '0');
}

function formatTimestamp(date = new Date()) {
  return `${date.getFullYear()}${pad2(date.getMonth() + 1)}${pad2(date.getDate())}_${pad2(date.getHours())}${pad2(date.getMinutes())}${pad2(date.getSeconds())}`;
}

function formatDate(date = new Date()) {
  return date.toString();
}

async function requestOpenRouter(body) {
  const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${process.env.OPENROUTER_API_KEY ?? ''}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify(body)
  });

  const data = await response.json();
  const content = data?.choices?.[0]?.message?.content;
  return content == null ? 'Keine Ergebnisse' : String(content);
}

async function main() {
  const query = process.argv[2];
  const outputDir = process.argv[3] || './research';

  if (!query) {
    console.log(`Verwendung: ${process.argv[1]} "Problem Beschreibung" [OUTPUT_DIR]`);
    process.exit(1);
  }

  fs.mkdirSync(outputDir, { recursive: true });
  const outputFile = `${outputDir}/incident_${formatTimestamp()}.md`;
  const now = new Date();

  fs.writeFileSync(
    outputFile,
    `# Incident Research\nDatum: ${formatDate(now)}\nQuery: ${query}\n\n## 1. Schnelle Recherche (EXA)\n`
  );

  let exaContent;
  try {
    exaContent = await requestOpenRouter({
      model: 'openai/gpt-5.6-terra',
      messages: [{ role: 'user', content: query }],
      plugins: [{ id: 'web', engine: 'exa', max_results: 5 }]
    });
  } catch {
    exaContent = 'Keine Ergebnisse';
  }

  fs.appendFileSync(
    outputFile,
    `${exaContent}\n\n---\n## 2. Verifizierte Fakten (Perplexity)\n`
  );

  let perplexityContent;
  try {
    perplexityContent = await requestOpenRouter({
      model: 'perplexity/sonar:online',
      messages: [{ role: 'user', content: `${query} troubleshooting` }]
    });
  } catch {
    perplexityContent = 'Keine Ergebnisse';
  }

  fs.appendFileSync(outputFile, `${perplexityContent}\n\n`);
  console.log(`Gespeichert in: ${outputFile}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
