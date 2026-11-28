<?php
// abstraction-provenance: {"artifact_sha256": "930b14dd93ece55e0dcca8a75248b30e537d0311ca5667ce8aadf87d255565c0", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "php"}
// pplx-status.sh — portiert nach php
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Quick status of the codespace Perplexity daemon session.

$cfg = getenv('PERPLEXITY_CONFIG_DIR') ?: getenv('HOME') . '/.perplexity-mcp';
$profile = getenv('PERPLEXITY_PROFILE') ?: 'codespace';
$stat = "$cfg/profiles/$profile/daemon-status.json";

if (file_exists($stat)) {
    // Read and pretty print the JSON file
    $jsonContent = file_get_contents($stat);
    $jsonData = json_decode($jsonContent, true);
    if ($jsonData === null) {
        echo "Invalid JSON in $stat\n";
    } else {
        echo json_encode($jsonData, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
    }
} else {
    echo "no daemon-status.json at $stat\n";
}

echo "--- recent auth lines ---\n";

$logFile = "$cfg/daemon.log";
if (file_exists($logFile)) {
    $lines = file($logFile, FILE_IGNORE_NEW_LINES);
    if ($lines !== false) {
        // Filter lines matching the patterns (case-insensitive)
        $filteredLines = array_filter($lines, function($line) {
            return preg_match('/Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in/i', $line);
        });

        // Get the last 6 matching lines
        $recentLines = array_slice($filteredLines, -6);

        foreach ($recentLines as $line) {
            echo "$line\n";
        }
    }
}
?>
