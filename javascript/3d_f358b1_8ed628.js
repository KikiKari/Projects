#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "dafd0a1c8f717e6a53842385e2520fc548cea80201ed212b6229c11ae5bb3d9c", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "javascript"}
// 3d_f358b1.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

'use strict';

/*
 * Erzeugt das Stylesheet 3d_f358b1.css strukturell (Knoten -> Text)
 * und schreibt es in die als Parameter uebergebene Datei.
 *
 * Aufruf: node 3d_f358b1.js [zieldatei]
 */

const fs = require('node:fs');
const path = require('node:path');

/* ------------------------------------------------------------------ */
/* Bausteine des Stylesheet-Modells                                    */
/* ------------------------------------------------------------------ */

/** Kommentarknoten */
const comment = (text) => ({ kind: 'comment', text });

/** Regelknoten: Selektor + geordnete Deklarationsliste */
const rule = (selector, decls) => ({ kind: 'rule', selector, decls });

/** At-Rule-Knoten (z. B. @media) mit Kindknoten */
const at = (name, params, children) => ({ kind: 'at', name, params, children });

/** Deklaration als Paar, damit die Reihenfolge exakt erhalten bleibt */
const d = (prop, value) => [prop, value];

/* ------------------------------------------------------------------ */
/* Serialisierung                                                      */
/* ------------------------------------------------------------------ */

function renderDeclarations(decls, indent) {
  return decls.map(([prop, value]) => `${indent}${prop}:${value};`).join('\n');
}

function renderNode(node, indent = '') {
  switch (node.kind) {
    case 'comment':
      return `${indent}/* ${node.text} */`;

    case 'rule': {
      const head = `${indent}${node.selector}{`;
      const body = renderDeclarations(node.decls, `${indent}  `);
      return `${head}\n${body}\n${indent}}`;
    }

    case 'at': {
      const params = node.params ? ` ${node.params}` : '';
      const head = `${indent}@${node.name}${params}{`;
      const body = node.children
        .map((child) => renderNode(child, `${indent}  `))
        .join('\n\n');
      return `${head}\n${body}\n${indent}}`;
    }

    default:
      throw new Error(`Unbekannter Knotentyp: ${node.kind}`);
  }
}

function renderStylesheet(nodes) {
  return `${nodes.map((node) => renderNode(node)).join('\n\n')}\n`;
}

/* ------------------------------------------------------------------ */
/* Aufbau des Dokuments                                                */
/* ------------------------------------------------------------------ */

