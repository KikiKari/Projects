<?php
// abstraction-provenance: {"artifact_sha256": "9c1e6e00c6fae74b5db56cc87e8df6cf5436d35c6dcbe032d6871c7b7ed26a7e", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "php"}
// test_vlc_switch.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Simulating Node.js modules and functions in PHP

class Map {
    private $data = [];

    public function set($key, $value) {
        $this->data[$key] = $value;
    }

    public function get($key) {
        return $this->data[$key] ?? null;
    }

    public function delete($key) {
        unset($this->data[$key]);
    }

    public function size() {
        return count($this->data);
    }
}

class Assert {
    public static function equal($actual, $expected, $message = '') {
        if ($actual !== $expected) {
            throw new Exception("Assertion failed: " . ($message ?: "Expected $expected, got $actual"));
        }
    }

    public static function match($string, $pattern) {
        if (!preg_match($pattern, $string)) {
            throw new Exception("Pattern not found: $pattern");
        }
    }

    public static function doesNotMatch($string, $pattern) {
        if (preg_match($pattern, $string)) {
            throw new Exception("Pattern should not match: $pattern");
        }
    }
}

function readFileSync($path) {
    return file_get_contents($path);
}

function joinPaths(...$paths) {
    return implode(DIRECTORY_SEPARATOR, $paths);
}

// Main test logic
try {
    $dir = __DIR__;
    $source = readFileSync(joinPaths($dir, '..', 'browser-extension', 'content.js'));
    $listeners = new Map();
    $native = (object)['muted' => false, 'paused' => false, 'pause' => function() { $this->paused = true; }, 'play' => function() { $this->paused = false; return new Promise(); }];
    $fallback = (object)['muted' => false, 'paused' => false];
    $media = [$native, $fallback];
    $unrelatedVideo = clone $native;
    $speechAudio = clone $native;
    $surface = (object)['querySelectorAll' => function($selector) use ($media) { Assert::equal($selector, 'video'); return $media; }];
    $fallback->closest = function() use ($surface) { return (object)['parentElement' => $surface]; };
    $gain = (object)['value' => 0.7];
    $changed = null;

    // Mocking VM context
    $context = [
        'audioPipeline' => (object)['video' => $native, 'outputGain' => (object)['gain' => &$gain->value]],
        'document' => (object)[
            'querySelectorAll' => function() { throw new Exception('Must not globally suppress page media'); },
            'documentElement' => (object)[],
            'addEventListener' => function($name, $fn) use ($listeners) { $listeners->set($name, $fn); },
            'removeEventListener' => function($name) use ($listeners) { $listeners->delete($name); }
        ],
        'MutationObserver' => new class($changed) {
            public $callback;
            public function __construct(&$callback) { $this->callback = &$callback; }
            public function observe() {}
            public function disconnect() {}
        }
    ];

    // Extract and run relevant code from content.js
    $start = strpos($source, '  function suppressNativeAudio(');
    $end = strpos($source, '  async function playMediaFallback(');
    eval(substr($source, $start, $end - $start));

    $release = $context['suppressNativeAudio']($fallback);
    Assert::equal($native->muted, true);
    Assert::equal($native->paused, true);
    Assert::equal($gain->value, 0);
    Assert::equal($fallback->muted, false);
    Assert::equal($fallback->paused, false);

    $native->paused = false;
    $listeners->get('play')();
    Assert::equal($native->paused, true);

    $replacement = (object)['muted' => false, 'paused' => false];
    $media[] = $replacement;
    $changed();
    Assert::equal($replacement->muted, true);
    Assert::equal($replacement->paused, true);

    $release();
    Assert::equal($native->muted, false);
    Assert::equal($native->paused, false);
    Assert::equal($gain->value, 0.7);
    Assert::equal($listeners->size(), 0);
    Assert::equal($unrelatedVideo->paused, false);
    Assert::equal($speechAudio->paused, false);

    $context['audioPipeline']->video = $unrelatedVideo;
    $releaseUnrelated = $context['suppressNativeAudio']($fallback);
    Assert::equal($gain->value, 0.7, 'Unrelated audio pipeline must remain unchanged');
    $releaseUnrelated();

    $background = readFileSync(joinPaths($dir, '..', 'browser-extension', 'background.js'));
    $normalStart = strpos($background, 'async function openNormalLive(');
    $normalEnd = strpos($background, 'chrome.sidePanel.setPanelBehavior');
    $normal = substr($background, $normalStart, $normalEnd - $normalStart);

    Assert::match($normal, '/await chrome\.tabs\.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)/');
    Assert::doesNotMatch($normal, '/if \(reloading\)/');
    Assert::match($source, '/if \(holder\?\.isConnected\) return holder\.querySelector\("video"\)/');

    echo "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused\n";

    // Exercise switch functionality
    exerciseSwitch();

} catch (Exception $e) {
    echo "FAIL: " . $e->getMessage() . "\n";
    exit(1);
}

