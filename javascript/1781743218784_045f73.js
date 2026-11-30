#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "9c0bd9d61a1cf840ca5e56073be6e8c548a5e150db3ccdac889655470720eb7c", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "javascript"}
// 1781743218784.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/1781743218784.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
  const styles = {
    root: {
      'color-scheme': 'light',
      '--ink': '#1b1c1f',
      '--muted': '#6c6e75',
      '--faint': '#9a9ca3',
      '--card': '#fff',
      '--line': '#e9eaee',
      '--accent': '#5b5bd6',
      '--accent2': '#7c5cff',
      '--ok': '#22a06b',
      '--err': '#e0533d',
      '--radius': '16px',
      '--shadow': '0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06)'
    },
    '*': {
      'box-sizing': 'border-box'
    },
    body: {
      margin: '0',
      'font-family': '-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif',
      color: 'var(--ink)',
      'min-height': '100vh',
      background: 'radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%)',
      'background-attachment': 'fixed'
    },
    '.wrap': {
      'max-width': '820px',
      margin: '0 auto',
      padding: '24px 18px 70px'
    },
    '.brand': {
      display: 'flex',
      'align-items': 'center',
      gap: '12px',
      'margin-bottom': '4px'
    },
    '.mark': {
      width: '32px',
      height: '32px',
      'border-radius': '9px',
      background: 'linear-gradient(135deg,var(--accent),var(--accent2))',
      'box-shadow': '0 4px 12px rgba(91,91,214,.35)',
      position: 'relative',
      'flex': '0 0 auto'
    },
    '.mark:after': {
      content: '""',
      position: 'absolute',
      inset: '8px',
      'border-radius': '4px',
      border: '2px solid rgba(255,255,255,.92)'
    },
    h1: {
      'font-size': '21px',
      margin: '0',
      'font-weight': '700'
    },
    '.sub': {
      color: 'var(--muted)',
      'font-size': '13px',
      margin: '2px 0 16px'
    },
    '.card': {
      background: 'var(--card)',
      border: '1px solid var(--line)',
      'border-radius': 'var(--radius)',
      'box-shadow': 'var(--shadow)',
      padding: '16px',
      'margin-bottom': '14px'
    },
    '.card h2': {
      'font-size': '14px',
      margin: '0 0 10px'
    },
    'label.lab': {
      display: 'block',
      'font-size': '12px',
      'font-weight': '600',
      color: 'var(--muted)',
      margin: '8px 0 3px'
    },
    'input, textarea': {
      width: '100%',
      'font-size': '13px',
      padding: '8px 10px',
      border: '1px solid var(--line)',
      'border-radius': '9px',
      'font-family': 'ui-monospace,Menlo,Consolas,monospace',
      background: '#fff'
    },
    textarea: {
      'min-height': '90px',
      'white-space': 'pre',
      overflow: 'auto'
    },
    '.row': {
      display: 'flex',
      gap: '8px',
      'flex-wrap': 'wrap',
      'align-items': 'center'
    },
    '.btn': {
      'font-size': '13px',
      'font-weight': '600',
      padding: '8px 14px',
      border: '1px solid var(--line)',
      'border-radius': '10px',
      background: '#fff',
      cursor: 'pointer',
      'box-shadow': 'var(--shadow)',
      transition: 'transform .1s'
    },
    '.btn:hover': {
      transform: 'translateY(-1px)'
    },
    '.btn.primary': {
      background: 'linear-gradient(135deg,var(--accent),var(--accent2))',
      color: '#fff',
      'border-color': 'transparent'
    },
    '.btn.sm': {
      padding: '5px 9px',
      'font-size': '12px'
    },
    '.msg': {
      'font-size': '12px',
      'margin-left': '6px'
    },
    '.msg.ok': {
      color: 'var(--ok)'
    },
    '.msg.err': {
      color: 'var(--err)'
    },
    '.prov': {
      border: '1px solid var(--line)',
      'border-radius': '12px',
      padding: '10px 12px',
      'margin-bottom': '10px'
    },
    '.prov h3': {
      margin: '0 0 6px',
      'font-size': '13.5px',
      display: 'flex',
      'align-items': 'center',
      gap: '8px'
    },
    '.kv': {
      display: 'grid',
      'grid-template-columns': '180px 1fr auto',
      gap: '6px',
      margin: '4px 0',
      'align-items': 'center'
    },
    '.kv input': {
      'font-size': '12px',
      padding: '5px 7px'
    },
    '.kv .k': {
      color: 'var(--muted)',
      'font-weight': '600'
    },
    '.muted': {
      color: 'var(--faint)',
      'font-size': '13px'
    },
    '.hide': {
      display: 'none'
    },
    '.foot': {
      color: 'var(--faint)',
      'font-size': '11.5px',
      'text-align': 'center',
      'margin-top': '18px',
      'line-height': '1.5'
    },
    a: {
      color: 'var(--accent)'
    }
  };

  let css = '';

  // Add comments
  css += `/* abstraction-provenance: {"artifact_sha256": "0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64", "source_sha256": "2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641", "target_language": "css"} */\n`;
  css += `/* 1781743218784.html — portiert nach css */\n`;
  css += `/* Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html */\n`;
  css += `/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n`;

  // Add root variables
  css += ':root {\n';
  for (const [prop, value] of Object.entries(styles.root)) {
    css += `  ${prop}: ${value};\n`;
  }
  css += '}\n\n';

  // Add all other rules
  for (const [selector, rules] of Object.entries(styles)) {
    if (selector === 'root') continue;
    
    css += `${selector} {\n`;
    for (const [prop, value] of Object.entries(rules)) {
      css += `  ${prop}: ${value};\n`;
    }
    css += '}\n\n';
  }

  return css.trim();
}

function main() {
  const args = process.argv.slice(2);
  
  if (args.length !== 1) {
    console.error('Verwendung: node script.js <ausgabedatei>');
    process.exit(1);
  }
  
  const outputPath = path.resolve(args[0]);
  const cssContent = generateCSS();
  
  try {
    fs.writeFileSync(outputPath, cssContent, 'utf8');
    console.log(`CSS erfolgreich generiert und gespeichert unter: ${outputPath}`);
  } catch (error) {
    console.error('Fehler beim Schreiben der Datei:', error.message);
    process.exit(1);
  }
}

main();
