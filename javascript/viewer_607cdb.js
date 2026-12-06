#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "03198dea7d725e1eadc19c9b9b3f98f12aa06a5167c602f4b91c98af0d5fb1a6", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "javascript"}
// viewer.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

'use strict';

/*
 * Erzeugt viewer.css strukturell (Regeln, At-Regeln, Deklarationen)
 * und schreibt das Ergebnis in die als Parameter uebergebene Datei.
 */

const fs = require('node:fs');
const path = require('node:path');

/* ---------- Bausteine der CSS-Struktur ---------- */

const decl = (prop, value) => ({ type: 'decl', prop, value });
const rule = (selector, children) => ({ type: 'rule', selector, children });
const at = (name, params, children) => ({ type: 'at', name, params, children });
const comment = (text) => ({ type: 'comment', text });

/* ---------- Serialisierung ---------- */

function serialize(nodes, depth = 0) {
  const pad = '  '.repeat(depth);
  const lines = [];

  for (const node of nodes) {
    switch (node.type) {
      case 'comment':
        lines.push(`${pad}/* ${node.text} */`);
        break;

      case 'decl':
        lines.push(`${pad}${node.prop}: ${node.value};`);
        break;

      case 'rule':
        lines.push(`${pad}${node.selector} {`);
        lines.push(serialize(node.children, depth + 1));
        lines.push(`${pad}}`);
        break;

      case 'at': {
        const head = node.params ? `@${node.name} ${node.params}` : `@${node.name}`;
        lines.push(`${pad}${head} {`);
        lines.push(serialize(node.children, depth + 1));
        lines.push(`${pad}}`);
        break;
      }

      default:
        throw new Error(`Unbekannter Knotentyp: ${node.type}`);
    }
  }

  return lines.join('\n');
}

/* ---------- Das Dokument ---------- */

