#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "37e71073f76ec534983bc236354ccaa2cb2fb573a324f765724997546bf4d1d3", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "javascript"}
// TikTok-Live-Viewer.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const path = require('node:path');

/* ------------------------------------------------------------------ */
/* Kleine DSL: CSS wird als Baum aufgebaut und anschliessend          */
/* serialisiert — keine eingebettete Zeichenkette.                    */
/* ------------------------------------------------------------------ */

function normalizeDeclarations(declarations) {
  const entries = Array.isArray(declarations)
    ? declarations
    : Object.entries(declarations);
  return entries.map(([prop, value]) => ({ prop, value: String(value) }));
}

const comment = (text) => ({ type: 'comment', text });

const rule = (selector, declarations) => ({
  type: 'rule',
  selector,
  declarations: normalizeDeclarations(declarations),
});

const atRule = (name, params, children = []) => ({
  type: 'at',
  name,
  params,
  children,
});

const keyframes = (name, frames) => ({
  type: 'keyframes',
  name,
  frames: frames.map((frame) => ({
    selectors: frame.selectors,
    declarations: normalizeDeclarations(frame.declarations),
  })),
});

/* ------------------------------------------------------------------ */
/* Serialisierung                                                     */
/* ------------------------------------------------------------------ */

function serializeNode(node, indent) {
  const pad = '  '.repeat(indent);

  switch (node.type) {
    case 'comment':
      return node.text
        .split('\n')
        .map((line) => pad + line)
        .join('\n');

    case 'rule': {
      const body = node.declarations
        .map((d) => `${pad}  ${d.prop}: ${d.value};`)
        .join('\n');
      return `${pad}${node.selector} {\n${body}\n${pad}}`;
    }

    case 'at': {
      const head = `${pad}@${node.name}${node.params ? ' ' + node.params : ''}`;
      if (node.children.length === 0) {
        return `${head};`;
      }
      const body = node.children
        .map((child) => serializeNode(child, indent + 1))
        .join('\n');
      return `${head} {\n${body}\n${pad}}`;
    }

    case 'keyframes': {
      const head = `${pad}@keyframes ${node.name}`;
      const body = node.frames
        .map((frame) => {
          const decls = frame.declarations
            .map((d) => `${pad}    ${d.prop}: ${d.value};`)
            .join('\n');
          return `${pad}  ${frame.selectors.join(', ')} {\n${decls}\n${pad}  }`;
        })
        .join('\n');
      return `${head} {\n${body}\n${pad}}`;
    }

    default:
      throw new Error(`Unbekannter Knotentyp: ${node.type}`);
  }
}

function serialize(nodes) {
  return nodes.map((node) => serializeNode(node, 0)).join('\n\n');
}

/* ------------------------------------------------------------------ */
/* Dokument                                                           */
/* ------------------------------------------------------------------ */

