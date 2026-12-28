<?php
// abstraction-provenance: {"artifact_sha256": "0feac57c2d684b561964bd9111d94a6aa511360946c2fa79df683294a9ae6801", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "php"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach php
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py
// abstraction-provenance: {"artifact_sha256": "809ff01a88a202f83e6c380906df03d328f255387d29130181cabf04280ff1ba", "source_sha256": "ee843af0cb63ca3975349e3f3cf5dd91c8b80b667359cabe5bd403ab258de927", "target_language": "tcl"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63.js — portiert nach tcl
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_417c63.js
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

// Prüfe Aufrufparameter
if ($argc != 2) {
    fwrite(STDERR, "Aufruf: {$argv[0]} <Ausgabedatei>\n");
    exit(1);
}

// Lies den eingebetteten HTML-Inhalt aus diesem Skript.
$scriptText = file_get_contents(__FILE__);
if ($scriptText === false) {
    fwrite(STDERR, "Fehler beim Lesen der Datei " . __FILE__ . "\n");
    exit(1);
}

$htmlLines = [];
$inHtml = false;
foreach (explode("\n", $scriptText) as $line) {
    if (!$inHtml) {
        if ($line === "#|<!DOCTYPE html>") {
            $inHtml = true;
            $htmlLines[] = substr($line, 2);
        }
    } elseif ($line === "#|</html>") {
        $htmlLines[] = substr($line, 2);
        break;
    } else {
        $htmlLines[] = substr($line, 2);
    }
}
$htmlContent = implode("\n", $htmlLines);

$outputPath = $argv[1];
try {
    $outputFile = @fopen($outputPath, 'w');
    if ($outputFile === false) {
        throw new RuntimeException("open");
    }
    if (fwrite($outputFile, $htmlContent) === false) {
        throw new RuntimeException("write");
    }
    fclose($outputFile);
} catch (Throwable $e) {
    fwrite(STDERR, "Fehler beim Schreiben der Datei $outputPath\n");
    exit(1);
}
?>
