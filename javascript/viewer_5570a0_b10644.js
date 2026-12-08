#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "5e3d7689c26816312d10f8703e732abe2eb344ffd33f0e64e49e125ab86ab34a", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "javascript"}
// viewer_5570a0.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

/* ------------------------------------------------------------------ */
/* Kleine CSS-Bausteine                                                */
/* ------------------------------------------------------------------ */

// Kommentar-Knoten
function comment(text) {
  return { type: 'comment', text };
}

// Regeln-Knoten: Selektor + geordnete Deklarationen
function rule(selector, declarations) {
  return { type: 'rule', selector, declarations };
}

// At-Rule-Knoten: @media, @keyframes usw.
function atRule(name, prelude, body) {
  return { type: 'atrule', name, prelude, body };
}

// Deklarationen als geordnete Paare, damit die Reihenfolge erhalten bleibt
function decls(pairs) {
  return pairs.map(([prop, value]) => ({ prop, value }));
}

/* ------------------------------------------------------------------ */
/* Serialisierung nach CSS-Text                                        */
/* ------------------------------------------------------------------ */

function serializeDeclarations(declarations, indent) {
  return declarations
    .map(({ prop, value }) => `${indent}${prop}: ${value};`)
    .join('\n');
}

function serializeNode(node, indent) {
  switch (node.type) {
    case 'comment':
      return `${indent}/* ${node.text} */`;

    case 'rule': {
      const body = serializeDeclarations(node.declarations, indent + '  ');
      return `${indent}${node.selector} {\n${body}\n${indent}}`;
    }

    case 'atrule': {
      const head = `${indent}@${node.name}${node.prelude ? ' ' + node.prelude : ''}`;
      if (Array.isArray(node.body)) {
        // Verschachtelte Regeln (z. B. @media, @keyframes)
        const inner = node.body
          .map((child) => serializeNode(child, indent + '  '))
          .join('\n');
        return `${head} {\n${inner}\n${indent}}`;
      }
      // Reiner Deklarationsblock (z. B. @font-face)
      const body = serializeDeclarations(node.body, indent + '  ');
      return `${head} {\n${body}\n${indent}}`;
    }

    default:
      throw new Error(`Unbekannter Knotentyp: ${node.type}`);
  }
}

function serializeStylesheet(nodes) {
  return nodes.map((node) => serializeNode(node, '')).join('\n\n') + '\n';
}

/* ------------------------------------------------------------------ */
/* Aufbau des Stylesheets                                              */
/* ------------------------------------------------------------------ */

