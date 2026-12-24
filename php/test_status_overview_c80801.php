<?php
// abstraction-provenance: {"artifact_sha256": "65a5b08dd4eb8d0c23ba6bacc9b6b246dfd8fb1b040bfd54db4d0e2079fda4ba", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "php"}
// test_status_overview.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

$testFile = __DIR__ . DIRECTORY_SEPARATOR . 'test_status_overview.cjs';

if (!is_file($testFile)) {
    fwrite(STDERR, "Die JavaScript-Testdatei wurde nicht gefunden: {$testFile}\n");
    exit(1);
}

$process = proc_open(
    ['node', '--test', $testFile],
    [
        0 => STDIN,
        1 => STDOUT,
        2 => STDERR,
    ],
    $pipes
);

if (!is_resource($process)) {
    fwrite(STDERR, "Der Node.js-Testprozess konnte nicht gestartet werden.\n");
    exit(1);
}

exit(proc_close($process));
