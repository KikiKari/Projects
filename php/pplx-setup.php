<?php
// abstraction-provenance: {"artifact_sha256": "2d48f3947c363e871c27aee44560673d295e49f42a2c8e2046d0762fe5cef9b3", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "php"}
// pplx-setup.sh — portiert nach php
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// One-time (idempotent): make sure the Perplexity VS Code extension daemon can
// find a Chromium. The daemon uses its OWN bundled patchright, which pins a
// specific chromium revision; install exactly that revision.

function findExtensionPatchright() {
    $home = getenv('HOME');
    $pattern = $home . '/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright';
    
    // Use glob to find all matching paths
    $paths = glob($pattern);
    
    // Sort paths version-aware (similar to sort -V)
    usort($paths, function($a, $b) {
        // Extract version numbers from path for comparison
        preg_match('/perplexity-vscode-(\d+(?:\.\d+)*)/', $a, $matchesA);
        preg_match('/perplexity-vscode-(\d+(?:\.\d+)*)/', $b, $matchesB);
        
        if (isset($matchesA[1]) && isset($matchesB[1])) {
            return version_compare($matchesA[1], $matchesB[1]);
        }
        return strcmp($a, $b);
    });
    
    return !empty($paths) ? end($paths) : null;
}

function getExecutablePath($patchrightPath) {
    $command = "node -e \"const {chromium}=require('" . addslashes($patchrightPath) . "');console.log(chromium.executablePath())\" 2>/dev/null";
    $output = [];
    $returnCode = 0;
    
    exec($command, $output, $returnCode);
    
    if ($returnCode === 0 && !empty($output)) {
        return trim(implode("\n", $output));
    }
    
    return null;
}

$extpr = findExtensionPatchright();

if (!$extpr) {
    echo "[setup] extension patchright not found — is the Perplexity extension installed?\n";
    exit(0);
}

$exp = getExecutablePath($extpr);

if ($exp && is_executable($exp)) {
    echo "[setup] daemon browser already present: $exp\n";
    exit(0);
}

echo "[setup] installing matching chromium for the extension daemon (expected: " . ($exp ?: 'unknown') . ")...\n";
$installCommand = "node " . escapeshellarg($extpr . '/cli.js') . " install chromium";
passthru($installCommand, $returnCode);
echo "[setup] done.\n";

exit($returnCode);
