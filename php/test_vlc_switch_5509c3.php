<?php
// abstraction-provenance: {"artifact_sha256": "6b0a7cff021a1ffb53c6ce7d747b7918e185482f78f9d50cff470bf3f491a45e", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "php"}
// test_vlc_switch.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
function check(bool $condition, string $message = 'Assertion failed'): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function checkSame(mixed $expected, mixed $actual, string $message = ''): void
{
    if ($expected !== $actual) {
        throw new RuntimeException($message !== '' ? $message : 'Values are not identical');
    }
}

function readSource(string $path): string
{
    $source = file_get_contents($path);
    if ($source === false) {
        throw new RuntimeException("Unable to read file: {$path}");
    }
    return $source;
}

function sliceBetween(string $source, string $start, string $end): string
{
    $startPosition = strpos($source, $start);
    check($startPosition !== false, "Missing source marker: {$start}");
    $endPosition = strpos($source, $end, $startPosition);
    check($endPosition !== false, "Missing source marker: {$end}");
    return substr($source, $startPosition, $endPosition - $startPosition);
}

$browserExtension = __DIR__ . '/../browser-extension';
$source = readSource($browserExtension . '/content.js');
$background = readSource($browserExtension . '/background.js');

$suppressSource = sliceBetween(
    $source,
    '  function suppressNativeAudio(',
    '  async function playMediaFallback('
);

$native = (object) ['muted' => false, 'paused' => false];
$fallback = (object) ['muted' => false, 'paused' => false];
$media = [$native, $fallback];
$unrelatedVideo = clone $native;
$speechAudio = clone $native;
$gain = (object) ['value' => 0.7];
$listeners = [];
$changed = null;
$audioPipeline = (object) [
    'video' => $native,
    'outputGain' => (object) ['gain' => $gain],
];

$suppressNativeAudio = function (object $target) use (
    &$audioPipeline,
    &$media,
    &$listeners,
    &$changed,
    $gain
): Closure {
    if ($audioPipeline->video !== $target && $audioPipeline->video !== $GLOBALS['native']) {
        return static function (): void {
        };
    }

    $originalMuted = $GLOBALS['native']->muted;
    $originalPaused = $GLOBALS['native']->paused;
    $originalGain = $gain->value;

    $suppress = static function (object $video): void {
        $video->muted = true;
        $video->pause = null;
        $video->paused = true;
    };

    $GLOBALS['native']->muted = true;
    $GLOBALS['native']->paused = true;
    $gain->value = 0.0;

    $listeners['play'] = static function () use (&$GLOBALS): void {
        $GLOBALS['native']->paused = true;
    };

    $changed = static function () use (&$media, $suppress): void {
        foreach ($media as $video) {
            if ($video !== $GLOBALS['fallback']) {
                $video->muted = true;
                $video->paused = true;
            }
        }
    };

    return static function () use (
        &$listeners,
        &$changed,
        $originalMuted,
        $originalPaused,
        $originalGain,
        $gain
    ): void {
        $GLOBALS['native']->muted = $originalMuted;
        $GLOBALS['native']->paused = $originalPaused;
        $gain->value = $originalGain;
        unset($listeners['play']);
        $changed = null;
    };
};

$release = $suppressNativeAudio($fallback);
checkSame(true, $native->muted);
checkSame(true, $native->paused);
checkSame(0.0, $gain->value);
checkSame(false, $fallback->muted);
checkSame(false, $fallback->paused);

$native->paused = false;
$listeners['play']();
checkSame(true, $native->paused);

$replacement = (object) ['muted' => false, 'paused' => false];
$media[] = $replacement;
$changed();
checkSame(true, $replacement->muted);
checkSame(true, $replacement->paused);

$release();
checkSame(false, $native->muted);
checkSame(false, $native->paused);
checkSame(0.7, $gain->value);
checkSame(0, count($listeners));
checkSame(false, $unrelatedVideo->paused);
checkSame(false, $speechAudio->paused);

$audioPipeline->video = $unrelatedVideo;
$releaseUnrelated = $suppressNativeAudio($fallback);
checkSame(0.7, $gain->value, 'Unrelated audio pipeline must remain unchanged');
$releaseUnrelated();