const stylesheet = [
  comment(
    'abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}'
  ),
  comment('viewer.html — portiert nach css'),
  comment('Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html'),
  comment('Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py'),

  rule(':root', [
    decl('--bg', '#0f1115'),
    decl('--card', '#171a21'),
    decl('--line', '#262b36'),
    decl('--text', '#f2f4f8'),
    decl('--muted', '#9aa3b2'),
    decl('--tt', '#fe2c55'),
    decl('--ok', '#22c55e'),
    decl('--warn', '#f59e0b'),
    decl('color-scheme', 'dark'),
  ]),

  at('media', '(prefers-color-scheme: light)', [
    rule(':root', [
      decl('--bg', '#f6f7f9'),
      decl('--card', '#fff'),
      decl('--line', '#e3e6ea'),
      decl('--text', '#16191d'),
      decl('--muted', '#6b7280'),
    ]),
  ]),

  rule('*', [decl('box-sizing', 'border-box')]),

  rule('body', [
    decl('margin', '0'),
    decl('background', 'var(--bg)'),
    decl('color', 'var(--text)'),
    decl(
      'font',
      '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
    ),
  ]),

  rule('.wrap', [
    decl('max-width', '1180px'),
    decl('margin', '0 auto'),
    decl('padding', '16px'),
  ]),

  rule('header', [
    decl('display', 'flex'),
    decl('gap', '12px'),
    decl('align-items', 'center'),
    decl('flex-wrap', 'wrap'),
    decl('margin-bottom', '12px'),
  ]),

  rule('h1', [
    decl('font-size', '17px'),
    decl('margin', '0'),
    decl('font-weight', '650'),
  ]),

  rule('.badge', [
    decl('display', 'inline-flex'),
    decl('align-items', 'center'),
    decl('gap', '6px'),
    decl('font-size', '11.5px'),
    decl('font-weight', '700'),
    decl('padding', '3px 10px'),
    decl('border-radius', '99px'),
    decl('background', '#2a2f3a'),
    decl('color', 'var(--muted)'),
  ]),

  rule('.badge.live', [
    decl('background', 'var(--tt)'),
    decl('color', '#fff'),
  ]),

  rule('.badge .dot', [
    decl('width', '6px'),
    decl('height', '6px'),
    decl('border-radius', '50%'),
    decl('background', 'currentColor'),
  ]),

  rule('.badge.live .dot', [decl('animation', 'pulse 1.6s infinite')]),

  at('keyframes', 'pulse', [
    rule('0%, 100%', [decl('opacity', '1')]),
    rule('50%', [decl('opacity', '.25')]),
  ]),

  rule('input, select, button', [
    decl('font', 'inherit'),
    decl('border-radius', '8px'),
    decl('border', '1px solid var(--line)'),
    decl('background', 'var(--card)'),
    decl('color', 'var(--text)'),
    decl('padding', '9px 12px'),
  ]),

  rule('input', [decl('min-width', '220px')]),

  rule('button', [
    decl('cursor', 'pointer'),
    decl('font-weight', '600'),
  ]),

  rule('button.primary', [
    decl('background', 'var(--tt)'),
    decl('border-color', 'var(--tt)'),
    decl('color', '#fff'),
  ]),

  rule('.row', [
    decl('display', 'flex'),
    decl('gap', '8px'),
    decl('flex-wrap', 'wrap'),
    decl('align-items', 'center'),
    decl('margin-bottom', '10px'),
  ]),

  rule('.grid', [
    decl('display', 'grid'),
    decl('grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'),
    decl('gap', '14px'),
  ]),

  at('media', '(max-width: 900px)', [
    rule('.grid', [decl('grid-template-columns', '1fr')]),
  ]),

  rule('.card', [
    decl('background', 'var(--card)'),
    decl('border', '1px solid var(--line)'),
    decl('border-radius', '12px'),
    decl('padding', '14px'),
  ]),

  rule('.player', [
    decl('position', 'relative'),
    decl('width', '100%'),
    decl('aspect-ratio', '9/16'),
    decl('max-height', '80vh'),
    decl('background', '#000'),
    decl('border-radius', '12px'),
    decl('overflow', 'hidden'),
    decl('border', '1px solid var(--line)'),
  ]),

  rule('.player iframe', [
    decl('position', 'absolute'),
    decl('inset', '0'),
    decl('width', '100%'),
    decl('height', '100%'),
    decl('border', '0'),
  ]),

  rule('.ph', [
    decl('position', 'absolute'),
    decl('inset', '0'),
    decl('display', 'flex'),
    decl('flex-direction', 'column'),
    decl('gap', '10px'),
    decl('align-items', 'center'),
    decl('justify-content', 'center'),
    decl('color', 'var(--muted)'),
    decl('text-align', 'center'),
    decl('padding', '26px'),
  ]),

  rule('h2', [
    decl('font-size', '11.5px'),
    decl('text-transform', 'uppercase'),
    decl('letter-spacing', '.05em'),
    decl('color', 'var(--muted)'),
    decl('margin', '0 0 8px'),
    decl('font-weight', '650'),
  ]),

  rule('.meta', [
    decl('color', 'var(--muted)'),
    decl('font-size', '13px'),
  ]),

  rule('.strong', [
    decl('color', 'var(--text)'),
    decl('font-weight', '600'),
  ]),

  rule('.stream', [
    decl('display', 'flex'),
    decl('gap', '10px'),
    decl('padding', '6px 0'),
    decl('border-bottom', '1px solid var(--line)'),
    decl('font-size', '13px'),
  ]),

  rule('.stream:last-child', [decl('border-bottom', '0')]),

  rule('.stream .when', [
    decl('color', 'var(--muted)'),
    decl('white-space', 'nowrap'),
    decl('font-variant-numeric', 'tabular-nums'),
  ]),

  rule('.stream .t', [
    decl('flex', '1'),
    decl('min-width', '0'),
    decl('overflow', 'hidden'),
    decl('text-overflow', 'ellipsis'),
    decl('white-space', 'nowrap'),
  ]),

  rule('.stream.now', [
    decl('color', 'var(--tt)'),
    decl('font-weight', '650'),
  ]),

  rule('.hint', [
    decl('font-size', '12.5px'),
    decl('color', 'var(--muted)'),
    decl('line-height', '1.45'),
    decl('margin-top', '10px'),
  ]),

  rule('a', [decl('color', 'var(--tt)')]),

  rule('a:hover', [decl('text-decoration', 'underline')]),

  rule('code', [
    decl('background', 'rgba(127, 127, 127, .15)'),
    decl('padding', '1px 5px'),
    decl('border-radius', '4px'),
    decl('font-size', '12.5px'),
    decl('font-family', 'ui-monospace, SFMono-Regular, Menlo, monospace'),
  ]),
];

/* ---------- Ausgabe ---------- */

function main(argv) {
  const target = argv[2] || 'viewer.css';
  const css = serialize(stylesheet) + '\n';

  const dir = path.dirname(path.resolve(target));
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(target, css, 'utf8');

  process.stderr.write(`viewer.css geschrieben: ${target} (${css.length} Bytes)\n`);
}

main(process.argv);
