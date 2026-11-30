#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "0d7374af8dc040e67d606d5189a6afa324fb93091e5ba6f8b5dd9c3e8b817118", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "javascript"}
// 3d_5ebda0.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_5ebda0.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
    const styles = {
        root: {
            bg: '#fbfaf7',
            panel: '#fff',
            line: '#e6e3dc',
            text: '#16191d',
            muted: '#5f6773',
            ac: '#6d5bd0',
            buehne: '#0e1420',
            'buehne-line': '#1d2739'
        },
        darkRoot: {
            bg: '#0f1115',
            panel: '#171a21',
            line: '#262b36',
            text: '#f2f4f8',
            muted: '#9aa3b2'
        }
    };

    const cssRules = [
        {
            selector: ':root',
            props: {
                '--bg': styles.root.bg,
                '--panel': styles.root.panel,
                '--line': styles.root.line,
                '--text': styles.root.text,
                '--muted': styles.root.muted,
                '--ac': styles.root.ac,
                '--buehne': styles.root.buehne,
                '--buehne-line': styles.root['buehne-line'],
                'color-scheme': 'light'
            }
        },
        {
            selector: '@media (prefers-color-scheme: dark)',
            nested: [
                {
                    selector: ':root',
                    props: {
                        '--bg': styles.darkRoot.bg,
                        '--panel': styles.darkRoot.panel,
                        '--line': styles.darkRoot.line,
                        '--text': styles.darkRoot.text,
                        '--muted': styles.darkRoot.muted,
                        'color-scheme': 'dark'
                    }
                }
            ]
        },
        {
            selector: '*',
            props: {
                'box-sizing': 'border-box'
            }
        },
        {
            selector: 'body',
            props: {
                margin: '0',
                background: 'var(--bg)',
                color: 'var(--text)',
                font: '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
            }
        },
        {
            selector: '.wrap',
            props: {
                'max-width': '1240px',
                margin: '0 auto',
                padding: '34px 22px 60px'
            }
        },
        {
            selector: '.technik',
            props: {
                'font-size': '12px',
                'font-weight': '700',
                'letter-spacing': '.1em',
                'text-transform': 'uppercase',
                color: 'var(--ac)',
                margin: '0 0 10px'
            }
        },
        {
            selector: 'h1',
            props: {
                'font-size': 'clamp(30px,5vw,52px)',
                'line-height': '1.05',
                margin: '0 0 14px',
                'letter-spacing': '-.03em'
            }
        },
        {
            selector: '.lede',
            props: {
                'font-size': '16.5px',
                color: 'var(--muted)',
                'max-width': '62ch',
                margin: '0 0 26px'
            }
        },
        {
            selector: '.raster',
            props: {
                display: 'grid',
                'grid-template-columns': 'minmax(0,1fr) 288px',
                gap: '18px',
                'align-items': 'start'
            }
        },
        {
            selector: '@media (max-width:880px)',
            nested: [
                {
                    selector: '.raster',
                    props: {
                        'grid-template-columns': '1fr'
                    }
                }
            ]
        },
        {
            selector: '.buehne',
            props: {
                position: 'relative',
                background: 'var(--buehne)',
                'border-radius': '14px',
                overflow: 'hidden',
                'min-height': '520px',
                'aspect-ratio': '16/11'
            }
        },
        {
            selector: '.buehne canvas',
            props: {
                display: 'block',
                width: '100%',
                height: '100%'
            }
        },
        {
            selector: '.knoepfe',
            props: {
                position: 'absolute',
                top: '14px',
                right: '14px',
                display: 'flex',
                gap: '8px',
                'z-index': '2'
            }
        },
        {
            selector: 'button',
            props: {
                font: 'inherit',
                'font-size': '14px',
                'font-weight': '650',
                padding: '9px 14px',
                'border-radius': '9px',
                border: '1px solid var(--line)',
                background: 'var(--panel)',
                color: 'var(--text)',
                cursor: 'pointer'
            }
        },
        {
            selector: 'button:hover',
            props: {
                'border-color': 'var(--ac)'
            }
        },
        {
            selector: 'button[aria-pressed="true"]',
            props: {
                background: 'var(--ac)',
                'border-color': 'var(--ac)',
                color: '#fff'
            }
        },
        {
            selector: '.karte',
            props: {
                background: 'var(--panel)',
                border: '1px solid var(--line)',
                'border-radius': '14px',
                padding: '20px'
            }
        },
        {
            selector: '.karte h2',
            props: {
                'font-size': '11px',
                'font-weight': '700',
                'letter-spacing': '.09em',
                'text-transform': 'uppercase',
                color: 'var(--muted)',
                margin: '0 0 12px'
            }
        },
        {
            selector: '.karte h3',
            props: {
                'font-size': '23px',
                margin: '0 0 4px',
                'letter-spacing': '-.02em'
            }
        },
        {
            selector: '.karte .sub',
            props: {
                color: 'var(--muted)',
                margin: '0 0 18px',
                'font-size': '14.5px'
            }
        },
        {
            selector: '.feld',
            props: {
                'border-top': '1px solid var(--line)',
                padding: '12px 0 0',
                margin: '0 0 12px'
            }
        },
        {
            selector: '.feld dt',
            props: {
                'font-size': '11px',
                'font-weight': '700',
                'letter-spacing': '.08em',
                'text-transform': 'uppercase',
                color: 'var(--muted)',
                margin: '0 0 3px'
            }
        },
        {
            selector: '.feld dd',
            props: {
                margin: '0',
                'font-weight': '650'
            }
        },
        {
            selector: '.blaettern',
            props: {
                display: 'flex',
                gap: '8px',
                'margin-top': '16px'
            }
        },
        {
            selector: '.blaettern button',
            props: {
                flex: '1',
                'text-align': 'center',
                'line-height': '1.25',
                padding: '11px 8px'
            }
        },
        {
            selector: '.legende',
            props: {
                display: 'flex',
                gap: '22px',
                'flex-wrap': 'wrap',
                margin: '16px 0 0',
                'font-size': '13.5px',
                color: 'var(--muted)'
            }
        },
        {
            selector: '.legende span',
            props: {
                display: 'inline-flex',
                'align-items': 'center',
                gap: '9px'
            }
        },
        {
            selector: '.strich',
            props: {
                width: '30px',
                height: '0',
                'border-top-width': '3px',
                'border-top-style': 'solid',
                display: 'inline-block'
            }
        },
        {
            selector: '.fuss',
            props: {
                margin: '14px 0 0',
                'font-size': '13px',
                color: 'var(--muted)',
                'max-width': '80ch'
            }
        },
        {
            selector: '.fehler',
            props: {
                padding: '40px',
                'text-align': 'center',
                color: 'var(--muted)'
            }
        },
        {
            selector: 'a',
            props: {
                color: 'var(--ac)'
            }
        }
    ];

    function formatProps(props) {
        return Object.entries(props)
            .map(([key, value]) => `  ${key}:${value};`)
            .join('\n');
    }

    function generateRule(rule) {
        if (rule.nested) {
            const nestedRules = rule.nested.map(nested => 
                `${nested.selector}{\n${formatProps(nested.props)}\n}`
            ).join('\n');
            return `${rule.selector}{\n${nestedRules}\n}`;
        }
        return `${rule.selector}{\n${formatProps(rule.props)}\n}`;
    }

    const cssContent = cssRules.map(generateRule).join('\n\n');
    
    return `/* abstraction-provenance: {"artifact_sha256": "b3690f4550f653ea3353aa8abe80e84390f2317f17e4c79709bb6f130450ae5f", "source_sha256": "5ebda0c91861b9d8d2ae99f5398be5d1575d3455820afa453f98b6f6cb14312f", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@Program-Derivation:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

${cssContent}`;
}

function writeCSSFile(filename) {
    const css = generateCSS();
    fs.writeFileSync(path.resolve(filename), css, 'utf8');
    console.log(`CSS file written to ${filename}`);
}

if (require.main === module) {
    const filename = process.argv[2];
    if (!filename) {
        console.error('Usage: node script.js <output-file>');
        process.exit(1);
    }
    writeCSSFile(filename);
}

module.exports = { generateCSS, writeCSSFile };