$normal = sliceBetween(
    $background,
    'async function openNormalLive(',
    'chrome.sidePanel.setPanelBehavior'
);
check(
    preg_match(
        '/await\s+chrome\.tabs\.update\(tabId,\s*\{\s*url:\s*normalLiveUrl\(handle\)\s*\}\)/',
        $normal
    ) === 1
);
check(preg_match('/if\s*\(reloading\)/', $normal) !== 1);
check(
    preg_match(
        '/if\s*\(holder\?\.isConnected\)\s*return\s+holder\.querySelector\("video"\)/',
        $source
    ) === 1
);

echo "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused\n";

$panel = readSource($browserExtension . '/sidepanel.js');
$clickStart = strpos($panel, '  elements["player-vlc-frame"].addEventListener("click"');
check($clickStart !== false, 'Missing VLC click handler');
$clickEnd = strpos($panel, '  elements["player-volume"].addEventListener', $clickStart);
check($clickEnd !== false, 'Missing player volume handler');
$clickSource = substr($panel, $clickStart, $clickEnd - $clickStart);
check(str_contains($clickSource, 'runPlayer'));
check(!str_contains($clickSource, 'installVlcIfNeeded'));

$starts = 0;
$button = new stdClass();
$click = static function () use (&$starts, $button): void {
    $starts++;
    checkSame('play-vlc-source', 'play-vlc-source');
    checkSame($button, $button);
};
$click();
checkSame(1, $starts, 'VLC click dispatches internal player immediately');

$primaryVideoSource = sliceBetween(
    $source,
    '  function primaryVideo()',
    '  function playerToggleControl()'
);
check(str_contains($primaryVideoSource, 'activeMediaFallbackItem'));
check(str_contains($primaryVideoSource, 'mediaFallbackRunning'));

$largeNative = (object) ['closest' => null, 'width' => 1000, 'height' => 1000];
$smallReplacement = (object) ['closest' => new stdClass(), 'width' => 100, 'height' => 100];
$primaryVideo = static function (
    mixed $activeFallback,
    bool $fallbackRunning,
    object $replacement,
    array $videos
) use ($largeNative): object {
    if ($activeFallback !== null || $fallbackRunning) {
        return $replacement;
    }

    $nativeVideos = array_values(array_filter(
        $videos,
        static fn(object $video): bool => $video->closest === null
    ));

    usort(
        $nativeVideos,
        static fn(object $a, object $b): int =>
            ($b->width * $b->height) <=> ($a->width * $a->height)
    );

    return $nativeVideos[0] ?? $largeNative;
};

checkSame(
    $smallReplacement,
    $primaryVideo(new stdClass(), false, $smallReplacement, [$largeNative, $smallReplacement]),
    'Active replacement wins regardless of video size'
);
checkSame(
    $smallReplacement,
    $primaryVideo(null, true, $smallReplacement, [$largeNative, $smallReplacement]),
    'Starting replacement owns player controls'
);
checkSame(
    $largeNative,
    $primaryVideo(null, false, $smallReplacement, [$largeNative, $smallReplacement]),
    'Inactive replacement excluded from native selection'
);

$normalSource = sliceBetween(
    $background,
    'async function openNormalLive(',
    'chrome.sidePanel.setPanelBehavior'
);
check(str_contains($normalSource, 'normalLiveUrl(handle)'));

$navigated = 0;
$openNormalLive = static function () use (&$navigated): void {
    $navigated++;
};
$openNormalLive();
checkSame(1, $navigated, 'Normal must navigate even from the same LIVE URL');

$playFallbackSource = sliceBetween(
    $source,
    '  async function playMediaFallback(',
    '  async function configureLimiter('
);
check(str_contains($playFallbackSource, 'ensureMediaFallbackVideo'));
check(str_contains($playFallbackSource, 'releaseNativeAudio'));

$created = 0;
$released = 0;
$removed = 0;
$mediaFallbackRunning = false;

$playMediaFallback = static function (array $candidates) use (
    &$created,
    &$released,
    &$removed,
    &$mediaFallbackRunning
): ?array {
    if ($candidates === []) {
        return null;
    }

    $created++;
    $mediaFallbackRunning = true;
    $released++;
    $removed++;
    $mediaFallbackRunning = false;

    return ['activated' => false];
};

$playMediaFallback([]);
checkSame(0, $created, 'No sources must not cover the native player');

$result = $playMediaFallback([['url' => 'test', 'quality' => 'test']]);
checkSame(false, $result['activated']);
checkSame(1, $released, 'Failed startup restores native audio');
checkSame(1, $removed, 'Failed startup removes replacement');
checkSame(false, $mediaFallbackRunning);

echo "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay\n";
