#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "cb30819c817203b2fcbe49457e05f8b8678a8afb989f3bb8a90f28a77b32a2b5", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "javascript"}
// websearch-crawl.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const os = require('os');
const path = require('path');

function getFirecrawlApiKey() {
  if (process.env.FIRECRAWL_API_KEY) {
    return process.env.FIRECRAWL_API_KEY;
  }

  try {
    const envPath = path.join(os.homedir(), '.openclaw', 'openclaw.env');
    const content = fs.readFileSync(envPath, 'utf8');
    const lines = content.split(/\r?\n/).filter(line => line.includes('OPENROUTER'));
    const values = lines.map(line => {
      if (line.includes('"')) {
        const parts = line.split('"');
        return parts.length > 1 ? parts[1] : '';
      }
      return line;
    });
    return values.join('\n');
  } catch {
    return '';
  }
}

async function fetchText(url, options) {
  try {
    const response = await fetch(url, options);
    return await response.text();
  } catch {
    return '';
  }
}

function formatDateYYYYMMDD(date) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}${month}${day}`;
}

async function main() {
  const websiteUrl = process.argv[2];
  const outputDir = process.argv[3] || './crawled';
  const firecrawlApiKey = getFirecrawlApiKey();

  if (!websiteUrl) {
    console.log(`Verwendung: ${process.argv[1] || 'websearch-crawl.js'} <URL> [OUTPUT_DIR]`);
    process.exit(1);
  }

  fs.mkdirSync(outputDir, { recursive: true });
  console.log(`Crawling ${websiteUrl}...`);

  const crawlResponse = await fetchText('https://api.firecrawl.dev/v1/crawl', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${firecrawlApiKey}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      url: websiteUrl,
      limit: 100,
      scrapeOptions: { formats: ['markdown'] }
    })
  });

  let crawlData = null;
  try {
    crawlData = JSON.parse(crawlResponse);
  } catch {
    crawlData = null;
  }

  let crawlId = '';
  if (crawlData !== null && crawlData.id != null && crawlData.id !== false) {
    crawlId = String(crawlData.id);
  }

  if (crawlId === '') {
    console.log('Fehler: Crawl konnte nicht gestartet werden');
    if (crawlData !== null) {
      console.log(JSON.stringify(crawlData, null, 2));
    } else {
      console.log(crawlResponse);
    }
    process.exit(1);
  }

  console.log(`Crawl ID: ${crawlId}`);

  while (true) {
    const statusResponse = await fetchText(`https://api.firecrawl.dev/v1/crawl/${crawlId}`, {
      headers: {
        Authorization: `Bearer ${firecrawlApiKey}`
      }
    });

    let statusData = null;
    try {
      statusData = JSON.parse(statusResponse);
    } catch {
      statusData = null;
    }

    let status = '';
    if (statusData !== null) {
      if (statusData.status != null && statusData.status !== false) {
        status = String(statusData.status);
      } else {
        status = 'unknown';
      }
    }

    console.log(`Status: ${status}`);

    if (status === 'completed') {
      const filename = `${formatDateYYYYMMDD(new Date())}_crawl.json`;
      const outputPath = path.join(outputDir, filename);
      fs.writeFileSync(outputPath, statusResponse + '\n');
      console.log(`Gespeichert in ${outputDir}`);
      break;
    } else if (status === 'failed') {
      console.log('Crawl fehlgeschlagen');
      process.exit(1);
    }

    await new Promise(resolve => setTimeout(resolve, 5000));
  }
}

main().catch(error => {
  console.error(error);
  process.exit(1);
});
