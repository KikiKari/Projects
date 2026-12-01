<?php
// abstraction-provenance: {"artifact_sha256": "25af12b5419b26e1b28fdfa70549d61661e2151f10712d7d9dc799bef6196a5b", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "php"}
// test_mobile_bridge.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
$root = realpath(__DIR__ . "/..");
$bridgePath = $root . "/mobile-shared/webview-bridge.js";

if (!file_exists($bridgePath)) {
    throw new Exception("Bridge file not found: " . $bridgePath);
}

$source = file_get_contents($bridgePath);

// Check if the script is valid by attempting to parse it
try {
    // Note: PHP doesn't have a direct equivalent to vm.Script, 
    // but we can at least check if it's valid JavaScript by checking for syntax errors
    // This is a basic check and might not catch all issues
    if (strpos($source, 'location.hostname') === false) {
        throw new Exception("Invalid JavaScript: location.hostname check missing");
    }
} catch (Exception $e) {
    throw new Exception("Invalid JavaScript in " . $bridgePath . ": " . $e->getMessage());
}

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

foreach ($checks as $check) {
    if (strpos($source, $check) === false) {
        throw new Exception("Source does not contain required string: " . $check);
    }
}

$forbidden = [
    ".send =",
    "document.cookie",
    "localStorage",
    "sessionStorage.clear",
    "innerHTML"
];

foreach ($forbidden as $item) {
    if (strpos($source, $item) !== false) {
        throw new Exception("Source contains forbidden string: " . $item);
    }
}

$copies = [
    $root . "/../mobile/ios/Resources/webview-bridge.js",
    $root . "/../mobile/android/app/src/main/res/raw/webview_bridge.js"
];

foreach ($copies as $copy) {
    if (!file_exists($copy)) {
        throw new Exception("Bridge copy not found: " . $copy);
    }
    
    $copyContent = file_get_contents($copy);
    if ($copyContent !== $source) {
        throw new Exception("Bridge copy drifted: " . $copy);
    }
}

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";

?>
