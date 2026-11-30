#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c0e63fa27f5a2691283e85cf66ac3dc826410acfeb0f29db900759d97631d21b", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "javascript"}
// tiktok-embed-viewer.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
    const styles = {
        ':root': {
            '--bg': '#0f1115',
            '--card': '#171a21',
            '--line': '#262b36',
            '--text': '#f2f4f8',
            '--muted': '#9aa3b2',
            '--accent': '#25f4ee',
            '--accent2': '#fe2c55',
            '--ok': '#22c55e',
            '--off': '#6b7280',
            'color-scheme': 'dark'
        },
        '@media (prefers-color-scheme: light)': {
            ':root': {
                '--bg': '#f6f7f9',
                '--card': '#fff',
                '--line': '#e3e6ea',
                '--text': '#16191d',
                '--muted': '#6b7280'
            }
        }
    };

    let css = `/* abstraction-provenance: {"artifact_sha256": "bfde9f0eb82297708981cc80ed4b76c79832035e1a0b424619cf99b89f43d7a3", "source_sha256": "acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3", "target_language": "css"} */
/* tiktok-embed-viewer.html — portiert nach css */
/* Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html */
/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */

`;

    // Root styles
    css += `:root {\n`;
    for (const [prop, value] of Object.entries(styles[':root'])) {
        css += `  ${prop}: ${value};\n`;
    }
    css += `}\n\n`;

    // Media query for light mode
    css += `@media (prefers-color-scheme: light) {\n`;
    css += `  :root {\n`;
    for (const [prop, value] of Object.entries(styles['@media (prefers-color-scheme: light)'][':root'])) {
        css += `    ${prop}: ${value};\n`;
    }
    css += `  }\n`;
    css += `}\n\n`;

    // Universal selector
    css += `* {\n  box-sizing: border-box;\n}\n\n`;

    // Body styles
    css += `body {\n`;
    css += `  margin: 0;\n`;
    css += `  background: var(--bg);\n`;
    css += `  color: var(--text);\n`;
    css += `  font: 15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;\n`;
    css += `}\n\n`;

    // Wrap class
    css += `.wrap {\n`;
    css += `  max-width: 1120px;\n`;
    css += `  margin: 0 auto;\n`;
    css += `  padding: 16px;\n`;
    css += `}\n\n`;

    // Header styles
    css += `header {\n`;
    css += `  display: flex;\n`;
    css += `  gap: 12px;\n`;
    css += `  align-items: center;\n`;
    css += `  flex-wrap: wrap;\n`;
    css += `  margin-bottom: 14px;\n`;
    css += `}\n\n`;

    // H1 styles
    css += `h1 {\n`;
    css += `  font-size: 17px;\n`;
    css += `  margin: 0;\n`;
    css += `  font-weight: 650;\n`;
    css += `}\n\n`;

    // Badge styles
    css += `.badge {\n`;
    css += `  display: inline-flex;\n`;
    css += `  align-items: center;\n`;
    css += `  gap: 6px;\n`;
    css += `  font-size: 12px;\n`;
    css += `  font-weight: 700;\n`;
    css += `  padding: 3px 10px;\n`;
    css += `  border-radius: 99px;\n`;
    css += `  background: #2a2f3a;\n`;
    css += `  color: var(--muted);\n`;
    css += `}\n\n`;

    css += `.badge.live {\n`;
    css += `  background: var(--accent2);\n`;
    css += `  color: #fff;\n`;
    css += `}\n\n`;

    css += `.badge .dot {\n`;
    css += `  width: 7px;\n`;
    css += `  height: 7px;\n`;
    css += `  border-radius: 50%;\n`;
    css += `  background: currentColor;\n`;
    css += `}\n\n`;

    css += `.badge.live .dot {\n`;
    css += `  animation: pulse 1.6s infinite;\n`;
    css += `}\n\n`;

    // Keyframes
    css += `@keyframes pulse {\n`;
    css += `  0%, 100% {\n`;
    css += `    opacity: 1;\n`;
    css += `  }\n`;
    css += `  50% {\n`;
    css += `    opacity: .25;\n`;
    css += `  }\n`;
    css += `}\n\n`;

    // Form elements
    css += `input, select, button {\n`;
    css += `  font: inherit;\n`;
    css += `  border-radius: 8px;\n`;
    css += `  border: 1px solid var(--line);\n`;
    css += `  background: var(--card);\n`;
    css += `  color: var(--text);\n`;
    css += `  padding: 8px 11px;\n`;
    css += `}\n\n`;

    css += `button {\n`;
    css += `  cursor: pointer;\n`;
    css += `  font-weight: 600;\n`;
    css += `}\n\n`;

    css += `button.primary {\n`;
    css += `  background: var(--accent2);\n`;
    css += `  border-color: var(--accent2);\n`;
    css += `  color: #fff;\n`;
    css += `}\n\n`;

    // Row layout
    css += `.row {\n`;
    css += `  display: flex;\n`;
    css += `  gap: 8px;\n`;
    css += `  flex-wrap: wrap;\n`;
    css += `  align-items: center;\n`;
    css += `  margin-bottom: 12px;\n`;
    css += `}\n\n`;

    // Grid layout
    css += `.grid {\n`;
    css += `  display: grid;\n`;
    css += `  grid-template-columns: minmax(0, 2fr) minmax(260px, 1fr);\n`;
    css += `  gap: 14px;\n`;
    css += `}\n\n`;

    // Grid media query
    css += `@media (max-width: 860px) {\n`;
    css += `  .grid {\n`;
    css += `    grid-template-columns: 1fr;\n`;
    css += `  }\n`;
    css += `}\n\n`;

    // Card styles
    css += `.card {\n`;
    css += `  background: var(--card);\n`;
    css += `  border: 1px solid var(--line);\n`;
    css += `  border-radius: 12px;\n`;
    css += `  padding: 14px;\n`;
    css += `}\n\n`;

    // Player styles
    css += `.player {\n`;
    css += `  position: relative;\n`;
    css += `  width: 100%;\n`;
    css += `  aspect-ratio: 9/16;\n`;
    css += `  max-height: 78vh;\n`;
    css += `  background: #000;\n`;
    css += `  border-radius: 12px;\n`;
    css += `  overflow: hidden;\n`;
    css += `  border: 1px solid var(--line);\n`;
    css += `}\n\n`;

    css += `.player iframe {\n`;
    css += `  position: absolute;\n`;
    css += `  inset: 0;\n`;
    css += `  width: 100%;\n`;
    css += `  height: 100%;\n`;
    css += `  border: 0;\n`;
    css += `}\n\n`;

    // Placeholder styles
    css += `.placeholder {\n`;
    css += `  position: absolute;\n`;
    css += `  inset: 0;\n`;
    css += `  display: flex;\n`;
    css += `  flex-direction: column;\n`;
    css += `  gap: 8px;\n`;
    css += `  align-items: center;\n`;
    css += `  justify-content: center;\n`;
    css += `  color: var(--muted);\n`;
    css += `  text-align: center;\n`;
    css += `  padding: 24px;\n`;
    css += `}\n\n`;

    // H2 styles
    css += `h2 {\n`;
    css += `  font-size: 12px;\n`;
    css += `  text-transform: uppercase;\n`;
    css += `  letter-spacing: .05em;\n`;
    css += `  color: var(--muted);\n`;
    css += `  margin: 0 0 8px;\n`;
    css += `  font-weight: 600;\n`;
    css += `}\n\n`;

    // Meta styles
    css += `.meta {\n`;
    css += `  color: var(--muted);\n`;
    css += `  font-size: 13px;\n`;
    css += `}\n\n`;

    // Stream styles
    css += `.stream {\n`;
    css += `  display: flex;\n`;
    css += `  gap: 10px;\n`;
    css += `  padding: 7px 0;\n`;
    css += `  border-bottom: 1px solid var(--line);\n`;
    css += `  font-size: 13.5px;\n`;
    css += `}\n\n`;

    css += `.stream:last-child {\n`;
    css += `  border-bottom: 0;\n`;
    css += `}\n\n`;

    css += `.stream .when {\n`;
    css += `  color: var(--muted);\n`;
    css += `  white-space: nowrap;\n`;
    css += `  font-variant-numeric: tabular-nums;\n`;
    css += `}\n\n`;

    css += `.stream .t {\n`;
    css += `  flex: 1;\n`;
    css += `  min-width: 0;\n`;
    css += `  overflow: hidden;\n`;
    css += `  text-overflow: ellipsis;\n`;
    css += `  white-space: nowrap;\n`;
    css += `}\n\n`;

    css += `.stream.now {\n`;
    css += `  color: var(--accent2);\n`;
    css += `  font-weight: 600;\n`;
    css += `}\n\n`;

    // Note styles
    css += `.note {\n`;
    css += `  font-size: 12.5px;\n`;
    css += `  color: var(--muted);\n`;
    css += `  margin-top: 10px;\n`;
    css += `  line-height: 1.45;\n`;
    css += `}\n\n`;

    // Link styles
    css += `a {\n`;
    css += `  color: var(--accent2);\n`;
    css += `}\n\n`;

    css += `a:hover {\n`;
    css += `  text-decoration: underline;\n`;
    css += `}\n\n`;

    // Error styles
    css += `.err {\n`;
    css += `  background: #3a1d22;\n`;
    css += `  border: 1px solid #5c2a33;\n`;
    css += `  color: #ffb4c0;\n`;
    css += `  padding: 9px 12px;\n`;
    css += `  border-radius: 8px;\n`;
    css += `  font-size: 13px;\n`;
    css += `  margin-bottom: 10px;\n`;
    css += `}\n\n`;

    // Error media query
    css += `@media (prefers-color-scheme: light) {\n`;
    css += `  .err {\n`;
    css += `    background: #fdeceb;\n`;
    css += `    border-color: #f5c6c2;\n`;
    css += `    color: #b91c1c;\n`;
    css += `  }\n`;
    css += `}\n`;

    return css;
}

function main() {
    const outputFile = process.argv[2];
    
    if (!outputFile) {
        console.error('Usage: node script.js <output-file>');
        process.exit(1);
    }
    
    const cssContent = generateCSS();
    
    try {
        fs.writeFileSync(outputFile, cssContent, 'utf8');
        console.log(`CSS file generated successfully: ${outputFile}`);
    } catch (error) {
        console.error(`Error writing file: ${error.message}`);
        process.exit(1);
    }
}

main();
