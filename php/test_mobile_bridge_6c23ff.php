<?php
// abstraction-provenance: {"artifact_sha256": "2add867f303183c89acb66b28508cd2e1da1b44ae5a2a1f9e0707c579eaf131a", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "php"}
// test_mobile_bridge.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

function check(bool $condition, string $message = 'Assertion failed'): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function readFileContents(string $file): string
{
    $contents = file_get_contents($file);
    if ($contents === false) {
        throw new RuntimeException("Unable to read file: {$file}");
    }

    return $contents;
}

$root = dirname(__DIR__);
$bridgePath = $root . DIRECTORY_SEPARATOR . 'mobile-shared' . DIRECTORY_SEPARATOR . 'webview-bridge.js';
$source = readFileContents($bridgePath);

$nodeCode = <<<'JS'
const source = require("fs").readFileSync(0, "utf8");
new (require("vm").Script)(source, { filename: process.argv[1] });
JS;

$process = proc_open(
    ['node', '-e', $nodeCode, $bridgePath],
    [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ],
    $pipes
);

if (!is_resource($process)) {
    throw new RuntimeException('Unable to start Node.js for JavaScript syntax validation');
}

fwrite($pipes[0], $source);
fclose($pipes[0]);
$syntaxOutput = stream_get_contents($pipes[1]);
fclose($pipes[1]);
$syntaxError = stream_get_contents($pipes[2]);
fclose($pipes[2]);
$syntaxStatus = proc_close($process);

check(
    $syntaxStatus === 0,
    'JavaScript syntax validation failed: ' . trim($syntaxError !== '' ? $syntaxError : $syntaxOutput)
);

$requiredStrings = [
    'location.hostname !== "www.tiktok.com"',
    'root.top === root',
    'if (!isTop) return',
    'MAX_MESSAGE_BYTES = 64 * 1024',
    'MAX_AUDIO_SECONDS = 12',
    'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400',
    'ALLOWED_COMMANDS',
    '"set-auto-reconnect"',
    '"set-limiter"',
    '"scan-recommendations"',
    '"cancel-recommendation-scan"',
    'MAX_MEDIA_URLS = 12',
    'const mediaUrls = new Map()',
    'emit("media-url"',
    'addEventListener("message"',
    'FORCE_RETURN_KEY = "tlc-force-return"',
    'sessionStorage.getItem(FORCE_RETURN_KEY)',
];

foreach ($requiredStrings as $needle) {
    check(strpos($source, $needle) !== false, "Missing required source text: {$needle}");
}

$forbiddenStrings = [
    '.send =',
    'document.cookie',
    'localStorage',
    'sessionStorage.clear',
    'innerHTML',
];

foreach ($forbiddenStrings as $needle) {
    check(strpos($source, $needle) === false, "Forbidden source text found: {$needle}");
}

$copies = [
    dirname($root) . DIRECTORY_SEPARATOR . 'mobile' . DIRECTORY_SEPARATOR . 'ios'
        . DIRECTORY_SEPARATOR . 'Resources' . DIRECTORY_SEPARATOR . 'webview-bridge.js',
];

$androidRoot = getenv('TLC_ANDROID_ROOT');
if ($androidRoot !== false && $androidRoot !== '') {
    $copies[] = rtrim($androidRoot, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR
        . 'mobile' . DIRECTORY_SEPARATOR . 'android' . DIRECTORY_SEPARATOR . 'app'
        . DIRECTORY_SEPARATOR . 'src' . DIRECTORY_SEPARATOR . 'main' . DIRECTORY_SEPARATOR
        . 'res' . DIRECTORY_SEPARATOR . 'raw' . DIRECTORY_SEPARATOR . 'webview_bridge.js';
}

foreach ($copies as $copy) {
    check(
        readFileContents($copy) === $source,
        "Bridge copy drifted: {$copy}"
    );
}

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";
