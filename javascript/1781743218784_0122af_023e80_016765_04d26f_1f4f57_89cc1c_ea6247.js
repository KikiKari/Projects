#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "33505b4e637016216c428a02ff0ea39c74b4dc165d6bca82f55b2ae8c85b6a6a", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "javascript"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach javascript
// Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "ebd093fbb7da410121cbefc139593753d154ac407d1d5eb57704e283ff297b7c", "source_sha256": "89cc1c433a72a4ffd514fc12f861fc72eb44881f8514ab4402988638a9b24ee2", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl — portiert nach c
// Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_1f4f57.pl
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

const begin_marker = "/*HTML_CONTENT_BEGIN\n";
const end_marker = "HTML_CONTENT_END*/";

if (process.argv.length !== 3) {
    console.error(`Aufruf: ${path.basename(process.argv[1])} <Ausgabedatei>`);
    process.exit(1);
}

const sourcePath = __filename;
const source = fs.readFileSync(sourcePath, { encoding: null });

const contents = source.toString();
const beginIndex = contents.indexOf(begin_marker);
if (beginIndex === -1) {
    console.error(`Fehler beim Lesen der Quelldatei ${sourcePath}`);
    process.exit(1);
}
const begin = beginIndex + begin_marker.length;

const endIndex = contents.indexOf(end_marker, begin);
if (endIndex === -1) {
    console.error(`Fehler beim Lesen der Quelldatei ${sourcePath}`);
    process.exit(1);
}

const htmlSize = endIndex - begin;
const htmlContent = contents.substring(begin, endIndex);

try {
    fs.writeFileSync(process.argv[2], htmlContent, { encoding: 'utf8' });
} catch (err) {
    console.error(`Fehler beim Schreiben der Datei ${process.argv[2]}: ${err.message}`);
    process.exit(1);
}
