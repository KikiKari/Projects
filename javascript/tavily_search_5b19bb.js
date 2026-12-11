#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "21831dddf72010fd2b62758a0c01fdabcbae2ea4a190896e0dbe8b057e7ecc42", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "javascript"}
// tavily_search.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

"use strict";

async function search(
  query,
  apiKey,
  searchDepth = "basic",
  topic = "general",
  maxResults = 5,
  includeAnswer = true,
  includeRawContent = false,
  includeImages = false,
  includeDomains = null,
  excludeDomains = null
) {
  if (!apiKey) {
    return {
      error: "Tavily API key required. Get one at https://tavily.com",
      setup_instructions:
        "Set TAVILY_API_KEY environment variable or pass --api-key",
    };
  }

  try {
    const body = {
      api_key: apiKey,
      query: query,
      search_depth: searchDepth,
      topic: topic,
      max_results: maxResults,
      include_answer: includeAnswer,
      include_raw_content: includeRawContent,
      include_images: includeImages,
    };

    if (includeDomains) {
      body.include_domains = includeDomains;
    }
    if (excludeDomains) {
      body.exclude_domains = excludeDomains;
    }

    const response = await fetch("https://api.tavily.com/search", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });

    if (!response.ok) {
      const text = await response.text();
      throw new Error(`HTTP ${response.status}: ${text}`);
    }

    const data = await response.json();

    return {
      success: true,
      query: query,
      answer: data.answer,
      results: data.results || [],
      images: data.images || [],
      response_time: data.response_time,
      usage: data.usage || {},
    };
  } catch (e) {
    return {
      error: e.message,
      query: query,
    };
  }
}

function printHelp() {
  const prog = process.argv[1]
    ? process.argv[1].split(/[\\/]/).pop()
    : "tavily_search.js";
  console.log(`usage: ${prog} [-h] [--api-key API_KEY] [--depth {basic,advanced}]
                  [--topic {general,news}] [--max-results MAX_RESULTS]
                  [--no-answer] [--raw-content] [--images]
                  [--include-domains INCLUDE_DOMAINS [INCLUDE_DOMAINS ...]]
                  [--exclude-domains EXCLUDE_DOMAINS [EXCLUDE_DOMAINS ...]]
                  [--json]
                  query

Tavily AI Search - Optimized search for LLMs

positional arguments:
  query                 Search query

options:
  -h, --help            show this help message and exit
  --api-key API_KEY     Tavily API key (or set TAVILY_API_KEY env var)
  --depth {basic,advanced}
                        Search depth: 'basic' (fast) or 'advanced' (comprehensive)
  --topic {general,news}
                        Search topic: 'general' or 'news' (current events)
  --max-results MAX_RESULTS
                        Maximum number of results (1-10)
  --no-answer           Exclude AI-generated answer summary
  --raw-content         Include raw HTML content of sources
  --images              Include relevant images in results
  --include-domains INCLUDE_DOMAINS [INCLUDE_DOMAINS ...]
                        List of domains to specifically include
  --exclude-domains EXCLUDE_DOMAINS [EXCLUDE_DOMAINS ...]
                        List of domains to exclude
  --json                Output raw JSON response

Examples:
  # Basic search
  ${prog} "What is quantum computing?"
  
  # Advanced search with more results
  ${prog} "Climate change solutions" --depth advanced --max-results 10
  
  # News-focused search
  ${prog} "AI developments" --topic news
  
  # Domain filtering
  ${prog} "Python tutorials" --include-domains python.org --exclude-domains w3schools.com
  
  # Include images in results
  ${prog} "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)`);
}

