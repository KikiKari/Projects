#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e04845be3b8667ba24925da67c9dd007ba094470a0c6388e1faafc446acc7edd", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "perl6"}
# test_android_recovery.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

my $base = $?FILE.IO.parent;
my $raw = $base.add('../../mobile/android/app/src/main/res/raw');
my $browser = $base.add('../browser-extension');
my $ios = $base.add('../../mobile/ios/Resources');

my $js = q:to/JS/;
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');
const raw = process.argv[1];

function setup(ios = false) {
  let now = 10000, plays = 0, seq = 0;
  const timers = new Map(), intervals = [];
  const listeners = {}, events = [];
  const video = {
    clientWidth: 100, clientHeight: 100, currentTime: 1,
    paused: false, ended: false, readyState: 4, dataset: {},
    addEventListener(n, f) { listeners[n] = f; },
    play: async () => { plays++; },
    textTracks: []
  };
  const root = {
    location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
    crypto: {
      randomUUID: () =>
        `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
    },
    Date: class extends Date { static now() { return now; } },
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
    root, video, events, timers,
    get plays() { return plays; },
    tick(ms) {
      now += ms;
      for (const f of intervals) f();
      for (const [id, t] of [...timers]) {
        if (t.at <= now) {
          timers.delete(id);
          t.f();
        }
      }
    },
    api: root.TLC_MOBILE_RECOVERY
  };
}

const recovery = setup();
recovery.api.command('set-auto-reconnect', { enabled: true, delaySeconds: 3 });
recovery.api.recover('stalled');
const recoveryInitialTimers = recovery.timers.size;
recovery.tick(2999);
const recoveryPlaysBefore = recovery.plays;
recovery.tick(1);

const cancellation = [];
for (const cmd of ['pause', 'set-vlc-active']) {
  const s = setup();
  s.api.command('set-auto-reconnect', { enabled: true });
  s.api.recover('stalled');
  s.api.command(cmd, { active: true });
  s.tick(4000);
  cancellation.push(s.plays);
}

const progress = setup();
progress.api.command('set-auto-reconnect', { enabled: true });
progress.api.recover('waiting');
progress.video.currentTime = 2;
progress.tick(3000);

const captions = setup();
captions.dispatch({
  type: 'caption',
  caption: { contents: [{ lang: 'de', text: 'test' }] }
});
const captionInitially = captions.events
  .filter(x => x.type === 'caption-state').at(-1).payload.websocket;
captions.tick(16000);
const captionExpired = captions.events
  .filter(x => x.type === 'caption-state').at(-1);

const ios = setup(true);
ios.tick(1000);
const observation = ios.events.find(x => x.type === 'player-observation');
ios.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
const iosCaption = ios.events.filter(x => x.type === 'caption').at(-1);

const connections = [];
for (const isIos of [false, true]) {
  const s = setup(isIos);
  s.api.command('set-connection', { enabled: false });
  s.dispatch({
    type: 'chat-message',
    chatMessage: { content: 'hidden from Companion' }
  });
  const hiddenChats = s.events.filter(e => e.type === 'chat').length;
  s.api.command('set-connection', { enabled: true });
  s.dispatch({
    type: 'chat-message',
    chatMessage: { content: 'visible' }
  });
  connections.push({
    hiddenChats,
    visibleChats: s.events.filter(e => e.type === 'chat').length,
    plays: s.plays
  });
}

console.log(JSON.stringify({
  recovery: {
    initialTimers: recoveryInitialTimers,
    playsBefore: recoveryPlaysBefore,
    playsAfter: recovery.plays,
    pathname: recovery.root.location.pathname
  },
  cancellation,
  progressPlays: progress.plays,
  captionInitially,
  captionExpired: captionExpired.payload.websocket,
  captionTtl: captionExpired.payload.activityTtlMs,
  iosObservation: !!observation,
  iosFrameKind: observation && observation.payload.frameKind,
  iosDocumentIdValid: !!observation &&
    /^[a-f0-9-]{36}$/.test(observation.payload.documentId),
  iosCaption: iosCaption && iosCaption.payload.text,
  connections
}));
JS

my $proc = run 'node', '-e', $js, $raw.Str, :out;
my $results = from-json($proc.out.slurp);

plan 8;

subtest 'player recovery waits configured interval once and never touches navigation' => {
    is($results<recovery><initialTimers>, 1);
    is($results<recovery><playsBefore>, 0);
    is($results<recovery><playsAfter>, 1);
    is($results<recovery><pathname>, '/@creator/live');
};

subtest 'user pause and VLC cancel pending recovery' => {
    is-deeply($results<cancellation>, [0, 0]);
};

subtest 'media progress cancels attempt without replacing media' => {
    is($results<progressPlays>, 0);
};

subtest 'caption websocket activity expires independently from menu' => {
    is($results<captionInitially>, True);
    is($results<captionExpired>, False);
    is($results<captionTtl>, 15000);
};

subtest 'Android uses byte-identical browser controller and protocol parser' => {
    for [
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'hook.js'],
        ['proto_main.js', 'proto-main.js']
    ] -> $pair {
        is-deeply(
            $raw.add($pair[0]).slurp(:bin),
            $browser.add($pair[1]).slurp(:bin),
            "$pair[0] matches $pair[1]"
        );
    }
};

subtest 'iOS WebKit bridge receives correlated recovery observations' => {
    is($results<iosObservation>, True);
    is($results<iosFrameKind>, 'top');
    is($results<iosDocumentIdValid>, True);
    is($results<iosCaption>, 'ios-caption');
};

subtest 'iOS and Android inject identical recovery implementations' => {
    for [
        ['android_recovery.js', 'mobile-recovery.js'],
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'recovery-hook.js'],
        ['export_privacy.js', 'export-privacy.js'],
        ['proto_main.js', 'proto-main.js'],
        ['content_core.js', 'content-core.js']
    ] -> $pair {
        is-deeply(
            $raw.add($pair[0]).slurp(:bin),
            $ios.add($pair[1]).slurp(:bin),
            "$pair[0] matches $pair[1]"
        );
    }
};

subtest 'Connection off stops Companion chat delivery, on resumes without touching player' => {
    for $results<connections>.list -> $connection {
        is($connection<hiddenChats>, 0);
        is($connection<visibleChats>, 1);
        is($connection<plays>, 0);
    }
};
