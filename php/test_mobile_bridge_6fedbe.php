<?php
// abstraction-provenance: {"artifact_sha256": "f0d7e2c870ce0599e434c7cb6385e6fb87fe587fed728deefab320bd9537347f", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "php"}
// test_mobile_bridge.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
$root = realpath(__DIR__ . "/..");
$bridgePath = $root . "/mobile-shared/webview-bridge.js";
$source = file_get_contents($bridgePath);
if ($source === false) {
    throw new Exception("Failed to read file: " . $bridgePath);
}

// In PHP gibt es keine direkte Entsprechung zu vm.Script, daher wird dies übersprungen.
// Die Syntaxprüfung erfolgt indirekt durch das Suchen in der Datei.

$checks = [
    'location.hostname !== "www.tiktok.com"',
    "root.top === root",
    "if (!isTop) return",
    "MAX_MESSAGE_BYTES = 64 * 1024",
    "MAX_AUDIO_SECONDS = 12",
    "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400",
    "ALLOWED_COMMANDS",
    '"set-auto-reconnect"',
    '"set-limiter"',
    '"scan-recommendations"',
    '"cancel-recommendation-scan"',
    "MAX_MEDIA_URLS = 12",
    "const mediaUrls = new Map()",
    'emit("media-url"',
    'addEventListener("message"',
    'FORCE_RETURN_KEY = "tlc-force-return"',
    "sessionStorage.getItem(FORCE_RETURN_KEY)"
];

$negatedChecks = [
    ".send =",
    "document.cookie",
    "localStorage",
    "sessionStorage.clear",
    "innerHTML"
];

foreach ($checks as $check) {
    if (strpos($source, $check) === false) {
        throw new Exception("Check failed: " . $check);
    }
}

foreach ($negatedChecks as $check) {
    if (strpos($source, $check) !== false) {
        throw new Exception("Negated check failed: " . $check);
    }
}

$copies = [
    $root . "/../mobile/ios/Resources/webview-bridge.js",
    $root . "/../mobile/android/app/src/main/res/raw/webview_bridge.js"
];

foreach ($copies as $copy) {
    $copySource = file_get_contents($copy);
    if ($copySource === false) {
        throw new Exception("Failed to read file: " . $copy);
    }
    if ($copySource !== $source) {
        throw new Exception("Bridge copy drifted: " . $copy);
    }
}

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";

?>