function exerciseSwitch() {
    global $dir;
    $panel = readFileSync(joinPaths($dir, '..', 'browser-extension', 'sidepanel.js'));
    $clickStart = strpos($panel, '  elements["player-vlc-frame"].addEventListener("click"');
    $clickEnd = strpos($panel, '  elements["player-volume"].addEventListener', $clickStart);
    
    $click = null;
    $starts = 0;
    $button = (object)['addEventListener' => function($event, $fn) use (&$click) { $click = $fn; }];
    
    $panelContext = [
        'elements' => ['player-vlc-frame' => $button],
        'installVlcIfNeeded' => function() { throw new Exception('Internal replacement must not wait for desktop installation'); },
        'runPlayer' => function($action, $target) use (&$starts) { 
            Assert::equal($action, 'play-vlc-source'); 
            Assert::equal($target, $button); 
            $starts++; 
        }
    ];
    
    eval(substr($panel, $clickStart, $clickEnd - $clickStart));
    $click();
    Assert::equal($starts, 1, 'VLC click dispatches internal player immediately');
    
    $largeNative = (object)[
        'closest' => function() { return null; },
        'getBoundingClientRect' => function() { return (object)['width' => 1000, 'height' => 1000]; }
    ];
    $smallReplacement = (object)[
        'closest' => function() { return (object)[]; },
        'getBoundingClientRect' => function() { return (object)['width' => 100, 'height' => 100]; }
    ];
    
    $selection = [
        'activeMediaFallbackItem' => (object)[],
        'mediaFallbackRunning' => false,
        'document' => (object)[
            'querySelector' => function() use ($smallReplacement) { return $smallReplacement; },
            'querySelectorAll' => function() use ($largeNative, $smallReplacement) { return [$largeNative, $smallReplacement]; }
        ]
    ];
    
    $primaryVideoStart = strpos($GLOBALS['source'], '  function primaryVideo()');
    $primaryVideoEnd = strpos($GLOBALS['source'], '  function playerToggleControl()');
    eval(substr($GLOBALS['source'], $primaryVideoStart, $primaryVideoEnd - $primaryVideoStart));
    
    Assert::equal($selection['primaryVideo'](), $smallReplacement, 'Active replacement wins regardless of video size');
    $selection['activeMediaFallbackItem'] = null;
    $selection['mediaFallbackRunning'] = true;
    Assert::equal($selection['primaryVideo'](), $smallReplacement, 'Starting replacement owns player controls');
    $selection['mediaFallbackRunning'] = false;
    Assert::equal($selection['primaryVideo'](), $largeNative, 'Inactive replacement excluded from native selection');
    
    $navigated = 0;
    $ctx = [
        'chrome' => (object)[
            'tabs' => (object)[
                'get' => function() { return (object)['url' => 'https://www.tiktok.com/@test/live']; },
                'update' => function() use (&$navigated) { $navigated++; }
            ]
        ],
        'getState' => function() { return (object)[]; },
        'pageHandle' => function() { return 'test'; },
        'cancelEmbedSession' => function() {},
        'cancelRecoveryForModeChange' => function() {},
        'closeEmbedChatSource' => function() {},
        'armLiveTab' => function() {},
        'normalLiveUrl' => function() { return 'https://www.tiktok.com/@test/live'; }
    ];
    
    eval($GLOBALS['normal']);
    $ctx['openNormalLive'](1);
    Assert::equal($navigated, 1, 'Normal must navigate even from the same LIVE URL');
    
    $released = 0;
    $removed = 0;
    $created = 0;
    $video = (object)[
        'pause' => function() {},
        'removeAttribute' => function() {},
        'load' => function() {}
    ];
    
    $player = [
        'mediaFallbackRunning' => false,
        'mediaFallbackPageUrl' => 'live',
        'location' => (object)['href' => 'live'],
        'attemptedMediaFallbackUrls' => [],
        'activeMediaFallbackItem' => null,
        'releaseNativeAudio' => null,
        'mediaFallbackCandidates' => function($x) { return $x; },
        'mediaFallbackKey' => function($x) { return $x->url; },
        'ensureMediaFallbackVideo' => function() use (&$created, $video) { $created++; return $video; },
        'suppressNativeAudio' => function() use (&$released) { return function() use (&$released) { $released++; }; },
        'setMediaFallbackStatus' => function() {},
        'destroyMediaFallbackPlayer' => function() {},
        'tryMediaUrl' => function() { return (object)['ok' => false, 'reason' => 'test failure']; },
        'getPlayerState' => function() { return (object)[]; },
        'document' => (object)['getElementById' => function() { return (object)['remove' => function() use (&$removed) { $removed++; }]; }]
    ];
    
    $playMediaFallbackStart = strpos($GLOBALS['source'], '  async function playMediaFallback(');
    $playMediaFallbackEnd = strpos($GLOBALS['source'], '  async function configureLimiter(');
    eval(substr($GLOBALS['source'], $playMediaFallbackStart, $playMediaFallbackEnd - $playMediaFallbackStart));
    
    $player['playMediaFallback']([]);
    Assert::equal($created, 0, 'No sources must not cover the native player');
    
    $result = $player['playMediaFallback']([(object)['url' => 'test', 'quality' => 'test']]);
    Assert::equal($result->activated, false);
    Assert::equal($released, 1, 'Failed startup restores native audio');
    Assert::equal($removed, 1, 'Failed startup removes replacement');
    Assert::equal($player['mediaFallbackRunning'], false);
    
    echo "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay\n";
}

class Promise {
    public function __construct() {}
}
?>
