#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "f5f1254f580794876a87154482d892cdce4754888539401f3fc897e5b75fef78", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "javascript"}
// 3d_8fe323.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_8fe323.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import { fileURLToPath } from 'url';
import { dirname } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Funktion zur Erstellung des CSS-Inhalts
function generateCSS() {
    let css = '';

    // Kommentare
    css += '/* abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "css"} */\n';
    css += '/* 3d.html — portiert nach css */\n';
    css += '/* Quelle: html, Projects@abstractions:public/3d.html */\n';
    css += '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n';

    // Root-Variablen
    css += ':root{\n';
    css += '  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n';
    css += '  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n';
    css += '  color-scheme: light;\n';
    css += '}\n';

    // Dark Mode Media Query
    css += '@media (prefers-color-scheme: dark){\n';
    css += '  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n';
    css += '         color-scheme: dark; }\n';
    css += '}\n';

    // Allgemeine Styles
    css += '*{box-sizing:border-box}\n';
    css += 'body{margin:0;background:var(--bg);color:var(--text);\n';
    css += '     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}\n';
    css += '.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n';

    // Technik-Klasse
    css += '.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n';
    css += '         color:var(--ac);margin:0 0 10px}\n';

    // Überschrift
    css += 'h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n';

    // Lede-Text
    css += '.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n';

    // Raster-Layout
    css += '.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n';

    // Responsive Raster
    css += '@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n';

    // Bühne
    css += '.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n';
    css += '        min-height:520px;aspect-ratio:16/11}\n';
    css += '.buehne canvas{display:block;width:100%;height:100%}\n';

    // Knöpfe
    css += '.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n';
    css += 'button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n';
    css += '       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n';
    css += 'button:hover{border-color:var(--ac)}\n';
    css += 'button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}\n';

    // Karte
    css += '.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n';
    css += '.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n';
    css += '          color:var(--muted);margin:0 0 12px}\n';
    css += '.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n';
    css += '.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n';

    // Feld
    css += '.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n';
    css += '.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n';
    css += '         color:var(--muted);margin:0 0 3px}\n';
    css += '.feld dd{margin:0;font-weight:650}\n';

    // Blättern
    css += '.blaettern{display:flex;gap:8px;margin-top:16px}\n';
    css += '.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n';

    // Legende
    css += '.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n';
    css += '.legende span{display:inline-flex;align-items:center;gap:9px}\n';
    css += '.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n';

    // Fußbereich
    css += '.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n';

    // Fehlermeldung
    css += '.fehler{padding:40px;text-align:center;color:var(--muted)}\n';

    // Links
    css += 'a{color:var(--ac)}\n';

    return css;
}

// Hauptfunktion
function main() {
    const args = process.argv.slice(2);
    
    if (args.length !== 1) {
        console.error('Verwendung: node 3d_8fe323.js <ausgabedatei>');
        process.exit(1);
    }
    
    const outputFile = args[0];
    const cssContent = generateCSS();
    
    try {
        fs.writeFileSync(outputFile, cssContent);
        console.log(`CSS erfolgreich in ${outputFile} geschrieben.`);
    } catch (error) {
        console.error('Fehler beim Schreiben der Datei:', error.message);
        process.exit(1);
    }
}

main();
