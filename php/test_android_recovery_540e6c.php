<?php
// abstraction-provenance: {"artifact_sha256": "874f5141d82d4de2456f23db5124fb2090f61fbc43fc2521922c5bb2f89884af", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "php"}
// test_android_recovery.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

function expectSame(mixed $expected, mixed $actual, string $message = ''): void
{
    if ($expected !== $actual) {
        throw new RuntimeException(
            ($message !== '' ? $message . ': ' : '')
            . 'expected ' . var_export($expected, true)
            . ', got ' . var_export($actual, true)
        );
    }
}

function expectTrue(bool $condition, string $message = 'Assertion failed'): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function rawDirectory(): string
{
    $path = realpath(__DIR__ . '/../../mobile/android/app/src/main/res/raw');
    if ($path === false) {
        throw new RuntimeException('Android raw resource directory not found');
    }
    return $path;
}

function iosDirectory(): string
{
    $path = realpath(__DIR__ . '/../../mobile/ios/Resources');
    if ($path === false) {
        throw new RuntimeException('iOS resources directory not found');
    }
    return $path;
}

function browserDirectory(): string
{
    $path = realpath(__DIR__ . '/../browser-extension');
    if ($path === false) {
        throw new RuntimeException('Browser extension directory not found');
    }
    return $path;
}

