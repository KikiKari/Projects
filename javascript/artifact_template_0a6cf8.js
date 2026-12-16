#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "d02e8aa4b3d94e649494a8d14b38bb28c42911d08aeb58b2ad9e754601348336", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "javascript"}
// artifact_template.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

/* ---------- Bausteine der CSS-Erzeugung ---------- */

const decl = (prop, value) => ({ prop, value });
const rule = (selector, declarations) => ({ kind: 'rule', selector, declarations });
const atRule = (header, children) => ({ kind: 'at', header, children });
const comment = (text) => ({ kind: 'comment', text });

/* ---------- Serialisierung ---------- */

function renderDeclarations(declarations, indent) {
  return declarations
    .map(({ prop, value }) => `${indent}  ${prop}: ${value};`)
    .join('\n');
}

function renderNode(node, indent = '') {
  switch (node.kind) {
    case 'comment':
      return `${indent}/* ${node.text} */`;
    case 'rule':
      return `${indent}${node.selector} {\n${renderDeclarations(node.declarations, indent)}\n${indent}}`;
    case 'at':
      return `${indent}${node.header} {\n${node.children
        .map((child) => renderNode(child, indent + '  '))
        .join('\n')}\n${indent}}`;
    default:
      throw new Error(`Unbekannter Knotentyp: ${node.kind}`);
  }
}

function renderStylesheet(nodes) {
  return nodes.map((node) => renderNode(node)).join('\n\n') + '\n';
}

/* ---------- Das Dokument ---------- */