function buildStylesheet() {
  return [
    comment(
      'abstraction-provenance: {"artifact_sha256": "c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "css"}'
    ),
    comment('viewer.html — portiert nach css'),
    comment('Quelle: html, Projects@Telegram-Monitor:public/viewer.html'),
    comment('Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py'),

    rule(
      ':root',
      decls([
        ['--bg', '#0f1115'],
        ['--card', '#171a21'],
        ['--line', '#262b36'],
        ['--text', '#f2f4f8'],
        ['--muted', '#9aa3b2'],
        ['--tt', '#fe2c55'],
        ['--ok', '#22c55e'],
        ['--warn', '#f59e0b'],
        ['color-scheme', 'dark'],
      ])
    ),

    atRule('media', '(prefers-color-scheme: light)', [
      rule(
        ':root',
        decls([
          ['--bg', '#f6f7f9'],
          ['--card', '#fff'],
          ['--line', '#e3e6ea'],
          ['--text', '#16191d'],
          ['--muted', '#6b7280'],
        ])
      ),
    ]),

    rule('*', decls([['box-sizing', 'border-box']])),

    rule(
      'body',
      decls([
        ['margin', '0'],
        ['background', 'var(--bg)'],
        ['color', 'var(--text)'],
        ['font', '15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'],
      ])
    ),

    rule(
      '.wrap',
      decls([
        ['max-width', '1180px'],
        ['margin', '0 auto'],
        ['padding', '16px'],
      ])
    ),

    rule(
      'header',
      decls([
        ['display', 'flex'],
        ['gap', '12px'],
        ['align-items', 'center'],
        ['flex-wrap', 'wrap'],
        ['margin-bottom', '12px'],
      ])
    ),

    rule(
      'h1',
      decls([
        ['font-size', '17px'],
        ['margin', '0'],
        ['font-weight', '650'],
      ])
    ),

    rule(
      '.badge',
      decls([
        ['display', 'inline-flex'],
        ['align-items', 'center'],
        ['gap', '6px'],
        ['font-size', '11.5px'],
        ['font-weight', '700'],
        ['padding', '3px 10px'],
        ['border-radius', '99px'],
        ['background', '#2a2f3a'],
        ['color', 'var(--muted)'],
      ])
    ),

    rule(
      '.badge.live',
      decls([
        ['background', 'var(--tt)'],
        ['color', '#fff'],
      ])
    ),

    rule(
      '.badge .dot',
      decls([
        ['width', '6px'],
        ['height', '6px'],
        ['border-radius', '50%'],
        ['background', 'currentColor'],
      ])
    ),

    rule('.badge.live .dot', decls([['animation', 'pulse 1.6s infinite']])),

    atRule('keyframes', 'pulse', [
      rule('0%,100%', decls([['opacity', '1']])),
      rule('50%', decls([['opacity', '.25']])),
    ]),

    rule(
      'input,select,button',
      decls([
        ['font', 'inherit'],
        ['border-radius', '8px'],
        ['border', '1px solid var(--line)'],
        ['background', 'var(--card)'],
        ['color', 'var(--text)'],
        ['padding', '9px 12px'],
      ])
    ),

    rule('input', decls([['min-width', '220px']])),

    rule(
      'button',
      decls([
        ['cursor', 'pointer'],
        ['font-weight', '600'],
      ])
    ),

    rule(
      'button.primary',
      decls([
        ['background', 'var(--tt)'],
        ['border-color', 'var(--tt)'],
        ['color', '#fff'],
      ])
    ),

    rule(
      '.row',
      decls([
        ['display', 'flex'],
        ['gap', '8px'],
        ['flex-wrap', 'wrap'],
        ['align-items', 'center'],
        ['margin-bottom', '10px'],
      ])
    ),

    rule(
      '.grid',
      decls([
        ['display', 'grid'],
        ['grid-template-columns', 'minmax(0,2fr) minmax(280px,1fr)'],
        ['gap', '14px'],
      ])
    ),

    atRule('media', '(max-width:900px)', [
      rule('.grid', decls([['grid-template-columns', '1fr']])),
    ]),

    rule(
      '.card',
      decls([
        ['background', 'var(--card)'],
        ['border', '1px solid var(--line)'],
        ['border-radius', '12px'],
        ['padding', '14px'],
      ])
    ),

    rule(
      '.player',
      decls([
        ['position', 'relative'],
        ['width', '100%'],
        ['aspect-ratio', '9/16'],
        ['max-height', '80vh'],
        ['background', '#000'],
        ['border-radius', '12px'],
        ['overflow', 'hidden'],
        ['border', '1px solid var(--line)'],
      ])
    ),

    rule(
      '.player iframe',
      decls([
        ['position', 'absolute'],
        ['inset', '0'],
        ['width', '100%'],
        ['height', '100%'],
        ['border', '0'],
      ])
    ),

    rule(
      '.ph',
      decls([
        ['position', 'absolute'],
        ['inset', '0'],
        ['display', 'flex'],
        ['flex-direction', 'column'],
        ['gap', '10px'],
        ['align-items', 'center'],
        ['justify-content', 'center'],
        ['color', 'var(--muted)'],
        ['text-align', 'center'],
        ['padding', '26px'],
      ])
    ),

    rule(
      'h2',
      decls([
        ['font-size', '11.5px'],
        ['text-transform', 'uppercase'],
        ['letter-spacing', '.05em'],
        ['color', 'var(--muted)'],
        ['margin', '0 0 8px'],
        ['font-weight', '650'],
      ])
    ),

    rule(
      '.meta',
      decls([
        ['color', 'var(--muted)'],
        ['font-size', '13px'],
      ])
    ),

    rule(
      '.strong',
      decls([
        ['color', 'var(--text)'],
        ['font-weight', '600'],
      ])
    ),

    rule(
      '.stream',
      decls([
        ['display', 'flex'],
        ['gap', '10px'],
        ['padding', '6px 0'],
        ['border-bottom', '1px solid var(--line)'],
        ['font-size', '13px'],
      ])
    ),

    rule('.stream:last-child', decls([['border-bottom', '0']])),

    rule(
      '.stream .when',
      decls([
        ['color', 'var(--muted)'],
        ['white-space', 'nowrap'],
        ['font-variant-numeric', 'tabular-nums'],
      ])
    ),

    rule(
      '.stream .t',
      decls([
        ['flex', '1'],
        ['min-width', '0'],
        ['overflow', 'hidden'],
        ['text-overflow', 'ellipsis'],
        ['white-space', 'nowrap'],
      ])
    ),

    rule(
      '.stream.now',
      decls([
        ['color', 'var(--tt)'],
        ['font-weight', '650'],
      ])
    ),

    rule(
      '.hint',
      decls([
        ['font-size', '12.5px'],
        ['color', 'var(--muted)'],
        ['line-height', '1.45'],
        ['margin-top', '10px'],
      ])
    ),

    rule('a', decls([['color', 'var(--tt)']])),
    rule('a:hover', decls([['text-decoration', 'underline']])),

    rule(
      'code',
      decls([
        ['background', 'rgba(127,127,127,.15)'],
        ['padding', '1px 5px'],
        ['border-radius', '4px'],
        ['font-size', '12.5px'],
        ['font-family', 'ui-monospace,SFMono-Regular,Menlo,monospace'],
      ])
    ),
  ];
}

/* ------------------------------------------------------------------ */
/* CLI                                                                 */
/* ------------------------------------------------------------------ */

function main(argv) {
  const outPath = argv[2];

  if (!outPath) {
    process.stderr.write(
      'Aufruf: node viewer_5570a0.js <ausgabedatei.css>\n'
    );
    return 1;
  }

  const css = serializeStylesheet(buildStylesheet());

  try {
    fs.mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
    fs.writeFileSync(outPath, css, 'utf8');
  } catch (err) {
    process.stderr.write(`Fehler beim Schreiben von ${outPath}: ${err.message}\n`);
    return 1;
  }

  return 0;
}

process.exitCode = main(process.argv);
