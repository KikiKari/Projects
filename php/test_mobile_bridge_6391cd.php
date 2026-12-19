<?php
// abstraction-provenance: {"artifact_sha256": "91b71cb6c2293e138f788d6bb932657c55fc0308b68318e82004d746418b2d75", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "php"}
// test_mobile_bridge.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
function assert_true($condition, $message = 'Assertion failed') {
    if (!$condition) {
        throw new Exception($message);
    }
}

function assert_strict_equal($actual, $expected, $message = 'Assertion failed') {
    if ($actual !== $expected) {
        throw new Exception($message);
    }
}

$root = realpath(__DIR__ . '/..');
$bridgePath = $root . '/mobile-shared/webview-bridge.js';
$source = file_get_contents($bridgePath);
if ($source === false) {
    throw new Exception("Failed to read file: $bridgePath");
}

$output = [];
$returnCode = 0;
exec('node --check ' . escapeshellarg($bridgePath) . ' 2>&1', $output, $returnCode);
if ($returnCode !== 0) {
    throw new Exception("Syntax error in $bridgePath:\n" . implode("\n", $output));
}

assert_true(strpos($source, 'location.hostname !== "www.tiktok.com"') !== false);
assert_true(strpos($source, 'root.top === root') !== false);
assert_true(strpos($source, 'if (!isTop) return') !== false);
assert_true(strpos($source, 'MAX_MESSAGE_BYTES = 64 * 1024') !== false);
assert_true(strpos($source, 'MAX_AUDIO_SECONDS = 12') !== false);
assert_true(strpos($source, 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400') !== false);
assert_true(strpos($source, 'ALLOWED_COMMANDS') !== false);
assert_true(strpos($source, '"set-auto-reconnect"') !== false);
assert_true(strpos($source, '"set-limiter"') !== false);
assert_true(strpos($source, '"scan-recommendations"') !== false);
assert_true(strpos($source, '"cancel-recommendation-scan"') !== false);
assert_true(strpos($source, 'MAX_MEDIA_URLS = 12') !== false);
assert_true(strpos($source, 'const mediaUrls = new Map()') !== false);
assert_true(strpos($source, 'emit("media-url"') !== false);
assert_true(strpos($source, 'addEventListener("message"') !== false);
assert_true(strpos($source, '.send =') === false);
assert_true(strpos($source, 'document.cookie') === false);
assert_true(strpos($source, 'localStorage') === false);
assert_true(strpos($source, 'FORCE_RETURN_KEY = "tlc-force-return"') !== false);
assert_true(strpos($source, 'sessionStorage.getItem(FORCE_RETURN_KEY)') !== false);
assert_true(strpos($source, 'sessionStorage.clear') === false);
assert_true(strpos($source, 'innerHTML') === false);

$copies = [];
if (getenv('TLC_IOS_ROOT')) {
    $copies[] = getenv('TLC_IOS_ROOT') . '/mobile/ios/Resources/webview-bridge.js';
}
$copies[] = $root . '/../mobile/android/app/src/main/res/raw/webview_bridge.js';

foreach ($copies as $copy) {
    $copySource = file_get_contents($copy);
    if ($copySource === false) {
        throw new Exception("Failed to read file: $copy");
    }
    assert_strict_equal($copySource, $source, "Bridge copy drifted: $copy");
}

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";