function runScenario(bool $ios, array $actions): array
{
    $nodeScript = <<<'JS'
const fs = require('node:fs');
const vm = require('node:vm');

const input = JSON.parse(fs.readFileSync(0, 'utf8'));
let now = 10000;
let plays = 0;
let seq = 0;
const timers = new Map();
const intervals = [];
const listeners = {};
const events = [];

const video = {
  clientWidth: 100,
  clientHeight: 100,
  currentTime: 1,
  paused: false,
  ended: false,
  readyState: 4,
  dataset: {},
  addEventListener(n, f) { listeners[n] = f; },
  play: async () => { plays++; },
  textTracks: []
};

const root = {
  location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
  crypto: {
    randomUUID: () => `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
  },
  Date: class extends Date {
    static now() { return now; }
  },
  document: {
    scripts: [],
    body: { innerText: '' },
    querySelectorAll: s => s === 'video' ? [video] : [],
    querySelector: () => null
  },
  tlcBridge: { postMessage: s => events.push(JSON.parse(s)) },
  addEventListener(n, f) { listeners[n] = f; },
  postMessage(m) { events.push(m); },
  setInterval: f => { intervals.push(f); return intervals.length; },
  clearInterval() {},
  setTimeout: (f, ms) => {
    const id = ++seq;
    timers.set(id, { f, at: now + ms });
    return id;
  },
  clearTimeout: id => timers.delete(id)
};

if (input.ios) {
  delete root.tlcBridge;
  root.webkit = {
    messageHandlers: {
      tlcBridge: { postMessage: m => events.push(m) }
    }
  };
}

root.top = root;
vm.runInNewContext(
  fs.readFileSync(input.raw + '/android_recovery.js', 'utf8'),
  root
);

function dispatch(data) {
  listeners.message({
    source: vm.runInNewContext('globalThis', root),
    origin: root.location.origin,
    data: { source: 'tiktok-live-companion', ...data }
  });
}

function tick(ms) {
  now += ms;
  for (const f of intervals) f();
  for (const [id, timer] of [...timers]) {
    if (timer.at <= now) {
      timers.delete(id);
      timer.f();
    }
  }
}

function snapshot() {
  return JSON.parse(JSON.stringify({
    plays,
    path: root.location.pathname,
    currentTime: video.currentTime,
    timers: timers.size,
    events
  }));
}

const snapshots = [];
for (const action of input.actions) {
  switch (action.type) {
    case 'command':
      root.TLC_MOBILE_RECOVERY.command(action.name, action.payload || {});
      break;
    case 'recover':
      root.TLC_MOBILE_RECOVERY.recover(action.reason);
      break;
    case 'dispatch':
      dispatch(action.data);
      break;
    case 'tick':
      tick(action.ms);
      break;
    case 'set-time':
      video.currentTime = action.value;
      break;
    default:
      throw new Error(`Unknown action: ${action.type}`);
  }
  snapshots.push(snapshot());
}

process.stdout.write(JSON.stringify(snapshots));
JS;

    $payload = json_encode(
        [
            'ios' => $ios,
            'raw' => rawDirectory(),
            'actions' => $actions,
        ],
        JSON_THROW_ON_ERROR
    );

    $process = proc_open(
        ['node', '-e', $nodeScript],
        [
            0 => ['pipe', 'r'],
            1 => ['pipe', 'w'],
            2 => ['pipe', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        throw new RuntimeException('Could not start Node.js');
    }

    fwrite($pipes[0], $payload);
    fclose($pipes[0]);

    $stdout = stream_get_contents($pipes[1]);
    fclose($pipes[1]);

    $stderr = stream_get_contents($pipes[2]);
    fclose($pipes[2]);

    $status = proc_close($process);
    if ($status !== 0) {
        throw new RuntimeException('Node.js scenario failed: ' . $stderr);
    }

    return json_decode($stdout, true, 512, JSON_THROW_ON_ERROR);
}

function eventsOfType(array $snapshot, string $type): array
{
    return array_values(array_filter(
        $snapshot['events'],
        static fn(array $event): bool => ($event['type'] ?? null) === $type
    ));
}

$tests = [];

$tests['player recovery waits configured interval once and never touches navigation'] = static function (): void {
    $snapshots = runScenario(false, [
        ['type' => 'command', 'name' => 'set-auto-reconnect', 'payload' => ['enabled' => true, 'delaySeconds' => 3]],
        ['type' => 'recover', 'reason' => 'stalled'],
        ['type' => 'tick', 'ms' => 2999],
        ['type' => 'tick', 'ms' => 1],
    ]);

    expectSame(1, $snapshots[1]['timers']);
    expectSame(0, $snapshots[2]['plays']);
    expectSame(1, $snapshots[3]['plays']);
    expectSame('/@creator/live', $snapshots[3]['path']);
};

$tests['user pause and VLC cancel pending recovery'] = static function (): void {
    foreach (['pause', 'set-vlc-active'] as $command) {
        $snapshots = runScenario(false, [
            ['type' => 'command', 'name' => 'set-auto-reconnect', 'payload' => ['enabled' => true]],
            ['type' => 'recover', 'reason' => 'stalled'],
            ['type' => 'command', 'name' => $command, 'payload' => ['active' => true]],
            ['type' => 'tick', 'ms' => 4000],
        ]);
        expectSame(0, $snapshots[3]['plays']);
    }
};

$tests['media progress cancels attempt without replacing media'] = static function (): void {
    $snapshots = runScenario(false, [
        ['type' => 'command', 'name' => 'set-auto-reconnect', 'payload' => ['enabled' => true]],
        ['type' => 'recover', 'reason' => 'waiting'],
        ['type' => 'set-time', 'value' => 2],
        ['type' => 'tick', 'ms' => 3000],
    ]);

    expectSame(0, $snapshots[3]['plays']);
};

$tests['caption websocket activity expires independently from menu'] = static function (): void {
    $snapshots = runScenario(false, [
        [
            'type' => 'dispatch',
            'data' => [
                'type' => 'caption',
                'caption' => ['contents' => [['lang' => 'de', 'text' => 'test']]],
            ],
        ],
        ['type' => 'tick', 'ms' => 16000],
    ]);

    $initialEvents = eventsOfType($snapshots[0], 'caption-state');
    expectTrue(count($initialEvents) > 0);
    expectSame(true, $initialEvents[count($initialEvents) - 1]['payload']['websocket']);

    $expiredEvents = eventsOfType($snapshots[1], 'caption-state');
    expectTrue(count($expiredEvents) > 0);
    $event = $expiredEvents[count($expiredEvents) - 1];
    expectSame(false, $event['payload']['websocket']);
    expectSame(15000, $event['payload']['activityTtlMs']);
};

$tests['Android uses byte-identical browser controller and protocol parser'] = static function (): void {
    $pairs = [
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'hook.js'],
        ['proto_main.js', 'proto-main.js'],
    ];

    foreach ($pairs as [$mobile, $browser]) {
        $mobileContents = file_get_contents(rawDirectory() . '/' . $mobile);
        $browserContents = file_get_contents(browserDirectory() . '/' . $browser);
        expectTrue($mobileContents !== false && $browserContents !== false);
        expectSame($mobileContents, $browserContents, $mobile . ' and ' . $browser);
    }
};

$tests['iOS WebKit bridge receives correlated recovery observations'] = static function (): void {
    $snapshots = runScenario(true, [
        ['type' => 'tick', 'ms' => 1000],
        [
            'type' => 'dispatch',
            'data' => ['type' => 'caption', 'caption' => ['text' => 'ios-caption']],
        ],
    ]);

    $observations = eventsOfType($snapshots[0], 'player-observation');
    expectTrue(count($observations) > 0, 'Expected a player observation');
    $observation = $observations[0];
    expectSame('top', $observation['payload']['frameKind']);
    expectTrue(
        preg_match('/^[a-f0-9-]{36}$/', $observation['payload']['documentId']) === 1,
        'Expected a UUID document ID'
    );

    $captions = eventsOfType($snapshots[1], 'caption');
    expectTrue(count($captions) > 0, 'Expected an iOS caption event');
    expectSame('ios-caption', $captions[count($captions) - 1]['payload']['text']);
};

$tests['iOS and Android inject identical recovery implementations'] = static function (): void {
    $pairs = [
        ['android_recovery.js', 'mobile-recovery.js'],
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'recovery-hook.js'],
        ['export_privacy.js', 'export-privacy.js'],
        ['proto_main.js', 'proto-main.js'],
        ['content_core.js', 'content-core.js'],
    ];

    foreach ($pairs as [$android, $ios]) {
        $androidContents = file_get_contents(rawDirectory() . '/' . $android);
        $iosContents = file_get_contents(iosDirectory() . '/' . $ios);
        expectTrue($androidContents !== false && $iosContents !== false);
        expectSame($androidContents, $iosContents, $android . ' and ' . $ios);
    }
};

$tests['Connection off stops Companion chat delivery, on resumes without touching player'] = static function (): void {
    foreach ([false, true] as $ios) {
        $snapshots = runScenario($ios, [
            ['type' => 'command', 'name' => 'set-connection', 'payload' => ['enabled' => false]],
            [
                'type' => 'dispatch',
                'data' => [
                    'type' => 'chat-message',
                    'chatMessage' => ['content' => 'hidden from Companion'],
                ],
            ],
            ['type' => 'command', 'name' => 'set-connection', 'payload' => ['enabled' => true]],
            [
                'type' => 'dispatch',
                'data' => [
                    'type' => 'chat-message',
                    'chatMessage' => ['content' => 'visible'],
                ],
            ],
        ]);

        expectSame(0, count(eventsOfType($snapshots[1], 'chat')));
        expectSame(1, count(eventsOfType($snapshots[3], 'chat')));
        expectSame(0, $snapshots[3]['plays']);
    }
};

$failures = 0;
foreach ($tests as $name => $test) {
    try {
        $test();
        echo "ok - {$name}\n";
    } catch (Throwable $error) {
        $failures++;
        fwrite(STDERR, "not ok - {$name}\n{$error->getMessage()}\n");
    }
}

if ($failures > 0) {
    exit(1);
}