function parseArgs(argv) {
  const args = {
    query: null,
    apiKey: null,
    depth: "basic",
    topic: "general",
    maxResults: 5,
    noAnswer: false,
    rawContent: false,
    images: false,
    includeDomains: null,
    excludeDomains: null,
    json: false,
  };

  let i = 0;
  while (i < argv.length) {
    const arg = argv[i];
    if (arg === "-h" || arg === "--help") {
      printHelp();
      process.exit(0);
    } else if (arg === "--api-key") {
      i++;
      if (i >= argv.length) {
        console.error("error: argument --api-key: expected one argument");
        process.exit(2);
      }
      args.apiKey = argv[i];
    } else if (arg === "--depth") {
      i++;
      if (i >= argv.length) {
        console.error("error: argument --depth: expected one argument");
        process.exit(2);
      }
      const val = argv[i];
      if (val !== "basic" && val !== "advanced") {
        console.error(
          `error: argument --depth: invalid choice: '${val}' (choose from 'basic', 'advanced')`
        );
        process.exit(2);
      }
      args.depth = val;
    } else if (arg === "--topic") {
      i++;
      if (i >= argv.length) {
        console.error("error: argument --topic: expected one argument");
        process.exit(2);
      }
      const val = argv[i];
      if (val !== "general" && val !== "news") {
        console.error(
          `error: argument --topic: invalid choice: '${val}' (choose from 'general', 'news')`
        );
        process.exit(2);
      }
      args.topic = val;
    } else if (arg === "--max-results") {
      i++;
      if (i >= argv.length) {
        console.error("error: argument --max-results: expected one argument");
        process.exit(2);
      }
      const val = parseInt(argv[i], 10);
      if (isNaN(val)) {
        console.error(
          `error: argument --max-results: invalid int value: '${argv[i]}'`
        );
        process.exit(2);
      }
      args.maxResults = val;
    } else if (arg === "--no-answer") {
      args.noAnswer = true;
    } else if (arg === "--raw-content") {
      args.rawContent = true;
    } else if (arg === "--images") {
      args.images = true;
    } else if (arg === "--include-domains") {
      i++;
      const domains = [];
      while (i < argv.length && !argv[i].startsWith("-")) {
        domains.push(argv[i]);
        i++;
      }
      if (domains.length === 0) {
        console.error(
          "error: argument --include-domains: expected at least one argument"
        );
        process.exit(2);
      }
      args.includeDomains = domains;
      i--;
    } else if (arg === "--exclude-domains") {
      i++;
      const domains = [];
      while (i < argv.length && !argv[i].startsWith("-")) {
        domains.push(argv[i]);
        i++;
      }
      if (domains.length === 0) {
        console.error(
          "error: argument --exclude-domains: expected at least one argument"
        );
        process.exit(2);
      }
      args.excludeDomains = domains;
      i--;
    } else if (arg === "--json") {
      args.json = true;
    } else if (arg.startsWith("-")) {
      console.error(`error: unrecognized arguments: ${arg}`);
      process.exit(2);
    } else {
      if (args.query !== null) {
        console.error(`error: unrecognized arguments: ${arg}`);
        process.exit(2);
      }
      args.query = arg;
    }
    i++;
  }

  if (args.query === null) {
    console.error("error: the following arguments are required: query");
    process.exit(2);
  }

  return args;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));

  const apiKey = args.apiKey || process.env.TAVILY_API_KEY;

  const result = await search(
    args.query,
    apiKey,
    args.depth,
    args.topic,
    args.maxResults,
    !args.noAnswer,
    args.rawContent,
    args.images,
    args.includeDomains,
    args.excludeDomains
  );

  if (args.json) {
    console.log(JSON.stringify(result, null, 2));
  } else {
    if (result.error) {
      console.error(`Error: ${result.error}`);
      if (result.install_command) {
        console.error(`\nTo install: ${result.install_command}`);
      }
      if (result.setup_instructions) {
        console.error(`\nSetup: ${result.setup_instructions}`);
      }
      process.exit(1);
    }

    console.log(`Query: ${result.query}`);
    console.log(`Response time: ${result.response_time ?? "N/A"}s`);
    console.log(`Credits used: ${result.usage?.credits ?? "N/A"}\n`);

    if (result.answer) {
      console.log("=== AI ANSWER ===");
      console.log(result.answer);
      console.log();
    }

    if (result.results && result.results.length > 0) {
      console.log("=== RESULTS ===");
      result.results.forEach((item, index) => {
        const i = index + 1;
        console.log(`\n${i}. ${item.title ?? "No title"}`);
        console.log(`   URL: ${item.url ?? "N/A"}`);
        const score = item.score;
        const scoreStr =
          typeof score === "number" ? score.toFixed(3) : score ?? "N/A";
        console.log(`   Score: ${scoreStr}`);
        if (item.content) {
          let content = item.content;
          if (content.length > 200) {
            content = content.slice(0, 200) + "...";
          }
          console.log(`   ${content}`);
        }
      });
    }

    if (result.images && result.images.length > 0) {
      console.log(`\n=== IMAGES (${result.images.length}) ===`);
      result.images.slice(0, 5).forEach((imgUrl) => {
        console.log(`   ${imgUrl}`);
      });
    }
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
