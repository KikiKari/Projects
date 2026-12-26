#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "11f0ca75be8442d5e7ca15cd78571d09044988d607e3a219b04394a681f4b12a", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "javascript"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach javascript
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "tcl"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach tcl
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

// Prüfe Aufrufparameter
if (process.argv.length !== 3) {
    console.error("Aufruf: " + process.argv[1] + " <Ausgabedatei>");
    process.exit(1);
}

const outputPath = process.argv[2];

// HTML-Inhalt aus den eingebetteten Datenzeilen lesen
const sourceFile = fs.readFileSync(__filename, { encoding: 'utf-8' });
const sourceText = sourceFile;

const htmlLines = [];
let inHtml = false;

for (const line of sourceText.split('\n')) {
    if (line === "#|__END_HTML__") {
        break;
    }
    if (inHtml) {
        htmlLines.push(line.substring(2));
    } else if (line.startsWith("#|<!DOCTYPE html>")) {
        inHtml = true;
        htmlLines.push(line.substring(2));
    }
}

const htmlContent = htmlLines.join('\n');

// Versuche, die HTML-Datei zu schreiben
try {
    fs.writeFileSync(outputPath, htmlContent, { encoding: 'utf-8' });
} catch (err) {
    console.error("Fehler beim Schreiben der Datei " + outputPath);
    process.exit(1);
}
