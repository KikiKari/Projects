#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "6febcba327f911fe8e61312e9ea09221f1aa6d4375f6d95f676114d132701296", "source_sha256": "6a75c99c60db4154a2a0f765da8126d4f34bba61eb74e6beb379994d505544fd", "target_language": "javascript"}
// 3d_44b946.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_44b946.css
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
            '--ac': '#0f766e',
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

    function buildRule(selector, properties) {
        const propStrings = Object.entries(properties).map(([prop, value]) => `  ${prop}:${value}`);
        return `${selector}{\n${propStrings.join(';')}\n}`;
    }

    const cssParts = [];

    // Add comments
    cssParts.push('/* abstraction-provenance: {"artifact_sha256": "1f978e8c21c98d37fe72bb3120cfa483a0ba69f101e4593c56df63ddf36cdebf", "source_sha256": "44b94693f002cdbf68dac4e3bb32cff2600b7ff9320fbd036ebc07aa0df7f30a", "target_language": "css"} */');
    cssParts.push('/* 3d.html — portiert nach css */');
    cssParts.push('/* Quelle: html, Projects@Vision-Check:public/3d.html */');
    cssParts.push('/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */');

    // Build root rules
    cssParts.push(buildRule(':root', styles[':root']));

    // Build media query for dark mode
    cssParts.push('@media (prefers-color-scheme: dark){');
    cssParts.push('  ' + buildRule(':root', styles['@media (prefers-color-scheme: dark)'][':root']).replace(/\n/g, '\n  '));
    cssParts.push('}');

    // Build universal selector
    cssParts.push(buildRule('*', styles['*']));

    // Build body rule
    cssParts.push(buildRule('body', styles['body']));

    // Build other standard rules
    const standardSelectors = ['.wrap', '.technik', 'h1', '.lede', '.raster'];
    standardSelectors.forEach(selector => {
        cssParts.push(buildRule(selector, styles[selector]));
    });

    // Build media query for responsive grid
    cssParts.push('@media (max-width:880px){');
    cssParts.push('  ' + buildRule('.raster', styles['@media (max-width:880px)']['.raster']).replace(/\n/g, '\n  '));
    cssParts.push('}');

    // Build remaining rules
    const remainingSelectors = ['.buehne', '.buehne canvas', '.knoepfe', 'button', 'button:hover', 'button[aria-pressed="true"]', 
                                '.karte', '.karte h2', '.karte h3', '.karte .sub', '.feld', '.feld dt', '.feld dd', 
                                '.blaettern', '.blaettern button', '.legende', '.legende span', '.strich', 
                                '.fuss', '.fehler', 'a'];
    remainingSelectors.forEach(selector => {
        cssParts.push(buildRule(selector, styles[selector]));
    });

    return cssParts.join('\n\n') + '\n';
}

// Main execution
if (require.main === module) {
    const outputFile = process.argv[2];
    if (!outputFile) {
        console.error('Usage: node script.js <output-file>');
        process.exit(1);
    }

    const cssContent = generateCSS();
    fs.writeFileSync(outputFile, cssContent);
    console.log(`CSS file generated: ${outputFile}`);
}

module.exports = { generateCSS };
