#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "669f53a510f56f8a720b5bc3f3fa799f4e9bd1c83bfe524ef2cce9df1e973556", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "javascript"}
// 3d_fde092.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

// --- CSS-AST-Werkzeuge ---------------------------------------------------

const decl = (prop, value) => ({ type: 'decl', prop, value });
const rule = (selector, decls) => ({ type: 'rule', selector, decls });
const at = (name, params, children) => ({ type: 'at', name, params, children });
const comment = (text) => ({ type: 'comment', text });

function serialize(nodes, indent = '') {
  const lines = [];
  for (const node of nodes) {
    switch (node.type) {
      case 'comment':
        lines.push(`${indent}/* ${node.text} */`);
        break;
      case 'rule':
        lines.push(`${indent}${node.selector}{`);
        for (const d of node.decls) lines.push(`${indent}  ${d.prop}:${d.value};`);
        lines.push(`${indent}}`);
        break;
      case 'at':
        lines.push(`${indent}@${node.name} ${node.params}{`);
        lines.push(serialize(node.children, indent + '  '));
        lines.push(`${indent}}`);
        break;
      default:
        throw new Error(`Unbekannter Knoten: ${node.type}`);
    }
  }
  return lines.join('\n');
}

// --- Dokument ------------------------------------------------------------

