#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "b2fae82f143ad7bbdc45c434f1378c3e2e00db50c6e68898909714647ddb32e6", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "javascript"}
// 3d_b9a6d1.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
    const styles = {
        root: {
            '--bg': '#fbfaf7',
            '--panel': '#fff',
            '--line': '#e6e3dc',
            '--text': '#16191d',
            '--muted': '#5f6773',
            '--ac': '#f5654a',
            '--buehne': '#0e1420',
            '--buehne-line': '#1d2739',
            'color-scheme': 'light'
        },
        darkRoot: {
            '--bg': '#0f1115',
            '--panel': '#171a21',
            '--line': '#262b36',
            '--text': '#f2f4f8',
            '--muted': '#9aa3b2',
            'color-scheme': 'dark'
        }
    };

    let css = '';

    // Add comments
    css += `/* abstraction-provenance: {"artifact_sha256": "44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a", "source_sha256": "b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3", "target_language": "css"} */\n`;
    css += `/* 3d.html — portiert nach css */\n`;
    css += `/* Quelle: html, Projects@clawhub:public/3d.html */\n`;
    css += `/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n`;

    // Root variables
    css += `:root {\n`;
    for (const [key, value] of Object.entries(styles.root)) {
        css += `  ${key}: ${value};\n`;
    }
    css += `}\n\n`;

    // Dark mode media query
    css += `@media (prefers-color-scheme: dark) {\n`;
    css += `  :root {\n`;
    for (const [key, value] of Object.entries(styles.darkRoot)) {
        css += `    ${key}: ${value};\n`;
    }
    css += `  }\n`;
    css += `}\n\n`;

    // Universal selector
    css += `* {\n`;
    css += `  box-sizing: border-box;\n`;
    css += `}\n\n`;

    // Body styles
    css += `body {\n`;
    css += `  margin: 0;\n`;
    css += `  background: var(--bg);\n`;
    css += `  color: var(--text);\n`;
    css += `  font: 15px/1.55 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;\n`;
    css += `}\n\n`;

    // Wrap class
    css += `.wrap {\n`;
    css += `  max-width: 1240px;\n`;
    css += `  margin: 0 auto;\n`;
    css += `  padding: 34px 22px 60px;\n`;
    css += `}\n\n`;

    // Technik class
    css += `.technik {\n`;
    css += `  font-size: 12px;\n`;
    css += `  font-weight: 700;\n`;
    css += `  letter-spacing: .1em;\n`;
    css += `  text-transform: uppercase;\n`;
    css += `  color: var(--ac);\n`;
    css += `  margin: 0 0 10px;\n`;
    css += `}\n\n`;

    // H1 styles
    css += `h1 {\n`;
    css += `  font-size: clamp(30px, 5vw, 52px);\n`;
    css += `  line-height: 1.05;\n`;
    css += `  margin: 0 0 14px;\n`;
    css += `  letter-spacing: -.03em;\n`;
    css += `}\n\n`;

    // Lede class
    css += `.lede {\n`;
    css += `  font-size: 16.5px;\n`;
    css += `  color: var(--muted);\n`;
    css += `  max-width: 62ch;\n`;
    css += `  margin: 0 0 26px;\n`;
    css += `}\n\n`;

    // Raster grid
    css += `.raster {\n`;
    css += `  display: grid;\n`;
    css += `  grid-template-columns: minmax(0, 1fr) 288px;\n`;
    css += `  gap: 18px;\n`;
    css += `  align-items: start;\n`;
    css += `}\n\n`;

    // Media query for raster
    css += `@media (max-width: 880px) {\n`;
    css += `  .raster {\n`;
    css += `    grid-template-columns: 1fr;\n`;
    css += `  }\n`;
    css += `}\n\n`;

    // Buehne styles
    css += `.buehne {\n`;
    css += `  position: relative;\n`;
    css += `  background: var(--buehne);\n`;
    css += `  border-radius: 14px;\n`;
    css += `  overflow: hidden;\n`;
    css += `  min-height: 520px;\n`;
    css += `  aspect-ratio: 16/11;\n`;
    css += `}\n\n`;

    // Canvas styles
    css += `.buehne canvas {\n`;
    css += `  display: block;\n`;
    css += `  width: 100%;\n`;
    css += `  height: 100%;\n`;
    css += `}\n\n`;

    // Knoepfe styles
    css += `.knoepfe {\n`;
    css += `  position: absolute;\n`;
    css += `  top: 14px;\n`;
    css += `  right: 14px;\n`;
    css += `  display: flex;\n`;
    css += `  gap: 8px;\n`;
    css += `  z-index: 2;\n`;
    css += `}\n\n`;

    // Button styles
    css += `button {\n`;
    css += `  font: inherit;\n`;
    css += `  font-size: 14px;\n`;
    css += `  font-weight: 650;\n`;
    css += `  padding: 9px 14px;\n`;
    css += `  border-radius: 9px;\n`;
    css += `  border: 1px solid var(--line);\n`;
    css += `  background: var(--panel);\n`;
    css += `  color: var(--text);\n`;
    css += `  cursor: pointer;\n`;
    css += `}\n\n`;

    css += `button:hover {\n`;
    css += `  border-color: var(--ac);\n`;
    css += `}\n\n`;

    css += `button[aria-pressed="true"] {\n`;
    css += `  background: var(--ac);\n`;
    css += `  border-color: var(--ac);\n`;
    css += `  color: #fff;\n`;
    css += `}\n\n`;

    // Karte styles
    css += `.karte {\n`;
    css += `  background: var(--panel);\n`;
    css += `  border: 1px solid var(--line);\n`;
    css += `  border-radius: 14px;\n`;
    css += `  padding: 20px;\n`;
    css += `}\n\n`;

    css += `.karte h2 {\n`;
    css += `  font-size: 11px;\n`;
    css += `  font-weight: 700;\n`;
    css += `  letter-spacing: .09em;\n`;
    css += `  text-transform: uppercase;\n`;
    css += `  color: var(--muted);\n`;
    css += `  margin: 0 0 12px;\n`;
    css += `}\n\n`;

    css += `.karte h3 {\n`;
    css += `  font-size: 23px;\n`;
    css += `  margin: 0 0 4px;\n`;
    css += `  letter-spacing: -.02em;\n`;
    css += `}\n\n`;

    css += `.karte .sub {\n`;
    css += `  color: var(--muted);\n`;
    css += `  margin: 0 0 18px;\n`;
    css += `  font-size: 14.5px;\n`;
    css += `}\n\n`;

    // Feld styles
    css += `.feld {\n`;
    css += `  border-top: 1px solid var(--line);\n`;
    css += `  padding: 12px 0 0;\n`;
    css += `  margin: 0 0 12px;\n`;
    css += `}\n\n`;

    css += `.feld dt {\n`;
    css += `  font-size: 11px;\n`;
    css += `  font-weight: 700;\n`;
    css += `  letter-spacing: .08em;\n`;
    css += `  text-transform: uppercase;\n`;
    css += `  color: var(--muted);\n`;
    css += `  margin: 0 0 3px;\n`;
    css += `}\n\n`;

    css += `.feld dd {\n`;
    css += `  margin: 0;\n`;
    css += `  font-weight: 650;\n`;
    css += `}\n\n`;

    // Blaettern styles
    css += `.blaettern {\n`;
    css += `  display: flex;\n`;
    css += `  gap: 8px;\n`;
    css += `  margin-top: 16px;\n`;
    css += `}\n\n`;

    css += `.blaettern button {\n`;
    css += `  flex: 1;\n`;
    css += `  text-align: center;\n`;
    css += `  line-height: 1.25;\n`;
    css += `  padding: 11px 8px;\n`;
    css += `}\n\n`;

    // Legende styles
    css += `.legende {\n`;
    css += `  display: flex;\n`;
    css += `  gap: 22px;\n`;
    css += `  flex-wrap: wrap;\n`;
    css += `  margin: 16px 0 0;\n`;
    css += `  font-size: 13.5px;\n`;
    css += `  color: var(--muted);\n`;
    css += `}\n\n`;

    css += `.legende span {\n`;
    css += `  display: inline-flex;\n`;
    css += `  align-items: center;\n`;
    css += `  gap: 9px;\n`;
    css += `}\n\n`;

    // Strich styles
    css += `.strich {\n`;
    css += `  width: 30px;\n`;
    css += `  height: 0;\n`;
    css += `  border-top-width: 3px;\n`;
    css += `  border-top-style: solid;\n`;
    css += `  display: inline-block;\n`;
    css += `}\n\n`;

    // Fuss styles
    css += `.fuss {\n`;
    css += `  margin: 14px 0 0;\n`;
    css += `  font-size: 13px;\n`;
    css += `  color: var(--muted);\n`;
    css += `  max-width: 80ch;\n`;
    css += `}\n\n`;

    // Fehler styles
    css += `.fehler {\n`;
    css += `  padding: 40px;\n`;
    css += `  text-align: center;\n`;
    css += `  color: var(--muted);\n`;
    css += `}\n\n`;

    // Link styles
    css += `a {\n`;
    css += `  color: var(--ac);\n`;
    css += `}\n`;

    return css;
}

// Main execution
if (require.main === module) {
    const args = process.argv.slice(2);
    
    if (args.length !== 1) {
        console.error('Usage: node script.js <output-file>');
        process.exit(1);
    }
    
    const outputFile = path.resolve(args[0]);
    const cssContent = generateCSS();
    
    try {
        fs.writeFileSync(outputFile, cssContent);
        console.log(`CSS file generated successfully: ${outputFile}`);
    } catch (error) {
        console.error(`Error writing file: ${error.message}`);
        process.exit(1);
    }
}
