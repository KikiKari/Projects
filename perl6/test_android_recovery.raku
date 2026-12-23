#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "5fd61f36d346f5e4b6b34c86f34e3e5749218ea2008780e3c4de8f9fef0ec500", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "perl6"}
# test_android_recovery.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

my $driver = q:to/JS/;
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

function setup(ios, raw) {
  let now = 10000, plays = 0, seq = 0;
  const timers = new Map(), intervals = [];
  const listeners = {}, events = [];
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
    Date: class extends Date { static now() { return now; } },
    document: {
      addEventListener(n, f) { listeners[n] = f; },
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

  if (ios) {
    delete root.tlcBridge;
    root.webkit = {
      messageHandlers: {
        tlcBridge: { postMessage: m => events.push(m) }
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
        data: { source: 'tiktok-live-companion', ...data }
      });
    },
    root,
    video,
    events,
    timers,
    get plays() { return plays; },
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
    api: root.TLC_MOBILE_RECOVERY
  };
}

const scenario = process.argv[1];
const raw = process.argv[2];
let result;

if (scenario === 'player-recovery') {
  const s = setup(false, raw);
  s.api.command('set-auto-reconnect', { enabled: true, delaySeconds: 3 });
  s.api.recover('stalled');
  const timerSize = s.timers.size;
  s.tick(2999);
  const playsAfter2999 = s.plays;
  s.tick(1);
  result = {
    timerSize,
    playsAfter2999,
    playsAfter3000: s.plays,
    pathname: s.root.location.pathname
  };
} else if (scenario === 'pause-and-vlc') {
  const plays = [];
  for (const cmd of ['pause', 'set-vlc-active']) {
    const s = setup(false, raw);
    s.api.command('set-auto-reconnect', { enabled: true });
    s.api.recover('stalled');
    s.api.command(cmd, { active: true });
    s.tick(4000);
    plays.push(s.plays);
  }
  result = { plays };
} else if (scenario === 'media-progress') {
  const s = setup(false, raw);
  s.api.command('set-auto-reconnect', { enabled: true });
  s.api.recover('waiting');
  s.video.currentTime = 2;
  s.tick(3000);
  result = { plays: s.plays };
} else if (scenario === 'caption-expiry') {
  const s = setup(false, raw);
  s.dispatch({ type: 'caption', caption: { contents: [{ lang: 'de', text: 'test' }] } });
  const first = s.events.filter(x => x.type === 'caption-state').at(-1);
  s.tick(16000);
  const last = s.events.filter(x => x.type === 'caption-state').at(-1);
  result = {
    initiallyActive: first.payload.websocket,
    finallyActive: last.payload.websocket,
    activityTtlMs: last.payload.activityTtlMs
  };
} else if (scenario === 'ios-bridge') {
  const s = setup(true, raw);
  s.tick(1000);
  const observation = s.events.find(x => x.type === 'player-observation');
  s.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
  const caption = s.events.filter(x => x.type === 'caption').at(-1);
  result = {
    hasObservation: Boolean(observation),
    frameKind: observation && observation.payload.frameKind,
    documentId: observation && observation.payload.documentId,
    captionText: caption && caption.payload.text
  };
} else if (scenario === 'connection') {
  const results = [];
  for (const ios of [false, true]) {
    const s = setup(ios, raw);
    s.api.command('set-connection', { enabled: false });
    s.dispatch({ type: 'chat-message', chatMessage: { content: 'hidden from Companion' } });
    const chatCountWhileOff = s.events.filter(e => e.type === 'chat').length;
    s.api.command('set-connection', { enabled: true });
    s.dispatch({ type: 'chat-message', chatMessage: { content: 'visible' } });
    results.push({
      chatCountWhileOff,
      chatCountAfterResume: s.events.filter(e => e.type === 'chat').length,
      plays: s.plays
    });
  }
  result = { results };
} else {
  throw new Error(`Unknown scenario: ${scenario}`);
}

process.stdout.write(JSON.stringify(result));
JS

