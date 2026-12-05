<?php
// abstraction-provenance: {"artifact_sha256": "806b983995cfce1b838abefbb204fc8f7b40ac50005b67fcc2e4552c2fb056a0", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "php"}
// ABSTRACTIONS_MANAGER.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
/**
 * Skill-Einstieg fuer den kanonischen Abstractions Manager.
 */

$kanonischerManager = '/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py';

if (!is_file($kanonischerManager)) {
    fwrite(STDERR, "Kanonischer Abstractions Manager fehlt: {$kanonischerManager}\n");
    exit(1);
}

$python = (PHP_OS_FAMILY === 'Windows') ? 'python' : 'python3';
$befehl = escapeshellarg($python) . ' ' . escapeshellarg($kanonischerManager);

passthru($befehl, $exitCode);
exit($exitCode);
