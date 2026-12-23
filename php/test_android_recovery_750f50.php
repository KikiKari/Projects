<?php
// abstraction-provenance: {"artifact_sha256": "61d5e6fdcc1a851bf1f4c172a29a982a6648a12847aa152687b9c9bf491d42a6", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "php"}
// test_android_recovery.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
$baseDir = dirname(__DIR__, 2);
$rawDir = getenv('TLC_ANDROID_ROOT') ?: $baseDir;
$rawDir .= '/mobile/android/app/src/main/res/raw';

$nodeRunner = <<<'JS'
const readline = require('node:readline');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

const raw = process.argv[2];
const sessions = new Map();
let nextSession = 0;

function setup(ios) {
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
    addEventListener(n, f) {
      listeners[n] = f;
    },
    play: async () => {
      plays++;
    },
    textTracks: []
  };

  const root = {
    location: {
      origin: 'https://www.tiktok.com',
      pathname: '/@creator/live'
    },
    crypto: {
      randomUUID: () =>
        `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
    },
    Date: class extends Date {
      static now() {
        return now;
      }
    },
    document: {
      addEventListener(n, f) {
        listeners[n] = f;
      },
      scripts: [],
      body: {
        innerText: ''
      },
      querySelectorAll: s => s === 'video' ? [video] : [],
      querySelector: () => null
    },
    tlcBridge: {
      postMessage: s => events.push(JSON.parse(s))
    },
    addEventListener(n, f) {
      listeners[n] = f;
    },
    postMessage(m) {
      events.push(m);
    },
    setInterval: f => {
      intervals.push(f);
      return intervals.length;
    },
    clearInterval() {},
    setTimeout: (f, ms) => {
      const id = ++seq;
      timers.set(id, { f, at: now + ms });
      return id;
    },
    clearTimeout: id => timers.delete(id)
  };

  if (ios) {
    delete root.tlcBridge;
    root.webkit = {
      messageHandlers: {
        tlcBridge: {
          postMessage: m => events.push(m)
        }
      }
    };
  }

  root.top = root;
  vm.runInNewContext(
    fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'),
    root
  );

  return {
    dispatch(data) {
      listeners.message({
        source: vm.runInNewContext('globalThis', root),
        origin: root.location.origin,
        data: {
          source: 'tiktok-live-companion',
          ...data
        }
      });
    },
    command(name, payload) {
      root.TLC_MOBILE_RECOVERY.command(name, payload);
    },
    recover(reason) {
      root.TLC_MOBILE_RECOVERY.recover(reason);
    },
    tick(ms) {
      now += ms;
      for (const f of intervals) f();
      for (const [id, timer] of [...timers]) {
        if (timer.at <= now) {
          timers.delete(id);
          timer.f();
        }
      }
    },
    snapshot() {
      return {
        plays,
        timers: timers.size,
        pathname: root.location.pathname,
        events,
        currentTime: video.currentTime
      };
    },
    setCurrentTime(value) {
      video.currentTime = value;
    }
  };
}

function respond(value) {
  process.stdout.write(JSON.stringify({ ok: true, value }) + '\n');
}

const input = readline.createInterface({ input: process.stdin });
input.on('line', line => {
  try {
    const request = JSON.parse(line);
    let value;
    if (request.op === 'create') {
      const id = String(++nextSession);
      sessions.set(id, setup(request.ios));
      value = id;
    } else {
      const session = sessions.get(request.id);
      if (!session) throw new Error('Unknown session');
      switch (request.op) {
        case 'dispatch':
          session.dispatch(request.data);
          value = null;
          break;
        case 'command':
          session.command(request.name, request.payload);
          value = null;
          break;
        case 'recover':
          session.recover(request.reason);
          value = null;
          break;
        case 'tick':
          session.tick(request.ms);
          value = null;
          break;
        case 'setCurrentTime':
          session.setCurrentTime(request.value);
          value = null;
          break;
        case 'snapshot':
          value = session.snapshot();
          break;
        default:
          throw new Error(`Unknown operation: ${request.op}`);
      }
    }
    respond(value);
  } catch (error) {
    process.stdout.write(JSON.stringify({
      ok: false,
      error: String(error && error.stack || error)
    }) + '\n');
  }
});
JS;

$runnerFile = tempnam(sys_get_temp_dir(), 'php_android_recovery_');
file_put_contents($runnerFile, $nodeRunner);

$process = proc_open(
    ['node', $runnerFile, $rawDir],
    [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'r'],
        2 => ['pipe', 'w']
    ],
    $pipes
);

if (!is_resource($process)) {
    @unlink($runnerFile);
    throw new RuntimeException('Unable to start Node.js test runtime');
}

stream_set_blocking($pipes[1], true);
stream_set_blocking($pipes[2], true);

register_shutdown_function(static function () use (&$process, &$pipes, $runnerFile): void {
    if (is_resource($process)) {
        foreach ($pipes as $pipe) {
            if (is_resource($pipe)) {
                fclose($pipe);
            }
        }
        proc_close($process);
    }
    @unlink($runnerFile);
});

function nodeRequest(array $request): mixed
{
    global $pipes;

    $encoded = json_encode($request, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    if ($encoded === false || fwrite($pipes[0], $encoded . "\n") === false) {
        throw new RuntimeException('Unable to communicate with Node.js test runtime');
    }

    $line = fgets($pipes[1]);
    if ($line === false) {
        $error = stream_get_contents($pipes[2]);
        throw new RuntimeException('Node.js test runtime stopped: ' . $error);
    }

    $response = json_decode($line, true);
    if (!is_array($response) || empty($response['ok'])) {
        throw new RuntimeException($response['error'] ?? 'Invalid response from Node.js test runtime');
    }

    return $response['value'] ?? null;
}

function setup(bool $ios = false): string
{
    return nodeRequest(['op' => 'create', 'ios' => $ios]);
}

function dispatchMessage(string $session, array $data): void
{
    nodeRequest(['op' => 'dispatch', 'id' => $session, 'data' => $data]);
}

function command(string $session, string $name, array $payload = []): void
{
    nodeRequest([
        'op' => 'command',
        'id' => $session,
        'name' => $name,
        'payload' => (object)$payload
    ]);
}

function recover(string $session, string $reason): void
{
    nodeRequest(['op' => 'recover', 'id' => $session, 'reason' => $reason]);
}

function tick(string $session, int $milliseconds): void
{
    nodeRequest(['op' => 'tick', 'id' => $session, 'ms' => $milliseconds]);
}

function setCurrentTime(string $session, int|float $time): void
{
    nodeRequest(['op' => 'setCurrentTime', 'id' => $session, 'value' => $time]);
}

function snapshot(string $session): array
{
    return nodeRequest(['op' => 'snapshot', 'id' => $session]);
}

function expectSame(mixed $expected, mixed $actual, string $message = ''): void
{
    if ($expected !== $actual) {
        throw new RuntimeException(
            ($message !== '' ? $message . ': ' : '') .
            'expected ' . var_export($expected, true) .
            ', got ' . var_export($actual, true)
        );
    }
}

function expectTrue(bool $condition, string $message = 'Expected condition to be true'): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function expectMatch(string $pattern, string $value, string $message = ''): void
{
    if (preg_match($pattern, $value) !== 1) {
        throw new RuntimeException($message !== '' ? $message : "Value did not match pattern: {$pattern}");
    }
}

function eventList(array $state, string $type): array
{
    return array_values(array_filter(
        $state['events'],
        static fn(array $event): bool => ($event['type'] ?? null) === $type
    ));
}

$tests = [];

$tests[] = [
    'player recovery waits configured interval once and never touches navigation',
    static function (): void {
        $session = setup();
        command($session, 'set-auto-reconnect', ['enabled' => true, 'delaySeconds' => 3]);
        recover($session, 'stalled');
        expectSame(1, snapshot($session)['timers']);
        tick($session, 2999);
        expectSame(0, snapshot($session)['plays']);
        tick($session, 1);
        $state = snapshot($session);
        expectSame(1, $state['plays']);
        expectSame('/@creator/live', $state['pathname']);
    }
];

$tests[] = [
    'user pause and VLC cancel pending recovery',
    static function (): void {
        foreach (['pause', 'set-vlc-active'] as $name) {
            $session = setup();
            command($session, 'set-auto-reconnect', ['enabled' => true]);
            recover($session, 'stalled');
            command($session, $name, ['active' => true]);
            tick($session, 4000);
            expectSame(0, snapshot($session)['plays']);
        }
    }
];

$tests[] = [
    'media progress cancels attempt without replacing media',
    static function (): void {
        $session = setup();
        command($session, 'set-auto-reconnect', ['enabled' => true]);
        recover($session, 'waiting');
        setCurrentTime($session, 2);
        tick($session, 3000);
        expectSame(0, snapshot($session)['plays']);
    }
];

$tests[] = [
    'caption websocket activity expires independently from menu',
    static function (): void {
        $session = setup();
        dispatchMessage($session, [
            'type' => 'caption',
            'caption' => ['contents' => [['lang' => 'de', 'text' => 'test']]]
        ]);
        $captions = eventList(snapshot($session), 'caption-state');
        expectSame(true, $captions[count($captions) - 1]['payload']['websocket']);
        tick($session, 16000);
        $captions = eventList(snapshot($session), 'caption-state');
        $event = $captions[count($captions) - 1];
        expectSame(false, $event['payload']['websocket']);
        expectSame(15000, $event['payload']['activityTtlMs']);
    }
];

$tests[] = [
    'Android uses byte-identical browser controller and protocol parser',
    static function () use ($rawDir, $baseDir): void {
        $browserRoot = getenv('TLC_BROWSER_ROOT') ?: $baseDir;
        $browserDir = $browserRoot . '/plugin-source/browser-extension';

        foreach ([
            ['hook_recovery.js', 'hook-recovery.js'],
            ['recovery_hook.js', 'hook.js'],
            ['proto_main.js', 'proto-main.js']
        ] as [$mobile, $browser]) {
            $mobileBytes = file_get_contents($rawDir . '/' . $mobile);
            $browserBytes = file_get_contents($browserDir . '/' . $browser);
            expectTrue($mobileBytes !== false && $browserBytes !== false, "Unable to read {$mobile} or {$browser}");
            expectSame($browserBytes, $mobileBytes, "{$mobile} differs from {$browser}");
        }
    }
];

$tests[] = [
    'iOS WebKit bridge receives correlated recovery observations',
    static function (): void {
        $session = setup(true);
        tick($session, 1000);
        $state = snapshot($session);
        $observations = eventList($state, 'player-observation');
        expectTrue(count($observations) > 0);
        $event = $observations[0];
        expectSame('top', $event['payload']['frameKind']);
        expectMatch('/^[a-f0-9-]{36}$/', $event['payload']['documentId']);

        dispatchMessage($session, [
            'type' => 'caption',
            'caption' => ['text' => 'ios-caption']
        ]);
        $captions = eventList(snapshot($session), 'caption');
        expectSame('ios-caption', $captions[count($captions) - 1]['payload']['text']);
    }
];

$tests[] = [
    'iOS and Android inject identical recovery implementations',
    static function () use ($rawDir, $baseDir): void {
        $iosRoot = getenv('TLC_IOS_ROOT') ?: $baseDir;
        $iosDir = $iosRoot . '/mobile/ios/Resources';

        foreach ([
            ['android_recovery.js', 'mobile-recovery.js'],
            ['hook_recovery.js', 'hook-recovery.js'],
            ['recovery_hook.js', 'recovery-hook.js'],
            ['export_privacy.js', 'export-privacy.js'],
            ['proto_main.js', 'proto-main.js'],
            ['content_core.js', 'content-core.js']
        ] as [$android, $ios]) {
            $androidBytes = file_get_contents($rawDir . '/' . $android);
            $iosBytes = file_get_contents($iosDir . '/' . $ios);
            expectTrue($androidBytes !== false && $iosBytes !== false, "Unable to read {$android} or {$ios}");
            expectSame($iosBytes, $androidBytes, "{$android} differs from {$ios}");
        }
    }
];

$tests[] = [
    'Connection off stops Companion chat delivery, on resumes without touching player',
    static function (): void {
        foreach ([false, true] as $ios) {
            $session = setup($ios);
            command($session, 'set-connection', ['enabled' => false]);
            dispatchMessage($session, [
                'type' => 'chat-message',
                'chatMessage' => ['content' => 'hidden from Companion']
            ]);
            expectSame(0, count(eventList(snapshot($session), 'chat')));

            command($session, 'set-connection', ['enabled' => true]);
            dispatchMessage($session, [
                'type' => 'chat-message',
                'chatMessage' => ['content' => 'visible']
            ]);
            expectSame(1, count(eventList(snapshot($session), 'chat')));
            expectSame(0, snapshot($session)['plays']);
        }
    }
];

$failures = 0;
foreach ($tests as $index => [$name, $test]) {
    try {
        $test();
        echo 'ok ' . ($index + 1) . ' - ' . $name . PHP_EOL;
    } catch (Throwable $error) {
        $failures++;
        echo 'not ok ' . ($index + 1) . ' - ' . $name . PHP_EOL;
        echo '  ' . str_replace("\n", "\n  ", $error->getMessage()) . PHP_EOL;
    }
}

echo '1..' . count($tests) . PHP_EOL;
if ($failures > 0) {
    exit(1);
}