my $script-dir = $*PROGRAM.absolute.parent;
my $default-root = $script-dir.add('../..').absolute;
my $android-root = (%*ENV<TLC_ANDROID_ROOT> // $default-root.Str).IO.absolute;
my $raw = $android-root.add('mobile/android/app/src/main/res/raw');

sub scenario(Str:D $name --> Hash:D) {
  my $proc = run 'node', '-e', $driver, $name, $raw.Str, :out, :err;
  my $output = $proc.out.slurp;
  my $error = $proc.err.slurp;
  die "Node scenario '$name' failed: $error" if $proc.exitcode != 0;
  from-json($output);
}

plan 8;

subtest 'player recovery waits configured interval once and never touches navigation' => {
  my $result = scenario('player-recovery');
  is $result<timerSize>, 1, 'one recovery timer is scheduled';
  is $result<playsAfter2999>, 0, 'player has not resumed before the interval';
  is $result<playsAfter3000>, 1, 'player resumes at the configured interval';
  is $result<pathname>, '/@creator/live', 'navigation is untouched';
};

subtest 'user pause and VLC cancel pending recovery' => {
  my $result = scenario('pause-and-vlc');
  is-deeply $result<plays>, [0, 0], 'neither pause nor VLC activity allows recovery';
};

subtest 'media progress cancels attempt without replacing media' => {
  my $result = scenario('media-progress');
  is $result<plays>, 0, 'play is not called after media progress';
};

subtest 'caption websocket activity expires independently from menu' => {
  my $result = scenario('caption-expiry');
  ok $result<initiallyActive>, 'caption activity is initially active';
  nok $result<finallyActive>, 'caption websocket activity expires';
  is $result<activityTtlMs>, 15000, 'activity TTL is 15000 ms';
};

subtest 'Android uses byte-identical browser controller and protocol parser' => {
  my $browser-root = (%*ENV<TLC_BROWSER_ROOT> // $default-root.Str).IO.absolute
    .add('plugin-source/browser-extension');
  for [
    ['hook_recovery.js', 'hook-recovery.js'],
    ['recovery_hook.js', 'hook.js'],
    ['proto_main.js', 'proto-main.js']
  ] -> $pair {
    my $mobile = $raw.add($pair[0]).slurp(:bin);
    my $browser = $browser-root.add($pair[1]).slurp(:bin);
    is-deeply $mobile, $browser, "$pair[0] matches browser file $pair[1]";
  }
};

subtest 'iOS WebKit bridge receives correlated recovery observations' => {
  my $result = scenario('ios-bridge');
  ok $result<hasObservation>, 'player observation is sent';
  is $result<frameKind>, 'top', 'observation identifies the top frame';
  my $document-id = $result<documentId> // '';
  is $document-id.chars, 36, 'document ID has 36 characters';
  is $document-id.comb.grep({ $_ eq '-' }).elems, 4, 'document ID has four hyphens';
  is $document-id.comb.grep({ $_ ne '-' && $_ !~~ /<[a..f0..9]>/ }).elems, 0,
    'document ID contains only lowercase hexadecimal characters and hyphens';
  is $result<captionText>, 'ios-caption', 'caption is forwarded through WebKit';
};

subtest 'iOS and Android inject identical recovery implementations' => {
  my $ios-root = (%*ENV<TLC_IOS_ROOT> // $default-root.Str).IO.absolute
    .add('mobile/ios/Resources');
  for [
    ['android_recovery.js', 'mobile-recovery.js'],
    ['hook_recovery.js', 'hook-recovery.js'],
    ['recovery_hook.js', 'recovery-hook.js'],
    ['export_privacy.js', 'export-privacy.js'],
    ['proto_main.js', 'proto-main.js'],
    ['content_core.js', 'content-core.js']
  ] -> $pair {
    my $android = $raw.add($pair[0]).slurp(:bin);
    my $ios = $ios-root.add($pair[1]).slurp(:bin);
    is-deeply $android, $ios, "$pair[0] matches iOS file $pair[1]";
  }
};

subtest 'Connection off stops Companion chat delivery, on resumes without touching player' => {
  my $result = scenario('connection');
  for $result<results>.list.kv -> $index, $entry {
    is $entry<chatCountWhileOff>, 0, "chat is suppressed while connection is off (platform {$index + 1})";
    is $entry<chatCountAfterResume>, 1, "chat resumes when connection is on (platform {$index + 1})";
    is $entry<plays>, 0, "connection commands do not touch the player (platform {$index + 1})";
  }
};