function buildStylesheet() {
  return [
    comment(
      'abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede43c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"}'
    ),
    comment('artifact_template.html — portiert nach css'),
    comment('Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html'),
    comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

    rule(':root', [
      decl('--bg', '#ffffff'),
      decl('--soft', '#f6f7f9'),
      decl('--line', '#e3e6ea'),
      decl('--text', '#16191d'),
      decl('--muted', '#6b7280'),
      decl('--accent', '#2481cc'),
      decl('--accent-soft', '#e8f2fb'),
      decl('--discord', '#5865f2'),
      decl('--discord-soft', '#eceefe'),
      decl('--ok', '#15803d'),
      decl('--ok-soft', '#e7f6ec'),
      decl('--err', '#b91c1c'),
      decl('--err-soft', '#fdeceb'),
      decl('--warn', '#b45309'),
      decl('--warn-soft', '#fdf3e3'),
      decl('color-scheme', 'light'),
    ]),

    rule('*', [decl('box-sizing', 'border-box')]),

    rule('body', [
      decl('margin', '0'),
      decl('background', 'var(--bg)'),
      decl('color', 'var(--text)'),
      decl(
        'font',
        '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
      ),
    ]),

    rule('.wrap', [
      decl('max-width', '940px'),
      decl('margin', '0 auto'),
      decl('padding', '4px 2px 40px'),
    ]),

    rule('h1', [decl('font-size', '20px'), decl('margin', '0 0 4px')]),

    rule('h2', [
      decl('font-size', '14px'),
      decl('margin', '26px 0 10px'),
      decl('text-transform', 'uppercase'),
      decl('letter-spacing', '.05em'),
      decl('color', 'var(--muted)'),
      decl('font-weight', '650'),
    ]),

    rule('.sub', [
      decl('color', 'var(--muted)'),
      decl('font-size', '13px'),
      decl('margin', '0 0 12px'),
    ]),

    rule('.bar', [
      decl('display', 'flex'),
      decl('gap', '8px'),
      decl('flex-wrap', 'wrap'),
      decl('align-items', 'center'),
      decl('margin', '12px 0 6px'),
    ]),

    rule('select,input', [
      decl('font', 'inherit'),
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '8px'),
      decl('padding', '7px 10px'),
      decl('background', 'var(--bg)'),
      decl('color', 'var(--text)'),
    ]),

    rule('button', [
      decl('font', 'inherit'),
      decl('font-weight', '600'),
      decl('border', '1px solid var(--line)'),
      decl('background', 'var(--bg)'),
      decl('color', 'var(--text)'),
      decl('border-radius', '8px'),
      decl('padding', '7px 13px'),
      decl('cursor', 'pointer'),
    ]),

    rule('button.primary', [
      decl('background', 'var(--accent)'),
      decl('border-color', 'var(--accent)'),
      decl('color', '#fff'),
    ]),

    rule('button:disabled', [
      decl('opacity', '.55'),
      decl('cursor', 'default'),
    ]),

    rule('.live', [
      decl('display', 'inline-flex'),
      decl('align-items', 'center'),
      decl('gap', '7px'),
      decl('font-size', '12.5px'),
      decl('color', 'var(--muted)'),
      decl('font-weight', '600'),
    ]),

    rule('.dot', [
      decl('width', '9px'),
      decl('height', '9px'),
      decl('border-radius', '50%'),
      decl('background', 'var(--ok)'),
      decl('animation', 'pulse 1.8s infinite'),
    ]),

    rule('.dot.paused', [
      decl('background', 'var(--muted)'),
      decl('animation', 'none'),
    ]),

    rule('.dot.err', [
      decl('background', 'var(--err)'),
      decl('animation', 'none'),
    ]),

    atRule('@keyframes pulse', [
      rule('0%,100%', [decl('opacity', '1')]),
      rule('50%', [decl('opacity', '.3')]),
    ]),

    rule('.chips', [
      decl('display', 'flex'),
      decl('gap', '6px'),
      decl('flex-wrap', 'wrap'),
      decl('margin', '8px 0 4px'),
    ]),

    rule('.chip', [
      decl('font-size', '11.5px'),
      decl('padding', '3px 9px'),
      decl('border-radius', '99px'),
      decl('background', 'var(--ok-soft)'),
      decl('color', 'var(--ok)'),
      decl('font-weight', '650'),
    ]),

    rule('.chip.off', [
      decl('background', 'var(--soft)'),
      decl('color', 'var(--muted)'),
    ]),

    rule('.chip.mode', [
      decl('background', 'var(--accent-soft)'),
      decl('color', 'var(--accent)'),
    ]),

    rule('.chip.warn', [
      decl('background', 'var(--warn-soft)'),
      decl('color', 'var(--warn)'),
    ]),

    rule('.card', [
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '12px'),
      decl('padding', '14px 16px'),
      decl('margin-bottom', '10px'),
    ]),

    rule('.head', [
      decl('display', 'flex'),
      decl('gap', '11px'),
      decl('align-items', 'flex-start'),
    ]),

    rule('.avatar', [
      decl('width', '38px'),
      decl('height', '38px'),
      decl('border-radius', '50%'),
      decl('object-fit', 'cover'),
      decl('background', 'var(--soft)'),
      decl('flex', 'none'),
    ]),

    rule('.title', [
      decl('font-weight', '650'),
      decl('font-size', '15px'),
      decl('display', 'flex'),
      decl('gap', '7px'),
      decl('align-items', 'center'),
      decl('flex-wrap', 'wrap'),
    ]),

    rule('.meta', [
      decl('color', 'var(--muted)'),
      decl('font-size', '12.5px'),
      decl('margin-top', '2px'),
    ]),

    rule('.desc', [
      decl('font-size', '13.5px'),
      decl('margin-top', '7px'),
      decl('white-space', 'pre-wrap'),
    ]),

    rule('.tag', [
      decl('font-size', '11px'),
      decl('padding', '2px 7px'),
      decl('border-radius', '5px'),
      decl('background', 'var(--soft)'),
      decl('color', 'var(--muted)'),
      decl('font-weight', '650'),
    ]),

    rule('.tag.tg', [
      decl('background', 'var(--accent-soft)'),
      decl('color', 'var(--accent)'),
    ]),

    rule('.tag.dc', [
      decl('background', 'var(--discord-soft)'),
      decl('color', 'var(--discord)'),
    ]),

    rule('.tag.ok', [
      decl('background', 'var(--ok-soft)'),
      decl('color', 'var(--ok)'),
    ]),

    rule('.tag.no', [
      decl('background', 'var(--err-soft)'),
      decl('color', 'var(--err)'),
    ]),

    rule('.score', [
      decl('font-variant-numeric', 'tabular-nums'),
      decl('font-size', '11.5px'),
      decl('color', 'var(--muted)'),
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '5px'),
      decl('padding', '1px 6px'),
    ]),

    rule('.stream', [
      decl('max-height', '430px'),
      decl('overflow', 'auto'),
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '10px'),
      decl('padding', '4px 12px'),
      decl('margin-top', '11px'),
      decl('background', 'var(--soft)'),
    ]),

    rule('.post', [
      decl('border-left', '3px solid var(--accent-soft)'),
      decl('padding', '6px 0 6px 11px'),
      decl('margin', '9px 0'),
      decl('background', 'var(--bg)'),
      decl('border-radius', '0 6px 6px 0'),
      decl('padding-right', '8px'),
    ]),

    rule('.post.fresh', [
      decl('border-left-color', 'var(--ok)'),
      decl('background', '#f3fbf5'),
    ]),

    rule('.when', [
      decl('color', 'var(--muted)'),
      decl('font-size', '12px'),
    ]),

    rule('.txt', [
      decl('font-size', '13.5px'),
      decl('white-space', 'pre-wrap'),
      decl('margin-top', '3px'),
      decl('word-break', 'break-word'),
    ]),

    rule('.reac', [
      decl('font-size', '12px'),
      decl('color', 'var(--muted)'),
      decl('margin-top', '4px'),
    ]),

    rule('.new-badge', [
      decl('background', 'var(--ok)'),
      decl('color', '#fff'),
      decl('font-size', '10.5px'),
      decl('font-weight', '700'),
      decl('padding', '1px 6px'),
      decl('border-radius', '4px'),
      decl('margin-left', '6px'),
    ]),

    rule('.empty', [
      decl('color', 'var(--muted)'),
      decl('border', '1px dashed var(--line)'),
      decl('border-radius', '10px'),
      decl('padding', '16px'),
      decl('text-align', 'center'),
      decl('font-size', '13.5px'),
    ]),

    rule('.errbox', [
      decl('background', 'var(--err-soft)'),
      decl('border', '1px solid #f5c6c2'),
      decl('color', 'var(--err)'),
      decl('padding', '9px 12px'),
      decl('border-radius', '8px'),
      decl('font-size', '13px'),
      decl('margin-top', '8px'),
    ]),

    rule('.note', [
      decl('background', 'var(--soft)'),
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '10px'),
      decl('padding', '12px 14px'),
      decl('font-size', '13.5px'),
      decl('color', 'var(--muted)'),
      decl('margin-top', '18px'),
    ]),

    rule('.note b', [decl('color', 'var(--text)')]),

    rule('code', [
      decl('background', 'var(--soft)'),
      decl('padding', '1px 5px'),
      decl('border-radius', '4px'),
      decl('font-size', '12.5px'),
      decl('font-family', 'ui-monospace,SFMono-Regular,Menlo,monospace'),
    ]),

    rule('a', [
      decl('color', 'var(--accent)'),
      decl('text-decoration', 'none'),
    ]),

    rule('a:hover', [decl('text-decoration', 'underline')]),

    rule('details', [
      decl('margin-top', '20px'),
      decl('border', '1px solid var(--line)'),
      decl('border-radius', '12px'),
      decl('padding', '12px 14px'),
    ]),

    rule('summary', [
      decl('cursor', 'pointer'),
      decl('font-weight', '650'),
      decl('font-size', '14px'),
    ]),
  ];
}

/* ---------- Einstiegspunkt ---------- */

function main(argv) {
  const target = argv[2];

  if (!target) {
    process.stderr.write(
      'Aufruf: artifact_template.js <ziel-datei.css>\n'
    );
    return 2;
  }

  const css = renderStylesheet(buildStylesheet());
  const absolute = path.resolve(target);

  fs.mkdirSync(path.dirname(absolute), { recursive: true });
  fs.writeFileSync(absolute, css, 'utf8');

  process.stderr.write(
    `CSS geschrieben: ${absolute} (${Buffer.byteLength(css, 'utf8')} Bytes)\n`
  );
  return 0;
}

process.exitCode = main(process.argv);