const document = [
  comment('abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}'),
  comment('TikTok-Live-Viewer.html — portiert nach css'),
  comment('Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html'),
  comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

  rule(':root', {
    '--bg': '#0f1115',
    '--card': '#171a21',
    '--line': '#262b36',
    '--text': '#f2f4f8',
    '--muted': '#9aa3b2',
    '--tt': '#fe2c55',
    '--ok': '#22c55e',
    '--warn': '#f59e0b',
    'color-scheme': 'dark',
  }),

  atRule('media', '(prefers-color-scheme: light)', [
    rule(':root', {
      '--bg': '#f6f7f9',
      '--card': '#fff',
      '--line': '#e3e6ea',
      '--text': '#16191d',
      '--muted': '#6b7280',
    }),
  ]),

  rule('*', {
    'box-sizing': 'border-box',
  }),

  rule('body', {
    margin: '0',
    background: 'var(--bg)',
    color: 'var(--text)',
    font: '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
  }),

  rule('.wrap', {
    'max-width': '1180px',
    margin: '0 auto',
    padding: '16px',
  }),

  rule('header', {
    display: 'flex',
    gap: '12px',
    'align-items': 'center',
    'flex-wrap': 'wrap',
    'margin-bottom': '12px',
  }),

  rule('h1', {
    'font-size': '17px',
    margin: '0',
    'font-weight': '650',
  }),

  rule('.badge', {
    display: 'inline-flex',
    'align-items': 'center',
    gap: '6px',
    'font-size': '11.5px',
    'font-weight': '700',
    padding: '3px 10px',
    'border-radius': '99px',
    background: '#2a2f3a',
    color: 'var(--muted)',
  }),

  rule('.badge.live', {
    background: 'var(--tt)',
    color: '#fff',
  }),

  rule('.badge .dot', {
    width: '6px',
    height: '6px',
    'border-radius': '50%',
    background: 'currentColor',
  }),

  rule('.badge.live .dot', {
    animation: 'pulse 1.6s infinite',
  }),

  keyframes('pulse', [
    { selectors: ['0%', '100%'], declarations: { opacity: '1' } },
    { selectors: ['50%'], declarations: { opacity: '.25' } },
  ]),

  rule('input, select, button', {
    font: 'inherit',
    'border-radius': '8px',
    border: '1px solid var(--line)',
    background: 'var(--card)',
    color: 'var(--text)',
    padding: '9px 12px',
  }),

  rule('input', {
    'min-width': '220px',
  }),

  rule('button', {
    cursor: 'pointer',
    'font-weight': '600',
  }),

  rule('button.primary', {
    background: 'var(--tt)',
    'border-color': 'var(--tt)',
    color: '#fff',
  }),

  rule('.row', {
    display: 'flex',
    gap: '8px',
    'flex-wrap': 'wrap',
    'align-items': 'center',
    'margin-bottom': '10px',
  }),

  rule('.grid', {
    display: 'grid',
    'grid-template-columns': 'minmax(0, 2fr) minmax(280px, 1fr)',
    gap: '14px',
  }),

  atRule('media', '(max-width: 900px)', [
    rule('.grid', {
      'grid-template-columns': '1fr',
    }),
  ]),

  rule('.card', {
    background: 'var(--card)',
    border: '1px solid var(--line)',
    'border-radius': '12px',
    padding: '14px',
  }),

  rule('.player', {
    position: 'relative',
    width: '100%',
    'aspect-ratio': '9/16',
    'max-height': '80vh',
    background: '#000',
    'border-radius': '12px',
    overflow: 'hidden',
    border: '1px solid var(--line)',
  }),

  rule('.player iframe', {
    position: 'absolute',
    inset: '0',
    width: '100%',
    height: '100%',
    border: '0',
  }),

  rule('.ph', {
    position: 'absolute',
    inset: '0',
    display: 'flex',
    'flex-direction': 'column',
    gap: '10px',
    'align-items': 'center',
    'justify-content': 'center',
    color: 'var(--muted)',
    'text-align': 'center',
    padding: '26px',
  }),

  rule('h2', {
    'font-size': '11.5px',
    'text-transform': 'uppercase',
    'letter-spacing': '.05em',
    color: 'var(--muted)',
    margin: '0 0 8px',
    'font-weight': '650',
  }),

  rule('.meta', {
    color: 'var(--muted)',
    'font-size': '13px',
  }),

  rule('.strong', {
    color: 'var(--text)',
    'font-weight': '600',
  }),

  rule('.stream', {
    display: 'flex',
    gap: '10px',
    padding: '6px 0',
    'border-bottom': '1px solid var(--line)',
    'font-size': '13px',
  }),

  rule('.stream:last-child', {
    'border-bottom': '0',
  }),

  rule('.stream .when', {
    color: 'var(--muted)',
    'white-space': 'nowrap',
    'font-variant-numeric': 'tabular-nums',
  }),

  rule('.stream .t', {
    flex: '1',
    'min-width': '0',
    overflow: 'hidden',
    'text-overflow': 'ellipsis',
    'white-space': 'nowrap',
  }),

  rule('.stream.now', {
    color: 'var(--tt)',
    'font-weight': '650',
  }),

  rule('.hint', {
    'font-size': '12.5px',
    color: 'var(--muted)',
    'line-height': '1.45',
    'margin-top': '10px',
  }),

  rule('a', {
    color: 'var(--tt)',
  }),

  rule('a:hover', {
    'text-decoration': 'underline',
  }),

  rule('code', {
    background: 'rgba(127, 127, 127, .15)',
    padding: '1px 5px',
    'border-radius': '4px',
    'font-size': '12.5px',
    'font-family': 'ui-monospace, SFMono-Regular, Menlo, monospace',
  }),
];

/* ------------------------------------------------------------------ */
/* Ausgabe                                                            */
/* ------------------------------------------------------------------ */

const css = serialize(document) + '\n';

const target = process.argv[2] ?? 'TikTok-Live-Viewer.css';

if (target === '-') {
  process.stdout.write(css);
} else {
  const resolved = path.resolve(target);
  fs.mkdirSync(path.dirname(resolved), { recursive: true });
  fs.writeFileSync(resolved, css, 'utf8');
  process.stdout.write(
    `CSS geschrieben: ${resolved} (${Buffer.byteLength(css, 'utf8')} Bytes)\n`
  );
}
