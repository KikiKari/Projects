<?php
// abstraction-provenance: {"artifact_sha256": "6c4e2ef7726e8dd3f62a0af6d33e18846b79093edce138dd92da9c44454cdbf6", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "php"}
// test_android_recovery.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Mocking Node.js modules and functions
class MockTest {
    public static function test($name, $fn) {
        echo "Running test: $name\n";
        $fn();
        echo "Test passed: $name\n";
    }
}

class MockAssert {
    public static function equal($actual, $expected, $message = '') {
        if ($actual !== $expected) {
            throw new Exception("Assertion failed: $message. Expected $expected, got $actual");
        }
    }

    public static function ok($value, $message = '') {
        if (!$value) {
            throw new Exception("Assertion failed: $message");
        }
    }

    public static function match($value, $pattern, $message = '') {
        if (!preg_match($pattern, $value)) {
            throw new Exception("Assertion failed: $message. Value '$value' does not match pattern '$pattern'");
        }
    }
}

class MockFS {
    public static function readFileSync($path, $encoding = 'utf8') {
        return file_get_contents($path);
    }
}

class MockPath {
    public static function resolve(...$paths) {
        return realpath(implode(DIRECTORY_SEPARATOR, $paths));
    }

    public static function join(...$paths) {
        return implode(DIRECTORY_SEPARATOR, $paths);
    }
}

// Setup function
function setup($ios = false) {
    $now = 10000;
    $plays = 0;
    $seq = 0;
    $timers = [];
    $intervals = [];
    $listeners = [];
    $events = [];

    $video = (object)[
        'clientWidth' => 100,
        'clientHeight' => 100,
        'currentTime' => 1,
        'paused' => false,
        'ended' => false,
        'readyState' => 4,
        'dataset' => [],
        'addEventListener' => function($n, $f) use (&$listeners) {
            $listeners[$n] = $f;
        },
        'play' => function() use (&$plays) {
            $plays++;
            return new Promise(function($resolve) { $resolve(); });
        },
        'textTracks' => []
    ];

    $root = (object)[
        'location' => (object)['origin' => 'https://www.tiktok.com', 'pathname' => '/@creator/live'],
        'crypto' => (object)['randomUUID' => function() use (&$seq) {
            return '11111111-1111-1111-1111-' . str_pad(++$seq, 12, '0', STR_PAD_LEFT);
        }],
        'Date' => new class extends DateTime {
            public static function now() {
                global $now;
                return $now;
            }
        },
        'document' => (object)[
            'scripts' => [],
            'body' => (object)['innerText' => ''],
            'querySelectorAll' => function($s) use ($video) {
                return $s === 'video' ? [$video] : [];
            },
            'querySelector' => function() {
                return null;
            }
        ],
        'tlcBridge' => (object)['postMessage' => function($s) use (&$events) {
            $events[] = json_decode($s, true);
        }],
        'addEventListener' => function($n, $f) use (&$listeners) {
            $listeners[$n] = $f;
        },
        'postMessage' => function($m) use (&$events) {
            $events[] = $m;
        },
        'setInterval' => function($f) use (&$intervals) {
            $intervals[] = $f;
            return count($intervals);
        },
        'clearInterval' => function() {},
        'setTimeout' => function($f, $ms) use (&$seq, &$timers, &$now) {
            $id = ++$seq;
            $timers[$id] = ['f' => $f, 'at' => $now + $ms];
            return $id;
        },
        'clearTimeout' => function($id) use (&$timers) {
            unset($timers[$id]);
        }
    ];

    if ($ios) {
        unset($root->tlcBridge);
        $root->webkit = (object)['messageHandlers' => (object)['tlcBridge' => (object)['postMessage' => function($m) use (&$events) {
            $events[] = $m;
        }]]];
    }

    $root->top = $root;

    // Execute the script in the context of $root
    eval(MockFS::readFileSync(MockPath::join(realpath(__DIR__ . '/../../mobile/android/app/src/main/res/raw'), 'android_recovery.js')));

    return (object)[
        'dispatch' => function($data) use (&$listeners, $root) {
            $listeners['message']((object)['source' => $root, 'origin' => $root->location->origin, 'data' => array_merge(['source' => 'tiktok-live-companion'], $data)]);
        },
        'root' => $root,
        'video' => $video,
        'events' => &$events,
        'timers' => &$timers,
        'getPlays' => function() use (&$plays) {
            return $plays;
        },
        'tick' => function($ms) use (&$now, &$intervals, &$timers) {
            $now += $ms;
            foreach ($intervals as $f) {
                $f();
            }
            foreach ($timers as $id => $t) {
                if ($t['at'] <= $now) {
                    unset($timers[$id]);
                    $t['f']();
                }
            }
        },
        'api' => $root->TLC_MOBILE_RECOVERY
    ];
}

