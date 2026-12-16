#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "1819479303f944b714cb1857d8a9ca345df73ac2cda686c4d5ad43e6466444f1", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "javascript"}
// update_readme_stats.py — portiert nach javascript
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("fs");

const API_BASE = "https://clawhub.ai/api/v1";
const TOKEN = process.env.CLAWHUB_TOKEN || "";

const SKILLS = [
  ["Cluster Gateway", "cluster-gateway"],
  ["MCP Tool Utils", "mcp-tool-utils"],
  ["Reports Creator", "reports-creator"],
  ["Relay Node", "relay-node"],
  ["JSON Utils", "json-utils"],
  ["Log Collector", "log-collector"],
  ["TikTok Live Monitor", "tiktok-live-monitor"],
  ["Doc Scraper", "doc-scraper"],
  ["Workspace Database Manager", "workspace-database-manager"],
  ["Scripting Utils", "scripting-utils"],
];

function get(obj, key, defaultValue) {
  if (obj != null && Object.prototype.hasOwnProperty.call(obj, key)) {
    return obj[key];
  }
  return defaultValue;
}

function escapeRegExp(string) {
  return string.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

async function fetchSkill(slug) {
  const url = `${API_BASE}/skills/${slug}`;
  const headers = { Accept: "application/json" };
  if (TOKEN) {
    headers.Authorization = `Bearer ${TOKEN}`;
  }

  const response = await fetch(url, {
    headers,
    signal: AbortSignal.timeout(10000),
  });

  if (!response.ok) {
    throw new Error(`HTTP Error ${response.status}: ${response.statusText}`);
  }

  return await response.json();
}

function parseSkill(data) {
  const skill = get(data, "skill", {});
  const stats = get(skill, "stats", {});
  const latestVersion = get(data, "latestVersion", {});
  const version = get(latestVersion, "version", "1.0.0");
  const mod = get(data, "moderation", null);

  const downloads = get(stats, "downloads", 0);

  let security;
  if (mod == null) {
    security = "✅ Pass";
  } else if (mod.isMalwareBlocked) {
    security = "🚫 Blocked";
  } else {
    security = "🔍 Review";
  }

  return {
    downloads,
    version: version.startsWith("v") ? version : `v${version}`,
    security,
  };
}

async function main() {
  const stats = {};
  let errors = 0;

  for (const [name, slug] of SKILLS) {
    try {
      const data = await fetchSkill(slug);
      const s = parseSkill(data);
      stats[slug] = s;
      console.log(
        `  OK  ${slug}: ${s.downloads} downloads, ${s.version}, ${s.security}`
      );
    } catch (exc) {
      const message = exc instanceof Error ? exc.message : String(exc);
      console.error(`  ERR ${slug}: ${message}`);
      errors += 1;
    }
  }

  if (Object.keys(stats).length === 0) {
    console.error("No data fetched — aborting.");
    process.exit(1);
  }

  let content = fs.readFileSync("README.md", "utf8");

  for (const [name, slug] of SKILLS) {
    if (!Object.prototype.hasOwnProperty.call(stats, slug)) {
      continue;
    }

    const dl = stats[slug].downloads;
    const pattern = new RegExp(
      `(\\|\\s*\\[?${escapeRegExp(name)}\\]?[^|]*\\|[^|]*\\|)\\s*\\d+\\s*(\\|)`,
      "gi"
    );
    const newContent = content.replace(
      pattern,
      (match, p1, p2) => `${p1} ${dl} ${p2}`
    );

    if (newContent !== content) {
      content = newContent;
      console.log(`  Updated: ${name} -> ${dl}`);
    }
  }

  fs.writeFileSync("README.md", content, "utf8");
  console.log(`Done: ${Object.keys(stats).length} skills, ${errors} errors.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
