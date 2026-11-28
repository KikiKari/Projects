#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "7a1597d1560709a4898106910df0afe6a4deccc31d2513553f336b48819f5244", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "javascript"}
// scrape_to_markdown.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { parse as parseUrl } from 'url';
import { JSDOM } from 'jsdom';
import TurndownService from 'turndown';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

function toStr(value) {
  if (value === null || value === undefined) {
    return "";
  }
  if (Buffer.isBuffer(value)) {
    return value.toString('utf-8');
  }
  return String(value);
}

function slugify(text, maxLen = 80) {
  text = text.replace(/[^\w\s-]/g, '').trim().toLowerCase();
  text = text.replace(/[-\s]+/g, '-');
  return (text.substring(0, maxLen).trim('-')) || "page";
}

function extractHtml(obj) {
  if (obj === null) {
    return "";
  }
  
  const attrs = ["html", "rawHtml", "content", "markup", "body", "innerHtml"];
  for (const attr of attrs) {
    let value = obj[attr];
    if (typeof value === 'function') {
      try {
        value = value.call(obj);
      } catch (e) {
        value = null;
      }
    }
    const text = toStr(value);
    if (text && text.includes("<") && text.includes(">")) {
      return text;
    }
  }
  
  const text = toStr(obj);
  return (text.includes("<") && text.includes(">")) ? text : "";
}

function extractTitle(html) {
  const match = html.match(/<title[^>]*>(.*?)<\/title>/i);
  if (!match) {
    return "";
  }
  let title = match[1].replace(/<[^>]+>/g, ' ');
  title = title.replace(/\s+/g, ' ').trim();
  return title;
}

async function fetchPage(url, js = false, waitSelector = null, timeout = 30) {
  if (js) {
    const playwright = await import('playwright');
    const browser = await playwright.chromium.launch({ headless: true });
    const page = await browser.newPage();
    
    try {
      await page.goto(url, { timeout: timeout * 1000 });
      if (waitSelector) {
        await page.waitForSelector(waitSelector, { timeout: timeout * 1000 });
      }
      
      const content = await page.content();
      await browser.close();
      
      return {
        html: content,
        status: await page.evaluate(() => response.status),
        browser
      };
    } catch (e) {
      await browser.close();
      throw e;
    }
  } else {
    const https = await import('https');
    const http = await import('http');
    
    return new Promise((resolve, reject) => {
      const lib = url.startsWith('https') ? https : http;
      const req = lib.get(url, { timeout: timeout * 1000 }, (res) => {
        let data = '';
        res.on('data', (chunk) => {
          data += chunk;
        });
        res.on('end', () => {
          resolve({
            html: data,
            status: res.statusCode
          });
        });
      });
      
      req.on('timeout', () => {
        req.destroy();
        reject(new Error('Request timeout'));
      });
      
      req.on('error', (e) => {
        reject(e);
      });
    });
  }
}

function pickMainHtml(page, preferredSelector = null) {
  const html = page.html || page.content || '';
  const dom = new JSDOM(html);
  const document = dom.window.document;
  
  const selectors = [];
  if (preferredSelector) {
    selectors.push(preferredSelector);
  }
  selectors.push(...[
    "article",
    "main",
    "[role='main']",
    ".post-content",
    ".entry-content",
    ".article-content",
    "body"
  ]);
  
  for (const selector of selectors) {
    try {
      const element = document.querySelector(selector);
      if (element) {
        const innerHtml = element.innerHTML;
        if (innerHtml && innerHtml.length >= 120) {
          return [innerHtml, selector];
        }
      }
    } catch (e) {
      // Continue to next selector
    }
  }
  
  return [html, null];
}

function htmlToMarkdown(html, preserveLinks = false, bodyWidth = 0) {
  const turndownService = new TurndownService({
    headingStyle: 'atx',
    hr: '---',
    bulletListMarker: '-',
    codeBlockStyle: 'fenced',
    emDelimiter: '*',
    strongDelimiter: '**',
    linkStyle: preserveLinks ? 'inlined' : 'referenced',
    linkReferenceStyle: 'full'
  });
  
  turndownService.keep(['table', 'thead', 'tbody', 'tr', 'th', 'td']);
  
  let md = turndownService.turndown(html);
  md = md.replace(/\n{3,}/g, '\n\n').trim();
  return md;
}

function loadUrls(urlArgs = [], urlFile = '') {
  let urls = [...urlArgs];
  
  if (urlFile) {
    const content = fs.readFileSync(urlFile, 'utf-8');
    const lines = content.split('\n');
    for (const line of lines) {
      const trimmed = line.trim();
      if (trimmed && !trimmed.startsWith('#')) {
        urls.push(trimmed);
      }
    }
  }
  
  const clean = [];
  const seen = new Set();
  for (const u of urls) {
    if (!seen.has(u)) {
      clean.push(u);
      seen.add(u);
    }
  }
  
  return clean;
}

