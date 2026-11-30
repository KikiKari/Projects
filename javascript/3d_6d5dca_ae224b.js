#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "2fbeaec799847d883a3f3978bf6591150182ad6d9afd38777e5c5d21c7e3c003", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "javascript"}
// 3d_6d5dca.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_6d5dca.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
  const styles = {
    ':root': {
      '--bg': '#fbfaf7',
      '--panel': '#fff',
      '--line': '#e6e3dc',
      '--text': '#16191d',
      '--muted': '#5f6773',
      '--ac': '#fe2c55',
      '--buehne': '#0e1420',
      '--buehne-line': '#1d2739',
      'color-scheme': 'light'
    },
    '@media (prefers-color-scheme: dark)': {
      ':root': {
        '--bg': '#0f1115',
        '--panel': '#171a21',
        '--line': '#262b36',
        '--text': '#f2f4f8',
        '--muted': '#9aa3b2',
        'color-scheme': 'dark'
      }
    },
    '*': {
      'box-sizing': 'border-box'
    },
    'body': {
      'margin': '0',
      'background': 'var(--bg)',
      'color': 'var(--text)',
      'font': '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
    },
    '.wrap': {
      'max-width': '1240px',
      'margin': '0 auto',
      'padding': '34px 22px 60px'
    },
    '.technik': {
      'font-size': '12px',
      'font-weight': '700',
      'letter-spacing': '.1em',
      'text-transform': 'uppercase',
      'color': 'var(--ac)',
      'margin': '0 0 10px'
    },
    'h1': {
      'font-size': 'clamp(30px,5vw,52px)',
      'line-height': '1.05',
      'margin': '0 0 14px',
      'letter-spacing': '-.03em'
    },
    '.lede': {
      'font-size': '16.5px',
      'color': 'var(--muted)',
      'max-width': '62ch',
      'margin': '0 0 26px'
    },
    '.raster': {
      'display': 'grid',
      'grid-template-columns': 'minmax(0,1fr) 288px',
      'gap': '18px',
      'align-items': 'start'
    },
    '@media (max-width:880px)': {
      '.raster': {
        'grid-template-columns': '1fr'
      }
    },
    '.buehne': {
      'position': 'relative',
      'background': 'var(--buehne)',
      'border-radius': '14px',
      'overflow': 'hidden',
      'min-height': '520px',
      'aspect-ratio': '16/11'
    },
    '.buehne canvas': {
      'display': 'block',
      'width': '100%',
      'height': '100%'
    },
    '.knoepfe': {
      'position': 'absolute',
      'top': '14px',
      'right': '14px',
      'display': 'flex',
      'gap': '8px',
      'z-index': '2'
    },
    'button': {
      'font': 'inherit',
      'font-size': '14px',
      'font-weight': '650',
      'padding': '9px 14px',
      'border-radius': '9px',
      'border': '1px solid var(--line)',
      'background': 'var(--panel)',
      'color': 'var(--text)',
      'cursor': 'pointer'
    },
    'button:hover': {
      'border-color': 'var(--ac)'
    },
    'button[aria-pressed="true"]': {
      'background': 'var(--ac)',
      'border-color': 'var(--ac)',
      'color': '#fff'
    },
    '.karte': {
      'background': 'var(--panel)',
      'border': '1px solid var(--line)',
      'border-radius': '14px',
      'padding': '20px'
    },
    '.karte h2': {
      'font-size': '11px',
      'font-weight': '700',
      'letter-spacing': '.09em',
      'text-transform': 'uppercase',
      'color': 'var(--muted)',
      'margin': '0 0 12px'
    },
    '.karte h3': {
      'font-size': '23px',
      'margin': '0 0 4px',
      'letter-spacing': '-.02em'
    },
    '.karte .sub': {
      'color': 'var(--muted)',
      'margin': '0 0 18px',
      'font-size': '14.5px'
    },
    '.feld': {
      'border-top': '1px solid var(--line)',
      'padding': '12px 0 0',
      'margin': '0 0 12px'
    },
    '.feld dt': {
      'font-size': '11px',
      'font-weight': '700',
      'letter-spacing': '.08em',
      'text-transform': 'uppercase',
      'color': 'var(--muted)',
      'margin': '0 0 3px'
    },
    '.feld dd': {
      'margin': '0',
      'font-weight': '650'
    },
    '.blaettern': {
      'display': 'flex',
      'gap': '8px',
      'margin-top': '16px'
    },
    '.blaettern button': {
      'flex': '1',
      'text-align': 'center',
      'line-height': '1.25',
      'padding': '11px 8px'
    },
    '.legende': {
      'display': 'flex',
      'gap': '22px',
      'flex-wrap': 'wrap',
      'margin': '16px 0 0',
      'font-size': '13.5px',
      'color': 'var(--muted)'
    },
    '.legende span': {
      'display': 'inline-flex',
      'align-items': 'center',
      'gap': '9px'
    },
    '.strich': {
      'width': '30px',
      'height': '0',
      'border-top-width': '3px',
      'border-top-style': 'solid',
      'display': 'inline-block'
    },
    '.fuss': {
      'margin': '14px 0 0',
      'font-size': '13px',
      'color': 'var(--muted)',
      'max-width': '80ch'
    },
    '.fehler': {
      'padding': '40px',
      'text-align': 'center',
      'color': 'var(--muted)'
    },
    'a': {
      'color': 'var(--ac)'
    }
  };

  let css = '';
  
  // Add comments
  css += '/* abstraction-provenance: {"artifact_sha256": "da39a715d79c9ef8e8bf88d895ad853db980151af716e068801201b4da801614", "source_sha256": "6d5dca1c8e19dae2ce42eb7176af64667ccb1401e8cd9c26f7687d201f7eeca8", "target_language": "css"} */\n';
  css += '/* 3d.html — portiert nach css */\n';
  css += '/* Quelle: html, Projects@TikTok-Live-Companion:public/3d.html */\n';
  css += '/* auch in: Projects@TikTok-Live-Companion-Android:public/3d.html */\n';
  css += '/* auch in: Projects@TikTok-Live-Companion-iOS:public/3d.html */\n';
  css += '/* auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:public/3d.html */\n';
  css += '/* auch in: 1 weiteren Fundstellen */\n';
  css += '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n';

  // Process regular rules
  for (const [selector, declarations] of Object.entries(styles)) {
    if (!selector.startsWith('@')) {
      css += `${selector}{\n`;
      for (const [property, value] of Object.entries(declarations)) {
        css += `  ${property}:${value};\n`;
      }
      css += '}\n';
    }
  }

  // Process media queries
  if (styles['@media (prefers-color-scheme: dark)']) {
    css += '@media (prefers-color-scheme: dark){\n';
    css += '  :root{';
    const darkVars = styles['@media (prefers-color-scheme: dark)'][':root'];
    for (const [property, value] of Object.entries(darkVars)) {
      css += ` ${property}: ${value};`;
    }
    css += ' }\n';
    css += '}\n';
  }

  if (styles['@media (max-width:880px)']) {
    css += '@media (max-width:880px){ ';
    css += '.raster{';
    const rasterRules = styles['@media (max-width:880px)']['.raster'];
    for (const [property, value] of Object.entries(rasterRules)) {
      css += `${property}:${value};`;
    }
    css += '} }\n';
  }

  return css;
}

function writeCSSFile(filename) {
  const css = generateCSS();
  fs.writeFileSync(filename, css, 'utf8');
}

if (require.main === module) {
  const filename = process.argv[2] || '3d_6d5dca.css';
  writeCSSFile(filename);
  console.log(`CSS file written to ${filename}`);
}

module.exports = { generateCSS, writeCSSFile };
