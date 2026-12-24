#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "37909d1b69d69f794179cc50a7730547113a27b8fd873a7cd56bab9a4ef9a9c3", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "javascript"}
// index-erFv57XC.css — portiert nach javascript
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("node:fs");
const path = require("node:path");

function skipWhitespaceAndComments(text, index) {
  while (index < text.length) {
    if (/\s/.test(text[index])) {
      index++;
    } else if (text.startsWith("/*", index)) {
      const end = text.indexOf("*/", index + 2);
      if (end === -1) throw new SyntaxError("Nicht abgeschlossener CSS-Kommentar");
      index = end + 2;
    } else {
      break;
    }
  }
  return index;
}

function scanDelimiter(text, start, delimiters) {
  let quote = "";
  let roundDepth = 0;
  let squareDepth = 0;

  for (let i = start; i < text.length; i++) {
    const char = text[i];

    if (quote) {
      if (char === "\\") {
        i++;
      } else if (char === quote) {
        quote = "";
      }
      continue;
    }

    if (char === "'" || char === '"') {
      quote = char;
    } else if (char === "\\") {
      i++;
    } else if (text.startsWith("/*", i)) {
      const end = text.indexOf("*/", i + 2);
      if (end === -1) throw new SyntaxError("Nicht abgeschlossener CSS-Kommentar");
      i = end + 1;
    } else if (char === "(") {
      roundDepth++;
    } else if (char === ")" && roundDepth > 0) {
      roundDepth--;
    } else if (char === "[") {
      squareDepth++;
    } else if (char === "]" && squareDepth > 0) {
      squareDepth--;
    } else if (roundDepth === 0 && squareDepth === 0 && delimiters.has(char)) {
      return i;
    }
  }

  return text.length;
}

function findClosingBrace(text, openingBrace) {
  let depth = 1;
  let quote = "";

  for (let i = openingBrace + 1; i < text.length; i++) {
    const char = text[i];

    if (quote) {
      if (char === "\\") {
        i++;
      } else if (char === quote) {
        quote = "";
      }
      continue;
    }

    if (char === "'" || char === '"') {
      quote = char;
    } else if (char === "\\") {
      i++;
    } else if (text.startsWith("/*", i)) {
      const end = text.indexOf("*/", i + 2);
      if (end === -1) throw new SyntaxError("Nicht abgeschlossener CSS-Kommentar");
      i = end + 1;
    } else if (char === "{") {
      depth++;
    } else if (char === "}" && --depth === 0) {
      return i;
    }
  }

  throw new SyntaxError("Nicht abgeschlossener CSS-Block");
}

function parseDeclarations(body) {
  const declarations = [];
  let start = 0;

  while (start < body.length) {
    const end = scanDelimiter(body, start, new Set([";"]));
    const fragment = body.slice(start, end).trim();
    start = end + 1;

    if (!fragment) continue;

    const colon = scanDelimiter(fragment, 0, new Set([":"]));
    if (colon === fragment.length) {
      throw new SyntaxError(`Ungültige CSS-Deklaration: ${fragment}`);
    }

    const property = fragment.slice(0, colon).trim();
    const value = fragment.slice(colon + 1).trim();

    if (property) declarations.push([property, value]);
  }

  return declarations;
}

const GROUPING_AT_RULES = new Set([
  "@container",
  "@document",
  "@keyframes",
  "@layer",
  "@media",
  "@-webkit-keyframes",
  "@supports",
]);

function parseRules(text) {
  const rules = [];
  let index = 0;

  while ((index = skipWhitespaceAndComments(text, index)) < text.length) {
    if (text[index] === "}") {
      index++;
      continue;
    }

    const delimiter = scanDelimiter(text, index, new Set(["{", ";", "}"]));
    const prelude = text.slice(index, delimiter).trim();

    if (delimiter >= text.length) {
      if (prelude) rules.push({ type: "statement", prelude });
      break;
    }

    const marker = text[delimiter];
    if (marker === ";") {
      if (prelude) rules.push({ type: "statement", prelude });
      index = delimiter + 1;
      continue;
    }

    if (marker === "}") {
      if (prelude) rules.push({ type: "statement", prelude });
      index = delimiter + 1;
      continue;
    }

    const close = findClosingBrace(text, delimiter);
    const body = text.slice(delimiter + 1, close);
    const atRuleName = prelude.match(/^@[^\s({]+/)?.[0]?.toLowerCase();

    if (atRuleName && GROUPING_AT_RULES.has(atRuleName)) {
      rules.push({ type: "group", prelude, children: parseRules(body) });
    } else {
      rules.push({ type: "style", prelude, declarations: parseDeclarations(body) });
    }

    index = close + 1;
  }

  return rules;
}

function serializeRules(rules) {
  return rules.map((rule) => {
    if (rule.type === "statement") return `${rule.prelude};`;
    if (rule.type === "group") {
      return `${rule.prelude}{${serializeRules(rule.children)}}`;
    }

    const declarations = rule.declarations
      .map(([property, value]) => `${property}:${value};`)
      .join("");

    return `${rule.prelude}{${declarations}}`;
  }).join("");
}

function findSourceFile() {
  const candidates = [
    path.resolve(process.cwd(), "index-erFv57XC.css"),
    path.resolve(__dirname, "index-erFv57XC.css"),
  ];

  for (const candidate of candidates) {
    if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) return candidate;
  }

  throw new Error("Die Quelldatei index-erFv57XC.css wurde nicht gefunden.");
}

function main() {
  const outputArgument = process.argv[2];
  if (!outputArgument) {
    throw new Error("Aufruf: node generator.js <Ausgabedatei>");
  }

  const sourcePath = findSourceFile();
  const outputPath = path.resolve(process.cwd(), outputArgument);

  if (sourcePath === outputPath) {
    throw new Error("Quell- und Ausgabedatei dürfen nicht identisch sein.");
  }

  const source = fs.readFileSync(sourcePath, "utf8");
  const syntaxTree = parseRules(source);
  const generatedCss = `${serializeRules(syntaxTree)}\n`;

  fs.writeFileSync(outputPath, generatedCss, "utf8");
}

try {
  main();
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
