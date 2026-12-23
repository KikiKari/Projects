#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "259e64b72535b012e36ccbbfc36329f380ae9721c64872acef7deacce7d71734", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "javascript"}
// vision-check.html — portiert nach javascript
// Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
// auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

const outputPath = process.argv[2];
if (!outputPath) {
  console.error(`Verwendung: node ${path.basename(process.argv[1])} <Ausgabedatei>`);
  process.exit(2);
}

const sourcePath = process.env.VISION_CHECK_SOURCE
  ? path.resolve(process.env.VISION_CHECK_SOURCE)
  : path.join(__dirname, 'vision-check.html');

const source = fs.readFileSync(sourcePath, 'utf8');
const voidElements = new Set([
  'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input',
  'link', 'meta', 'param', 'source', 'track', 'wbr'
]);

function findTagEnd(markup, start) {
  let quote = null;

  for (let i = start; i < markup.length; i += 1) {
    const char = markup[i];

    if (quote) {
      if (char === quote) quote = null;
    } else if (char === '"' || char === "'") {
      quote = char;
    } else if (char === '>') {
      return i + 1;
    }
  }

  return markup.length;
}

function parseDocument(markup) {
  const root = { type: 'root', children: [] };
  const stack = [root];
  let position = 0;

  function append(node) {
    stack[stack.length - 1].children.push(node);
  }

  while (position < markup.length) {
    const parent = stack[stack.length - 1];
    const rawTag = parent.type === 'element' &&
      (parent.name === 'script' || parent.name === 'style')
      ? parent.name
      : null;

    if (rawTag) {
      const closing = new RegExp(`</${rawTag}\\s*>`, 'ig');
      closing.lastIndex = position;
      const match = closing.exec(markup);

      if (!match) {
        append({ type: 'text', value: markup.slice(position) });
        position = markup.length;
        continue;
      }

      if (match.index > position) {
        append({ type: 'text', value: markup.slice(position, match.index) });
      }

      const close = { type: 'end-token', value: match[0] };
      parent.close = close.value;
      stack.pop();
      position = closing.lastIndex;
      continue;
    }

    if (markup.startsWith('<!--', position)) {
      const end = markup.indexOf('-->', position + 4);
      const next = end === -1 ? markup.length : end + 3;
      append({ type: 'raw', value: markup.slice(position, next) });
      position = next;
      continue;
    }

    if (markup[position] === '<' && /^<!doctype\b/i.test(markup.slice(position))) {
      const next = findTagEnd(markup, position);
      append({ type: 'raw', value: markup.slice(position, next) });
      position = next;
      continue;
    }

    if (markup[position] === '<' && markup[position + 1] === '/') {
      const next = findTagEnd(markup, position);
      const token = markup.slice(position, next);
      const nameMatch = token.match(/^<\/\s*([^\s>]+)/);
      const name = nameMatch ? nameMatch[1].toLowerCase() : '';

      let matchIndex = -1;
      for (let i = stack.length - 1; i > 0; i -= 1) {
        if (stack[i].name === name) {
          matchIndex = i;
          break;
        }
      }

      if (matchIndex === -1) {
        append({ type: 'raw', value: token });
      } else {
        stack[matchIndex].close = token;
        stack.length = matchIndex;
      }

      position = next;
      continue;
    }

    if (markup[position] === '<' && /^<[A-Za-z]/.test(markup.slice(position))) {
      const next = findTagEnd(markup, position);
      const token = markup.slice(position, next);
      const nameMatch = token.match(/^<([^\s/>]+)/);
      const name = nameMatch[1].toLowerCase();
      const selfClosing = /\/\s*>$/.test(token);
      const element = {
        type: 'element',
        name,
        open: token,
        close: '',
        children: []
      };

      append(element);
      position = next;

      if (!selfClosing && !voidElements.has(name)) {
        stack.push(element);
      }

      continue;
    }

    const nextTag = markup.indexOf('<', position + 1);
    const next = nextTag === -1 ? markup.length : nextTag;
    append({ type: 'text', value: markup.slice(position, next) });
    position = next;
  }

  return root;
}

function serialize(node) {
  if (node.type === 'root') {
    return node.children.map(serialize).join('');
  }

  if (node.type === 'raw' || node.type === 'text') {
    return node.value;
  }

  return node.open + node.children.map(serialize).join('') + node.close;
}

const documentTree = parseDocument(source);
const generatedDocument = serialize(documentTree);

fs.mkdirSync(path.dirname(path.resolve(outputPath)), { recursive: true });
fs.writeFileSync(outputPath, generatedDocument, 'utf8');
