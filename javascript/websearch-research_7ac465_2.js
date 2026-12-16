#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c6f0942c3c9b65c37be30ec23143caea149ea183375f31be463984bcfc823f83", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "javascript"}
// websearch-research.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

// Web Search Script: Deep Research für Incidents
// Verwendung: ./websearch-research.js "Beschreibung des Problems"

const fs = require("node:fs");
const path = require("node:path");

const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";

// Anfrage an OpenRouter; liefert den Antworttext.
// Bei Netzwerk-/Parse-Fehlern: leerer String (wie curl ... 2>/dev/null),
// bei fehlendem Inhalt: "Keine Ergebnisse" (wie jq ... // "Keine Ergebnisse").
async function askOpenRouter(body) {
  try {
    const res = await fetch(OPENROUTER_URL, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${process.env.OPENROUTER_API_KEY ?? ""}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body),
    });
    const data = await res.json();
    return data?.choices?.[0]?.message?.content ?? "Keine Ergebnisse";
  } catch {
    return "";
  }
}

async function main() {
  const query = process.argv[2];
  const outputDir = process.argv[3] || "./research";

  if (!query) {
    console.log(`Verwendung: ${process.argv[1]} "Problem Beschreibung" [OUTPUT_DIR]`);
    process.exit(1);
  }

  fs.mkdirSync(outputDir, { recursive: true });

  const pad = (n) => String(n).padStart(2, "0");
  const now = new Date();
  const timestamp = `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}_${pad(now.getHours())}${pad(now.getMinutes())}${pad(now.getSeconds())}`;
  const outputFile = path.join(outputDir, `incident_${timestamp}.md`);

  const append = (text) => fs.appendFileSync(outputFile, text);

  fs.writeFileSync(outputFile, "# Incident Research\n");
  append(`Datum: ${new Date().toString()}\n`);
  append(`Query: ${query}\n`);
  append("\n");

  // 1. EXA für schnelle Recherche
  append("## 1. Schnelle Recherche (EXA)\n");
  const exa = await askOpenRouter({
    model: "openai/gpt-5.4-mini",
    messages: [{ role: "user", content: query }],
    plugins: [{ id: "web", engine: "exa", max_results: 5 }],
  });
  append(`${exa}\n`);

  append("\n");
  append("---\n");

  // 2. Verifizierte Quellen (Perplexity) falls verfügbar
  append("## 2. Verifizierte Fakten (Perplexity)\n");
  const perplexity = await askOpenRouter({
    model: "perplexity/sonar:online",
    messages: [{ role: "user", content: `${query} troubleshooting` }],
  });
  append(`${perplexity}\n`);

  append("\n");
  console.log(`Gespeichert in: ${outputFile}`);
}

main();
