<?php
// abstraction-provenance: {"artifact_sha256": "3c9df0711ff95912c8d48b63c61832efdeecee2a66d42d568e3b6f1d2a7caf52", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "php"}
// test_mobile_bridge.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

class AssertionError extends Exception {}

function assertOk(bool $condition, string $message = ''): void {
    if (!$condition) {
        throw new AssertionError($message !== '' ? $message : 'Assertion failed');
    }
}

function assertStrictEqual($actual, $expected, string $message = ''): void {
    if ($actual !== $expected) {
        $msg = $message !== '' ? $message : 'Values are not strictly equal';
        throw new AssertionError($msg . "\nExpected: " . var_export($expected, true) . "\nActual: " . var_export($actual, true));
    }
}

function joinPath(string ...$parts): string {
    return implode(DIRECTORY_SEPARATOR, $parts);
}

$root = dirname(__DIR__);
$bridgePath = joinPath($root, 'mobile-shared', 'webview-bridge.js');
$source = file_get_contents($bridgePath);
if ($source === false) {
    throw new RuntimeException("Unable to read file: $bridgePath");
}

// Syntax check using node --check (equivalent to new vm.Script)
$output = [];
$returnCode = 0;
exec('node --check ' . escapeshellarg($bridgePath) . ' 2>&1', $output, $returnCode);
assertOk($returnCode === 0, "Syntax error in $bridgePath:\n" . implode("\n", $output));

assertOk(strpos($source, 'location.hostname !== "www.tiktok.com"') !== false);
assertOk(strpos($source, 'root.top === root') !== false);
assertOk(strpos($source, 'if (!isTop) return') !== false);
assertOk(strpos($source, 'MAX_MESSAGE_BYTES = 64 * 1024') !== false);
assertOk(strpos($source, 'MAX_AUDIO_SECONDS = 12') !== false);
assertOk(strpos($source, 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400') !== false);
assertOk(strpos($source, 'ALLOWED_COMMANDS') !== false);
assertOk(strpos($source, '"set-auto-reconnect"') !== false);
assertOk(strpos($source, '"set-limiter"') !== false);
assertOk(strpos($source, '"scan-recommendations"') !== false);
assertOk(strpos($source, '"cancel-recommendation-scan"') !== false);
assertOk(strpos($source, 'MAX_MEDIA_URLS = 12') !== false);
assertOk(strpos($source, 'const mediaUrls = new Map()') !== false);
assertOk(strpos($source, 'emit("media-url"') !== false);
assertOk(strpos($source, 'addEventListener("message"') !== false);
assertOk(strpos($source, '.send =') === false);
assertOk(strpos($source, 'document.cookie') === false);
assertOk(strpos($source, 'localStorage') === false);
assertOk(strpos($source, 'FORCE_RETURN_KEY = "tlc-force-return"') !== false);
assertOk(strpos($source, 'sessionStorage.getItem(FORCE_RETURN_KEY)') !== false);
assertOk(strpos($source, 'sessionStorage.clear') === false);
assertOk(strpos($source, 'innerHTML') === false);

$iosRoot = getenv('TLC_IOS_ROOT');
if ($iosRoot === false || $iosRoot === '') {
    $iosRoot = dirname($root);
}
$androidRoot = getenv('TLC_ANDROID_ROOT');
if ($androidRoot === false || $androidRoot === '') {
    $androidRoot = dirname($root);
}

$copies = [
    joinPath($iosRoot, 'mobile', 'ios', 'Resources', 'webview-bridge.js'),
    joinPath($androidRoot, 'mobile', 'android', 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js'),
];

foreach ($copies as $copy) {
    $copySource = file_get_contents($copy);
    if ($copySource === false) {
        throw new RuntimeException("Unable to read file: $copy");
    }
    assertStrictEqual($copySource, $source, "Bridge copy drifted: $copy");
}

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";