function validateUrl(url) {
  try {
    const parsed = parseUrl(url);
    return ['http:', 'https:'].includes(parsed.protocol) && Boolean(parsed.hostname);
  } catch (e) {
    return false;
  }
}

async function main() {
  const args = process.argv.slice(2);
  const options = {
    url: [],
    urlFile: '',
    selector: '',
    js: false,
    waitSelector: '',
    preserveLinks: false,
    bodyWidth: 0,
    timeout: 30,
    outputDir: 'outputs',
    automatchDomain: ''
  };
  
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === '--url' && i + 1 < args.length) {
      options.url.push(args[++i]);
    } else if (arg.startsWith('--url=')) {
      options.url.push(arg.substring(6));
    } else if (arg === '--url-file' && i + 1 < args.length) {
      options.urlFile = args[++i];
    } else if (arg.startsWith('--url-file=')) {
      options.urlFile = arg.substring(11);
    } else if (arg === '--selector' && i + 1 < args.length) {
      options.selector = args[++i];
    } else if (arg.startsWith('--selector=')) {
      options.selector = arg.substring(11);
    } else if (arg === '--js') {
      options.js = true;
    } else if (arg === '--wait-selector' && i + 1 < args.length) {
      options.waitSelector = args[++i];
    } else if (arg.startsWith('--wait-selector=')) {
      options.waitSelector = arg.substring(17);
    } else if (arg === '--preserve-links') {
      options.preserveLinks = true;
    } else if (arg === '--body-width' && i + 1 < args.length) {
      options.bodyWidth = parseInt(args[++i], 10);
    } else if (arg.startsWith('--body-width=')) {
      options.bodyWidth = parseInt(arg.substring(13), 10);
    } else if (arg === '--timeout' && i + 1 < args.length) {
      options.timeout = parseInt(args[++i], 10);
    } else if (arg.startsWith('--timeout=')) {
      options.timeout = parseInt(arg.substring(10), 10);
    } else if (arg === '--output-dir' && i + 1 < args.length) {
      options.outputDir = args[++i];
    } else if (arg.startsWith('--output-dir=')) {
      options.outputDir = arg.substring(13);
    } else if (arg === '--automatch-domain' && i + 1 < args.length) {
      options.automatchDomain = args[++i];
    } else if (arg.startsWith('--automatch-domain=')) {
      options.automatchDomain = arg.substring(20);
    }
  }
  
  const urls = loadUrls(options.url, options.urlFile);
  if (urls.length === 0) {
    console.log(JSON.stringify({ ok: false, error: "No URLs provided" }));
    process.exit(1);
  }
  
  for (const u of urls) {
    if (!validateUrl(u)) {
      console.log(JSON.stringify({ ok: false, error: `Invalid URL: ${u}` }));
      process.exit(1);
    }
  }
  
  const outDir = options.outputDir;
  fs.mkdirSync(outDir, { recursive: true });
  
  const results = [];
  
  for (const url of urls) {
    const item = {
      url: url,
      ok: false,
      title: "",
      status: null,
      selectorUsed: null,
      backend: null,
      markdown: "",
      preview: "",
      outputMarkdownFile: null,
      error: null
    };
    
    try {
      const page = await fetchPage(
        url,
        options.js,
        options.waitSelector || null,
        options.timeout
      );
      
      const [html, selectorUsed] = pickMainHtml(page, options.selector || null);
      if (!html) {
        throw new Error("No HTML content extracted from page");
      }
      
      const title = extractTitle(html) || parseUrl(url).hostname;
      const markdown = htmlToMarkdown(
        html,
        options.preserveLinks,
        options.bodyWidth
      );
      
      const filename = slugify(`${parseUrl(url).hostname}-${title}`) + ".md";
      const mdPath = path.join(outDir, filename);
      fs.writeFileSync(mdPath, markdown, 'utf-8');
      
      const status = page.status;
      
      Object.assign(item, {
        ok: true,
        title: title,
        status: status,
        selectorUsed: selectorUsed,
        backend: options.js ? "playwright" : "http",
        markdown: markdown,
        preview: markdown.substring(0, 1200),
        outputMarkdownFile: mdPath
      });
    } catch (e) {
      item.error = e.message || String(e);
    }
    
    results.push(item);
  }
  
  const ok = results.some(x => x.ok);
  const indexPath = path.join(outDir, "index.json");
  const payload = {
    ok: ok,
    count: results.length,
    successCount: results.filter(x => x.ok).length,
    failureCount: results.filter(x => !x.ok).length,
    outputIndexFile: indexPath,
    results: results
  };
  
  fs.writeFileSync(indexPath, JSON.stringify(payload, null, 2), 'utf-8');
  console.log(JSON.stringify(payload));
}

main().catch(e => {
  console.error(e);
  process.exit(1);
});
