#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "f084e42031092c1e0defbc44b3c571752b289d8eb40b64f04e92ee9a29c60bc7", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "javascript"}
// status-overview-panel.css — portiert nach javascript
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

const fs = require('node:fs');

const rule = (selector, declarations) => ({ selector, declarations });

const rules = [
  rule('.overview-row', [
    ['display', 'grid'],
    ['grid-template-columns', '24px minmax(0,1fr) 11px 22px auto'],
    ['gap', '7px'],
    ['align-items', 'center'],
    ['margin', '6px 0'],
  ]),
  rule('.overview-row input', [
    ['min-width', '0'],
    ['width', '100%'],
  ]),
  rule('.overview-state', [
    ['width', '11px'],
    ['height', '11px'],
    ['border-radius', '50%'],
    ['background', '#888'],
  ]),
  rule('.overview-state.online', [
    ['background', 'var(--good)'],
    ['box-shadow', '0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)'],
  ]),
  rule('.overview-state.offline', [
    ['background', 'var(--bad)'],
    ['box-shadow', '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)'],
  ]),
  rule('.overview-state.checking', [
    ['background', 'var(--warn)'],
  ]),
  rule('.overview-state.error', [
    ['background', '#e6c200'],
  ]),
  rule('.overview-count', [
    ['font-size', '11px'],
    ['text-align', 'center'],
    ['font-variant-numeric', 'tabular-nums'],
  ]),
  rule('.overview-actions', [
    ['display', 'grid'],
    ['grid-template-columns', '44px repeat(2,minmax(0,1fr))'],
    ['gap', '6px'],
    ['align-items', 'stretch'],
  ]),
  rule('.overview-actions button', [
    ['min-width', '0'],
    ['padding', '8px 2px'],
    ['font-size', '11px'],
    ['white-space', 'nowrap'],
  ]),
  null,
  rule('#overview-rows', [
    ['display', 'flex'],
    ['flex-direction', 'column'],
  ]),
  rule('.monitor-settings > label:not(.option-row)', [
    ['display', 'block'],
    ['margin', '12px 0'],
  ]),
  rule('.monitor-settings .option-row input', [
    ['appearance', 'auto'],
    ['width', '13px'],
    ['height', '13px'],
    ['min-width', '13px'],
    ['background', 'none'],
  ]),
  rule('.overview-link', [
    ['padding', '8px 0'],
    ['border-bottom', '1px solid #bbb'],
    ['overflow-wrap', 'anywhere'],
  ]),
  rule('.overview-link p', [
    ['margin', '4px 0'],
  ]),
  null,
  rule('.overview-row .overview-retry', [
    ['width', '24px'],
    ['min-width', '24px'],
    ['height', '26px'],
    ['min-height', '26px'],
    ['padding', '0'],
    ['background-image', 'var(--icon-reset)'],
    ['background-size', '20px'],
    ['background-position', 'center'],
    ['background-repeat', 'no-repeat'],
  ]),
  null,
  rule('.top-setting input', [
    ['appearance', 'auto'],
    ['-webkit-appearance', 'checkbox'],
    ['width', '13px'],
    ['height', '13px'],
    ['min-width', '13px'],
    ['background', 'none'],
  ]),
  null,
  rule('.overview-visually-hidden', [
    ['position', 'absolute'],
    ['width', '1px'],
    ['height', '1px'],
    ['padding', '0'],
    ['margin', '-1px'],
    ['overflow', 'hidden'],
    ['clip', 'rect(0,0,0,0)'],
    ['white-space', 'nowrap'],
    ['border', '0'],
  ]),
  rule('.overview-row[hidden]', [
    ['display', 'none'],
  ]),
];

const renderRule = (entry) => {
  if (!entry) return '';
  const declarations = entry.declarations
    .map(([property, value]) => `${property}:${value};`)
    .join(' ');
  return `${entry.selector} { ${declarations} }`;
};

const css = rules.map(renderRule).join('\n') + '\n';

const outputPath = process.argv[2];
if (!outputPath) {
  console.error('Usage: status-overview-panel.js <output-file>');
  process.exit(1);
}

fs.writeFileSync(outputPath, css, 'utf8');
