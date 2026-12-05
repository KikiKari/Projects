#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c3b7f59f1549495e7f214f8121ccb556f2f01744726c05c074966bb5286208f3", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "javascript"}
// index.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

/* --- Kleine Bausteine fuer die CSS-Erzeugung ------------------------ */

class CommentBlock {
  constructor(lines) {
    this.lines = Array.isArray(lines) ? lines : [lines];
  }
  render(indent) {
    return this.lines.map((line) => `${indent}/* ${line} */`).join('\n');
  }
}

class Rule {
  constructor(selector, declarations) {
    this.selector = selector;
    this.declarations = declarations;
  }
  render(indent) {
    const out = [`${indent}${this.selector} {`];
    for (const [prop, value] of this.declarations) {
      out.push(`${indent}  ${prop}: ${value};`);
    }
    out.push(`${indent}}`);
    return out.join('\n');
  }
}

class AtRule {
  constructor(name, params, children) {
    this.name = name;
    this.params = params;
    this.children = children;
  }
  render(indent) {
    const head = `${indent}@${this.name}${this.params ? ' ' + this.params : ''} {`;
    const body = this.children.map((child) => child.render(indent + '  ')).join('\n\n');
    return `${head}\n${body}\n${indent}}`;
  }
}

class Stylesheet {
  constructor(nodes) {
    this.nodes = nodes;
  }
  render() {
    return this.nodes.map((node) => node.render('')).join('\n\n') + '\n';
  }
}

const comment = (lines) => new CommentBlock(lines);
const rule = (selector, declarations) => new Rule(selector, declarations);
const media = (params, children) => new AtRule('media', params, children);

/* --- Aufbau des Dokuments ------------------------------------------- */