const document = [
  comment('abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}'),
  comment('3d.html — portiert nach css'),
  comment('Quelle: html, Projects@secret-vault-public:public/3d.html'),
  comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

  rule(':root', [
    decl('--bg', '#fbfaf7'),
    decl('--panel', '#fff'),
    decl('--line', '#e6e3dc'),
    decl('--text', '#16191d'),
    decl('--muted', '#5f6773'),
    decl('--ac', '#5b5bd6'),
    decl('--buehne', '#0e1420'),
    decl('--buehne-line', '#1d2739'),
    decl('color-scheme', 'light'),
  ]),

  at('media', '(prefers-color-scheme: dark)', [
    rule(':root', [
      decl('--bg', '#0f1115'),
      decl('--panel', '#171a21'),
      decl('--line', '#262b36'),
      decl('--text', '#f2f4f8'),
      decl('--muted', '#9aa3b2'),
      decl('color-scheme', 'dark'),
    ]),
  ]),

  rule('*', [decl('box-sizing', 'border-box')]),

  rule('body', [
    decl('margin', '0'),
    decl('background', 'var(--bg)'),
    decl('color', 'var(--text)'),
    decl('font', '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'),
  ]),

  rule('.wrap', [
    decl('max-width', '1240px'),
    decl('margin', '0 auto'),
    decl('padding', '34px 22px 60px'),
  ]),

  rule('.technik', [
    decl('font-size', '12px'),
    decl('font-weight', '700'),
    decl('letter-spacing', '.1em'),
    decl('text-transform', 'uppercase'),
    decl('color', 'var(--ac)'),
    decl('margin', '0 0 10px'),
  ]),

  rule('h1', [
    decl('font-size', 'clamp(30px,5vw,52px)'),
    decl('line-height', '1.05'),
    decl('margin', '0 0 14px'),
    decl('letter-spacing', '-.03em'),
  ]),

  rule('.lede', [
    decl('font-size', '16.5px'),
    decl('color', 'var(--muted)'),
    decl('max-width', '62ch'),
    decl('margin', '0 0 26px'),
  ]),

  rule('.raster', [
    decl('display', 'grid'),
    decl('grid-template-columns', 'minmax(0,1fr) 288px'),
    decl('gap', '18px'),
    decl('align-items', 'start'),
  ]),

  at('media', '(max-width:880px)', [
    rule('.raster', [decl('grid-template-columns', '1fr')]),
  ]),

  rule('.buehne', [
    decl('position', 'relative'),
    decl('background', 'var(--buehne)'),
    decl('border-radius', '14px'),
    decl('overflow', 'hidden'),
    decl('min-height', '520px'),
    decl('aspect-ratio', '16/11'),
  ]),

  rule('.buehne canvas', [
    decl('display', 'block'),
    decl('width', '100%'),
    decl('height', '100%'),
  ]),

  rule('.knoepfe', [
    decl('position', 'absolute'),
    decl('top', '14px'),
    decl('right', '14px'),
    decl('display', 'flex'),
    decl('gap', '8px'),
    decl('z-index', '2'),
  ]),

  rule('button', [
    decl('font', 'inherit'),
    decl('font-size', '14px'),
    decl('font-weight', '650'),
    decl('padding', '9px 14px'),
    decl('border-radius', '9px'),
    decl('border', '1px solid var(--line)'),
    decl('background', 'var(--panel)'),
    decl('color', 'var(--text)'),
    decl('cursor', 'pointer'),
  ]),

  rule('button:hover', [decl('border-color', 'var(--ac)')]),

  rule('button[aria-pressed="true"]', [
    decl('background', 'var(--ac)'),
    decl('border-color', 'var(--ac)'),
    decl('color', '#fff'),
  ]),

  rule('.karte', [
    decl('background', 'var(--panel)'),
    decl('border', '1px solid var(--line)'),
    decl('border-radius', '14px'),
    decl('padding', '20px'),
  ]),

  rule('.karte h2', [
    decl('font-size', '11px'),
    decl('font-weight', '700'),
    decl('letter-spacing', '.09em'),
    decl('text-transform', 'uppercase'),
    decl('color', 'var(--muted)'),
    decl('margin', '0 0 12px'),
  ]),

  rule('.karte h3', [
    decl('font-size', '23px'),
    decl('margin', '0 0 4px'),
    decl('letter-spacing', '-.02em'),
  ]),

  rule('.karte .sub', [
    decl('color', 'var(--muted)'),
    decl('margin', '0 0 18px'),
    decl('font-size', '14.5px'),
  ]),

  rule('.feld', [
    decl('border-top', '1px solid var(--line)'),
    decl('padding', '12px 0 0'),
    decl('margin', '0 0 12px'),
  ]),

  rule('.feld dt', [
    decl('font-size', '11px'),
    decl('font-weight', '700'),
    decl('letter-spacing', '.08em'),
    decl('text-transform', 'uppercase'),
    decl('color', 'var(--muted)'),
    decl('margin', '0 0 3px'),
  ]),

  rule('.feld dd', [
    decl('margin', '0'),
    decl('font-weight', '650'),
  ]),

  rule('.blaettern', [
    decl('display', 'flex'),
    decl('gap', '8px'),
    decl('margin-top', '16px'),
  ]),

  rule('.blaettern button', [
    decl('flex', '1'),
    decl('text-align', 'center'),
    decl('line-height', '1.25'),
    decl('padding', '11px 8px'),
  ]),

  rule('.legende', [
    decl('display', 'flex'),
    decl('gap', '22px'),
    decl('flex-wrap', 'wrap'),
    decl('margin', '16px 0 0'),
    decl('font-size', '13.5px'),
    decl('color', 'var(--muted)'),
  ]),

  rule('.legende span', [
    decl('display', 'inline-flex'),
    decl('align-items', 'center'),
    decl('gap', '9px'),
  ]),

  rule('.strich', [
    decl('width', '30px'),
    decl('height', '0'),
    decl('border-top-width', '3px'),
    decl('border-top-style', 'solid'),
    decl('display', 'inline-block'),
  ]),

  rule('.fuss', [
    decl('margin', '14px 0 0'),
    decl('font-size', '13px'),
    decl('color', 'var(--muted)'),
    decl('max-width', '80ch'),
  ]),

  rule('.fehler', [
    decl('padding', '40px'),
    decl('text-align', 'center'),
    decl('color', 'var(--muted)'),
  ]),

  rule('a', [decl('color', 'var(--ac)')]),
];

// --- Ausgabe -------------------------------------------------------------

function main(argv) {
  const target = argv[2];
  if (!target) {
    process.stderr.write('Aufruf: node 3d_fde092.js <ausgabe.css>\n');
    process.exitCode = 2;
    return;
  }
  const css = serialize(document) + '\n';
  const dir = path.dirname(path.resolve(target));
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(target, css, 'utf8');
}

main(process.argv);