const stylesheet = [
  comment(
    'abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}'
  ),
  comment('3d.html — portiert nach css'),
  comment('Quelle: html, Projects@Telegram-Monitor:public/3d.html'),
  comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

  rule(':root', [
    d('--bg', '#fbfaf7'),
    d('--panel', '#fff'),
    d('--line', '#e6e3dc'),
    d('--text', '#16191d'),
    d('--muted', '#5f6773'),
    d('--ac', '#2481cc'),
    d('--buehne', '#0e1420'),
    d('--buehne-line', '#1d2739'),
    d('color-scheme', 'light'),
  ]),

  at('media', '(prefers-color-scheme: dark)', [
    rule(':root', [
      d('--bg', '#0f1115'),
      d('--panel', '#171a21'),
      d('--line', '#262b36'),
      d('--text', '#f2f4f8'),
      d('--muted', '#9aa3b2'),
      d('color-scheme', 'dark'),
    ]),
  ]),

  rule('*', [d('box-sizing', 'border-box')]),

  rule('body', [
    d('margin', '0'),
    d('background', 'var(--bg)'),
    d('color', 'var(--text)'),
    d(
      'font',
      '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
    ),
  ]),

  rule('.wrap', [
    d('max-width', '1240px'),
    d('margin', '0 auto'),
    d('padding', '34px 22px 60px'),
  ]),

  rule('.technik', [
    d('font-size', '12px'),
    d('font-weight', '700'),
    d('letter-spacing', '.1em'),
    d('text-transform', 'uppercase'),
    d('color', 'var(--ac)'),
    d('margin', '0 0 10px'),
  ]),

  rule('h1', [
    d('font-size', 'clamp(30px,5vw,52px)'),
    d('line-height', '1.05'),
    d('margin', '0 0 14px'),
    d('letter-spacing', '-.03em'),
  ]),

  rule('.lede', [
    d('font-size', '16.5px'),
    d('color', 'var(--muted)'),
    d('max-width', '62ch'),
    d('margin', '0 0 26px'),
  ]),

  rule('.raster', [
    d('display', 'grid'),
    d('grid-template-columns', 'minmax(0,1fr) 288px'),
    d('gap', '18px'),
    d('align-items', 'start'),
  ]),

  at('media', '(max-width:880px)', [
    rule('.raster', [d('grid-template-columns', '1fr')]),
  ]),

  rule('.buehne', [
    d('position', 'relative'),
    d('background', 'var(--buehne)'),
    d('border-radius', '14px'),
    d('overflow', 'hidden'),
    d('min-height', '520px'),
    d('aspect-ratio', '16/11'),
  ]),

  rule('.buehne canvas', [
    d('display', 'block'),
    d('width', '100%'),
    d('height', '100%'),
  ]),

  rule('.knoepfe', [
    d('position', 'absolute'),
    d('top', '14px'),
    d('right', '14px'),
    d('display', 'flex'),
    d('gap', '8px'),
    d('z-index', '2'),
  ]),

  rule('button', [
    d('font', 'inherit'),
    d('font-size', '14px'),
    d('font-weight', '650'),
    d('padding', '9px 14px'),
    d('border-radius', '9px'),
    d('border', '1px solid var(--line)'),
    d('background', 'var(--panel)'),
    d('color', 'var(--text)'),
    d('cursor', 'pointer'),
  ]),

  rule('button:hover', [d('border-color', 'var(--ac)')]),

  rule('button[aria-pressed="true"]', [
    d('background', 'var(--ac)'),
    d('border-color', 'var(--ac)'),
    d('color', '#fff'),
  ]),

  rule('.karte', [
    d('background', 'var(--panel)'),
    d('border', '1px solid var(--line)'),
    d('border-radius', '14px'),
    d('padding', '20px'),
  ]),

  rule('.karte h2', [
    d('font-size', '11px'),
    d('font-weight', '700'),
    d('letter-spacing', '.09em'),
    d('text-transform', 'uppercase'),
    d('color', 'var(--muted)'),
    d('margin', '0 0 12px'),
  ]),

  rule('.karte h3', [
    d('font-size', '23px'),
    d('margin', '0 0 4px'),
    d('letter-spacing', '-.02em'),
  ]),

  rule('.karte .sub', [
    d('color', 'var(--muted)'),
    d('margin', '0 0 18px'),
    d('font-size', '14.5px'),
  ]),

  rule('.feld', [
    d('border-top', '1px solid var(--line)'),
    d('padding', '12px 0 0'),
    d('margin', '0 0 12px'),
  ]),

  rule('.feld dt', [
    d('font-size', '11px'),
    d('font-weight', '700'),
    d('letter-spacing', '.08em'),
    d('text-transform', 'uppercase'),
    d('color', 'var(--muted)'),
    d('margin', '0 0 3px'),
  ]),

  rule('.feld dd', [d('margin', '0'), d('font-weight', '650')]),

  rule('.blaettern', [d('display', 'flex'), d('gap', '8px'), d('margin-top', '16px')]),

  rule('.blaettern button', [
    d('flex', '1'),
    d('text-align', 'center'),
    d('line-height', '1.25'),
    d('padding', '11px 8px'),
  ]),

  rule('.legende', [
    d('display', 'flex'),
    d('gap', '22px'),
    d('flex-wrap', 'wrap'),
    d('margin', '16px 0 0'),
    d('font-size', '13.5px'),
    d('color', 'var(--muted)'),
  ]),

  rule('.legende span', [
    d('display', 'inline-flex'),
    d('align-items', 'center'),
    d('gap', '9px'),
  ]),

  rule('.strich', [
    d('width', '30px'),
    d('height', '0'),
    d('border-top-width', '3px'),
    d('border-top-style', 'solid'),
    d('display', 'inline-block'),
  ]),

  rule('.fuss', [
    d('margin', '14px 0 0'),
    d('font-size', '13px'),
    d('color', 'var(--muted)'),
    d('max-width', '80ch'),
  ]),

  rule('.fehler', [
    d('padding', '40px'),
    d('text-align', 'center'),
    d('color', 'var(--muted)'),
  ]),

  rule('a', [d('color', 'var(--ac)')]),
];

/* ------------------------------------------------------------------ */
/* Datei schreiben                                                     */
/* ------------------------------------------------------------------ */

function main(argv) {
  const ziel = argv[2] || '3d_f358b1.css';
  const css = renderStylesheet(stylesheet);

  const verzeichnis = path.dirname(path.resolve(ziel));
  fs.mkdirSync(verzeichnis, { recursive: true });
  fs.writeFileSync(ziel, css, 'utf8');

  process.stdout.write(`${ziel}\n`);
}

main(process.argv);