// Tests
MockTest::test('player recovery waits configured interval once and never touches navigation', function() {
    $s = setup();
    $s->api->command('set-auto-reconnect', ['enabled' => true, 'delaySeconds' => 3]);
    $s->api->recover('stalled');
    MockAssert::equal(count($s->timers), 1);
    $s->tick(2999);
    MockAssert::equal($s->getPlays(), 0);
    $s->tick(1);
    MockAssert::equal($s->getPlays(), 1);
    MockAssert::equal($s->root->location->pathname, '/@creator/live');
});

MockTest::test('user pause and VLC cancel pending recovery', function() {
    foreach (['pause', 'set-vlc-active'] as $cmd) {
        $s = setup();
        $s->api->command('set-auto-reconnect', ['enabled' => true]);
        $s->api->recover('stalled');
        $s->api->command($cmd, ['active' => true]);
        $s->tick(4000);
        MockAssert::equal($s->getPlays(), 0);
    }
});

MockTest::test('media progress cancels attempt without replacing media', function() {
    $s = setup();
    $s->api->command('set-auto-reconnect', ['enabled' => true]);
    $s->api->recover('waiting');
    $s->video->currentTime = 2;
    $s->tick(3000);
    MockAssert::equal($s->getPlays(), 0);
});

MockTest::test('caption websocket activity expires independently from menu', function() {
    $s = setup();
    $s->dispatch(['type' => 'caption', 'caption' => ['contents' => [['lang' => 'de', 'text' => 'test']]]]);
    $filteredEvents = array_filter($s->events, function($x) { return $x['type'] === 'caption-state'; });
    $lastEvent = end($filteredEvents);
    MockAssert::equal($lastEvent['payload']['websocket'], true);
    $s->tick(16000);
    $filteredEvents = array_filter($s->events, function($x) { return $x['type'] === 'caption-state'; });
    $lastEvent = end($filteredEvents);
    MockAssert::equal($lastEvent['payload']['websocket'], false);
    MockAssert::equal($lastEvent['payload']['activityTtlMs'], 15000);
});

MockTest::test('Android uses byte-identical browser controller and protocol parser', function() {
    $raw = realpath(__DIR__ . '/../../mobile/android/app/src/main/res/raw');
    foreach ([['hook_recovery.js', 'hook-recovery.js'], ['recovery_hook.js', 'hook.js'], ['proto_main.js', 'proto-main.js']] as $pair) {
        list($mobile, $browser) = $pair;
        MockAssert::equal(
            MockFS::readFileSync(MockPath::join($raw, $mobile)),
            MockFS::readFileSync(MockPath::resolve(__DIR__, '../browser-extension', $browser))
        );
    }
});

MockTest::test('iOS WebKit bridge receives correlated recovery observations', function() {
    $s = setup(true);
    $s->tick(1000);
    $event = null;
    foreach ($s->events as $x) {
        if ($x['type'] === 'player-observation') {
            $event = $x;
            break;
        }
    }
    MockAssert::ok($event);
    MockAssert::equal($event['payload']['frameKind'], 'top');
    MockAssert::match($event['payload']['documentId'], '/^[a-f0-9-]{36}$/');
    $s->dispatch(['type' => 'caption', 'caption' => ['text' => 'ios-caption']]);
    $filteredEvents = array_filter($s->events, function($x) { return $x['type'] === 'caption'; });
    $lastEvent = end($filteredEvents);
    MockAssert::equal($lastEvent['payload']['text'], 'ios-caption');
});

MockTest::test('iOS and Android inject identical recovery implementations', function() {
    $raw = realpath(__DIR__ . '/../../mobile/android/app/src/main/res/raw');
    $ios = realpath(__DIR__ . '/../../mobile/ios/Resources');
    foreach ([['android_recovery.js', 'mobile-recovery.js'], ['hook_recovery.js', 'hook-recovery.js'], ['recovery_hook.js', 'recovery-hook.js'], ['export_privacy.js', 'export-privacy.js'], ['proto_main.js', 'proto-main.js'], ['content_core.js', 'content-core.js']] as $pair) {
        list($a, $b) = $pair;
        MockAssert::equal(
            MockFS::readFileSync(MockPath::join($raw, $a)),
            MockFS::readFileSync(MockPath::join($ios, $b))
        );
    }
});

MockTest::test('Connection off stops Companion chat delivery, on resumes without touching player', function() {
    foreach ([false, true] as $ios) {
        $s = setup($ios);
        $s->api->command('set-connection', ['enabled' => false]);
        $s->dispatch(['type' => 'chat-message', 'chatMessage' => ['content' => 'hidden from Companion']]);
        MockAssert::equal(count(array_filter($s->events, function($e) { return $e['type'] === 'chat'; })), 0);
        $s->api->command('set-connection', ['enabled' => true]);
        $s->dispatch(['type' => 'chat-message', 'chatMessage' => ['content' => 'visible']]);
        MockAssert::equal(count(array_filter($s->events, function($e) { return $e['type'] === 'chat'; })), 1);
        MockAssert::equal($s->getPlays(), 0);
    }
});

?>