function buildStylesheet() {
  return new Stylesheet([
    comment([
      'abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}',
      'index.html — portiert nach css',
      'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html',
      'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html',
      'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py',
    ]),

    /* Allgemeine Stilrichtlinien */
    comment('Allgemeine Stilrichtlinien'),
    rule('body', [
      ['font-family', 'Arial, sans-serif'],
      ['margin', '0'],
      ['padding', '0'],
      ['background-color', '#f8f8f8'],
      ['color', '#333'],
    ]),

    /* Header-Bereich */
    comment('Header-Bereich'),
    rule('.header-wrapper', [
      ['background-color', '#333'],
      ['color', 'white'],
      ['padding', '10px 20px'],
      ['box-shadow', '0 2px 4px rgba(0,0,0,0.1)'],
    ]),
    rule('.header', [
      ['display', 'flex'],
      ['justify-content', 'space-between'],
      ['align-items', 'center'],
      ['max-width', '1200px'],
      ['margin', '0 auto'],
    ]),
    rule('.headertitle a', [
      ['color', 'white'],
      ['text-decoration', 'none'],
      ['font-size', '1.5em'],
      ['font-weight', 'bold'],
    ]),
    rule('.rel a', [
      ['color', 'white'],
      ['text-decoration', 'none'],
      ['padding', '5px 10px'],
      ['border', '1px solid #555'],
      ['border-radius', '3px'],
      ['transition', 'background-color 0.3s'],
    ]),
    rule('.rel a:hover', [
      ['background-color', '#555'],
    ]),

    /* Hauptinhalt */
    comment('Hauptinhalt'),
    rule('.content-wrapper', [
      ['max-width', '1200px'],
      ['margin', '20px auto'],
      ['padding', '0 20px'],
      ['display', 'flex'],
      ['gap', '20px'],
    ]),

    /* Sidebar */
    comment('Sidebar'),
    rule('.sidebar', [
      ['width', '250px'],
      ['background-color', '#fff'],
      ['padding', '15px'],
      ['border-radius', '5px'],
      ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
      ['height', 'fit-content'],
    ]),
    rule('.sidebar h3', [
      ['margin-top', '0'],
      ['color', '#333'],
      ['border-bottom', '1px solid #eee'],
      ['padding-bottom', '5px'],
    ]),
    rule('.sidebar ul', [
      ['list-style-type', 'none'],
      ['padding-left', '0'],
    ]),
    rule('.sidebar li', [
      ['margin', '5px 0'],
    ]),
    rule('.sidebar a', [
      ['text-decoration', 'none'],
      ['color', '#0066cc'],
    ]),
    rule('.sidebar a:hover', [
      ['text-decoration', 'underline'],
    ]),
    rule('.sidebar .caption', [
      ['font-weight', 'bold'],
      ['margin-top', '20px'],
    ]),

    /* Dokumentenbereich */
    comment('Dokumentenbereich'),
    rule('.document', [
      ['flex', '1'],
      ['background-color', '#fff'],
      ['padding', '20px'],
      ['border-radius', '5px'],
      ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
    ]),
    rule('.document h1, .document h2, .document h3', [
      ['color', '#333'],
    ]),
    rule('.document p', [
      ['line-height', '1.6'],
    ]),
    rule('.document ul', [
      ['line-height', '1.6'],
    ]),
    rule('.document a', [
      ['color', '#0066cc'],
      ['text-decoration', 'none'],
    ]),
    rule('.document a:hover', [
      ['text-decoration', 'underline'],
    ]),
    rule('.document .headerlink', [
      ['visibility', 'hidden'],
      ['font-size', '0.8em'],
      ['margin-left', '5px'],
    ]),
    rule('.document h1:hover .headerlink, .document h2:hover .headerlink, .document h3:hover .headerlink', [
      ['visibility', 'visible'],
    ]),

    /* Suchbereich in der Sidebar */
    comment('Suchbereich in der Sidebar'),
    rule('.sidebar .search', [
      ['margin-top', '20px'],
    ]),
    rule('.sidebar .search input[type="text"]', [
      ['width', '100%'],
      ['padding', '8px'],
      ['margin-top', '5px'],
      ['box-sizing', 'border-box'],
      ['border', '1px solid #ccc'],
      ['border-radius', '3px'],
    ]),
    rule('.sidebar .search input[type="submit"]', [
      ['width', '100%'],
      ['padding', '8px'],
      ['margin-top', '10px'],
      ['background-color', '#0066cc'],
      ['color', 'white'],
      ['border', 'none'],
      ['border-radius', '3px'],
      ['cursor', 'pointer'],
    ]),
    rule('.sidebar .search input[type="submit"]:hover', [
      ['background-color', '#0052a3'],
    ]),

    /* Footer-Bereich */
    comment('Footer-Bereich'),
    rule('.footer-wrapper', [
      ['background-color', '#333'],
      ['color', 'white'],
      ['padding', '20px 0'],
      ['margin-top', '40px'],
    ]),
    rule('.footer', [
      ['max-width', '1200px'],
      ['margin', '0 auto'],
      ['padding', '0 20px'],
      ['display', 'flex'],
      ['justify-content', 'space-between'],
      ['align-items', 'center'],
    ]),
    rule('.footer a', [
      ['color', 'white'],
      ['text-decoration', 'none'],
    ]),
    rule('.footer a:hover', [
      ['text-decoration', 'underline'],
    ]),

    /* Responsive Design */
    comment('Responsive Design'),
    media('(max-width: 768px)', [
      rule('.content-wrapper', [
        ['flex-direction', 'column'],
      ]),
      rule('.sidebar', [
        ['width', '100%'],
      ]),
      rule('.header', [
        ['flex-direction', 'column'],
        ['text-align', 'center'],
      ]),
      rule('.rel', [
        ['margin-top', '10px'],
      ]),
    ]),
  ]);
}

/* --- Ausgabe -------------------------------------------------------- */

function main(argv) {
  const target = argv[2];
  if (!target) {
    process.stderr.write('Aufruf: node index.js <ausgabedatei>\n');
    process.exitCode = 1;
    return;
  }

  const css = buildStylesheet().render();
  const resolved = path.resolve(target);
  fs.mkdirSync(path.dirname(resolved), { recursive: true });
  fs.writeFileSync(resolved, css, 'utf8');
}

main(process.argv);
