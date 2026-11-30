#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "31d4d92bddeeeeb6eeddaf06f3e0005545d6bcffc7b4667ef1d9b33f50edbc26", "source_sha256": "95227f9e2ba2e2e41094409499e5b03a4109244c9be8a8c229adb9da8e8d8b95", "target_language": "javascript"}
// 3d_5bc054.css — portiert nach javascript
// Quelle: css, Projects@abstractions:css/3d_5bc054.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

function generateCSS() {
    const cssRules = [];

    // Root variables
    cssRules.push(':root{');
    cssRules.push('  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;');
    cssRules.push('  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;');
    cssRules.push('  color-scheme: light;');
    cssRules.push('}');

    // Dark mode media query
    cssRules.push('@media (prefers-color-scheme: dark){');
    cssRules.push('  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;');
    cssRules.push('         color-scheme: dark; }');
    cssRules.push('}');

    // Universal selector
    cssRules.push('*{box-sizing:border-box}');

    // Body styles
    cssRules.push('body{margin:0;background:var(--bg);color:var(--text);');
    cssRules.push('     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}');

    // Wrap container
    cssRules.push('.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}');

    // Technik heading
    cssRules.push('.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;');
    cssRules.push('         color:var(--ac);margin:0 0 10px}');

    // Main heading
    cssRules.push('h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}');

    // Lede text
    cssRules.push('.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}');

    // Raster grid
    cssRules.push('.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}');

    // Raster responsive
    cssRules.push('@media (max-width:880px){ .raster{grid-template-columns:1fr} }');

    // Buehne stage area
    cssRules.push('.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;');
    cssRules.push('        min-height:520px;aspect-ratio:16/11}');

    // Canvas in buehne
    cssRules.push('.buehne canvas{display:block;width:100%;height:100%}');

    // Control buttons container
    cssRules.push('.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}');

    // Button styles
    cssRules.push('button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;');
    cssRules.push('       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}');

    // Button hover state
    cssRules.push('button:hover{border-color:var(--ac)}');

    // Active button state
    cssRules.push('button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}');

    // Card container
    cssRules.push('.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}');

    // Card headings
    cssRules.push('.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;');
    cssRules.push('          color:var(--muted);margin:0 0 12px}');

    cssRules.push('.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}');

    // Subheading in card
    cssRules.push('.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}');

    // Field definition list items
    cssRules.push('.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}');

    cssRules.push('.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;');
    cssRules.push('         color:var(--muted);margin:0 0 3px}');

    cssRules.push('.feld dd{margin:0;font-weight:650}');

    // Pagination controls
    cssRules.push('.blaettern{display:flex;gap:8px;margin-top:16px}');

    cssRules.push('.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}');

    // Legend styles
    cssRules.push('.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}');

    cssRules.push('.legende span{display:inline-flex;align-items:center;gap:9px}');

    // Line indicator in legend
    cssRules.push('.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}');

    // Footer text
    cssRules.push('.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}');

    // Error message
    cssRules.push('.fehler{padding:40px;text-align:center;color:var(--muted)}');

    // Link styles
    cssRules.push('a{color:var(--ac)}');

    return cssRules.join('\n');
}

function addComments(cssContent) {
    const comments = [
        '/* abstraction-provenance: {"artifact_sha256": "806a7f648acc5639f9e94bb0b8f19f97f1b94965abcc01a4c7381ea591616f48", "source_sha256": "5bc0543222393c29f2fc00ec7f76c45b3a68ffa6cf0bb3850c18dd51a0a99b13", "target_language": "css"} */',
        '/* 3d.html — portiert nach css */',
        '/* Quelle: html, Projects@tagesstatus-live-public:public/3d.html */',
        '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */'
    ];
    
    return comments.join('\n') + '\n\n' + cssContent;
}

function main() {
    let outputPath = null;
    
    // Parse command line arguments
    if (process.argv.length > 2) {
        outputPath = process.argv[2];
    } else {
        console.error('Bitte geben Sie einen Dateipfad als Parameter an.');
        process.exit(1);
    }
    
    try {
        let cssContent = generateCSS();
        cssContent = addComments(cssContent);
        
        // Write to file
        fs.writeFileSync(outputPath, cssContent);
        console.log(`CSS erfolgreich geschrieben nach: ${outputPath}`);
    } catch (error) {
        console.error(`Fehler beim Schreiben der CSS-Datei: ${error.message}`);
        process.exit(1);
    }
}

main();
