<?php
// abstraction-provenance: {"artifact_sha256": "9d72b9855c1bd39d7f9260a388a068e07e4f9bb9f90a10d70d63b8e6f8c82cfa", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "php"}
// tree_fallback.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py
const WORKSPACE = '/workspace';
const DEPTH = 6;
const SKIP = ['.git', 'node_modules', '__pycache__', 'venv', '.cache', '.npm', '.local'];
const OUT = '/workspace/important/openclaw-tree.txt';

function walk(string $path, string $prefix = '', int $depth = 0): array
{
    $lines = [];
    if ($depth >= DEPTH) {
        return $lines;
    }

    $names = @scandir($path);
    if ($names === false) {
        return $lines;
    }

    $entries = [];
    foreach ($names as $name) {
        if ($name === '.' || $name === '..') {
            continue;
        }
        if (in_array($name, SKIP, true)) {
            continue;
        }
        $entries[] = $name;
    }

    usort($entries, function (string $a, string $b) use ($path): int {
        $aPath = rtrim($path, '/\\') . DIRECTORY_SEPARATOR . $a;
        $bPath = rtrim($path, '/\\') . DIRECTORY_SEPARATOR . $b;
        $aIsDir = is_dir($aPath);
        $bIsDir = is_dir($bPath);

        if ($aIsDir !== $bIsDir) {
            return $aIsDir ? 1 : -1;
        }

        return strcmp($a, $b);
    });

    $count = count($entries);
    foreach ($entries as $i => $name) {
        $last = $i === $count - 1;
        $connector = $last ? '└── ' : '├── ';
        $full = rtrim($path, '/\\') . DIRECTORY_SEPARATOR . $name;
        $isDir = is_dir($full);
        $suffix = $isDir ? '/' : '';

        $lines[] = $prefix . $connector . $name . $suffix;

        if ($isDir && !is_link($full)) {
            $extension = $last ? '    ' : '│   ';
            $lines = array_merge($lines, walk($full, $prefix . $extension, $depth + 1));
        }
    }

    return $lines;
}

function main(): void
{
    $lines = [WORKSPACE];
    $lines = array_merge($lines, walk(WORKSPACE));
    $body = implode("\n", $lines) . "\n";

    $now = new DateTimeImmutable();
    $iso = $now->format('Y-m-d\TH:i:s');
    if ((int) $now->format('u') !== 0) {
        $iso .= '.' . $now->format('u');
    }

    $header = "# OpenClaw Workspace Tree\n" .
        "# Generiert: " . $iso . "\n" .
        "# Fallback (tree binary nicht verfuegbar), Tiefe " . DEPTH . "\n" .
        "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";

    $outDir = dirname(OUT);
    if (!is_dir($outDir)) {
        mkdir($outDir, 0777, true);
    }

    file_put_contents(OUT, $header . $body);

    echo "openclaw-tree.txt aktualisiert (Fallback): " . OUT . " (" . count($lines) . " Eintraege)\n";
}

main();
