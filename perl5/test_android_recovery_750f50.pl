#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "6402975dd36f0451e50ad36ce82f5a3cfd4be7bda4da9dd23045aeed9149534f", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "perl5"}
# test_android_recovery.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Spec;
use FindBin;
use IPC::Open3;
use JSON::PP qw(decode_json);
use Symbol qw(gensym);
use Test::More;

my $repo_root = abs_path(File::Spec->catdir($FindBin::Bin, '..', '..'));
my $android_root = $ENV{TLC_ANDROID_ROOT} || $repo_root;
my $browser_root = $ENV{TLC_BROWSER_ROOT} || $repo_root;
my $ios_root = $ENV{TLC_IOS_ROOT} || $repo_root;
my $raw = File::Spec->catdir(
    $android_root,
    'mobile', 'android', 'app', 'src', 'main', 'res', 'raw'
);

my $node_harness = <<'JS';
const {runInNewContext} = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

const raw = path.resolve(process.env.TLC_ANDROID_ROOT, 'mobile/android/app/src/main/res/raw');

function setup(ios = false) {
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
    location: {origin: 'https://www.tiktok.com', pathname: '/@creator/live'},
    crypto: {
      randomUUID: () =>
        `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
    },
    Date: class extends Date {
      static now() { return now; }
    },
    document: {
      addEventListener(n, f) { listeners[n] = f; },
      scripts: [],
      body: {innerText: ''},
      querySelectorAll: s => s === 'video' ? [video] : [],
      querySelector: () => null
    },
    tlcBridge: {postMessage: s => events.push(JSON.parse(s))},
    addEventListener(n, f) { listeners[n] = f; },
    postMessage(m) { events.push(m); },
    setInterval: f => {
      intervals.push(f);
      return intervals.length;
    },
    clearInterval() {},
    setTimeout: (f, ms) => {
      const id = ++seq;
      timers.set(id, {f, at: now + ms});
      return id;
    },
    clearTimeout: id => timers.delete(id)
  };

  if (ios) {
    delete root.tlcBridge;
    root.webkit = {
      messageHandlers: {
        tlcBridge: {postMessage: m => events.push(m)}
      }
    };
  }

  root.top = root;
  runInNewContext(
    fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'),
    root
  );

  return {
    dispatch(data) {
      listeners.message({
        source: runInNewContext('globalThis', root),
        origin: root.location.origin,
        data: {source: 'tiktok-live-companion', ...data}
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

const result = {};

{
  const s = setup();
  s.api.command('set-auto-reconnect', {enabled: true, delaySeconds: 3});
  s.api.recover('stalled');
  result.playerRecovery = {timers: s.timers.size};
  s.tick(2999);
  result.playerRecovery.playsBefore = s.plays;
  s.tick(1);
  result.playerRecovery.playsAfter = s.plays;
  result.playerRecovery.pathname = s.root.location.pathname;
}

result.cancellations = [];
for (const command of ['pause', 'set-vlc-active']) {
  const s = setup();
  s.api.command('set-auto-reconnect', {enabled: true});
  s.api.recover('stalled');
  s.api.command(command, {active: true});
  s.tick(4000);
  result.cancellations.push({command, plays: s.plays});
}

{
  const s = setup();
  s.api.command('set-auto-reconnect', {enabled: true});
  s.api.recover('waiting');
  s.video.currentTime = 2;
  s.tick(3000);
  result.mediaProgress = {plays: s.plays, currentTime: s.video.currentTime};
}

{
  const s = setup();
  s.dispatch({type: 'caption', caption: {contents: [{lang: 'de', text: 'test'}]}});
  const initial = s.events.filter(x => x.type === 'caption-state').at(-1);
  s.tick(16000);
  const expired = s.events.filter(x => x.type === 'caption-state').at(-1);
  result.captionActivity = {
    initiallyActive: initial.payload.websocket,
    expiredActive: expired.payload.websocket,
    activityTtlMs: expired.payload.activityTtlMs
  };
}

{
  const s = setup(true);
  s.tick(1000);
  const observation = s.events.find(x => x.type === 'player-observation');
  s.dispatch({type: 'caption', caption: {text: 'ios-caption'}});
  const caption = s.events.filter(x => x.type === 'caption').at(-1);
  result.iosBridge = {
    hasObservation: Boolean(observation),
    frameKind: observation && observation.payload.frameKind,
    documentId: observation && observation.payload.documentId,
    captionText: caption && caption.payload.text
  };
}

result.connection = [];
for (const ios of [false, true]) {
  const s = setup(ios);
  s.api.command('set-connection', {enabled: false});
  s.dispatch({type: 'chat-message', chatMessage: {content: 'hidden from Companion'}});
  const chatCountWhileOff = s.events.filter(e => e.type === 'chat').length;
  s.api.command('set-connection', {enabled: true});
  s.dispatch({type: 'chat-message', chatMessage: {content: 'visible'}});
  result.connection.push({
    ios,
    chatCountWhileOff,
    chatCountAfterResume: s.events.filter(e => e.type === 'chat').length,
    plays: s.plays
  });
}

process.stdout.write(JSON.stringify(result));
JS

sub run_node_harness {
    local $ENV{TLC_ANDROID_ROOT} = $android_root;
    local $ENV{TLC_BROWSER_ROOT} = $browser_root;
    local $ENV{TLC_IOS_ROOT} = $ios_root;

    my $error_handle = gensym;
    my ($input, $output);
    my $pid = open3($input, $output, $error_handle, 'node', '-')
        or die "Unable to start node: $!";

    print {$input} $node_harness
        or die "Unable to write Node.js harness: $!";
    close $input
        or die "Unable to close Node.js harness input: $!";

    local $/;
    my $json = <$output> // '';
    my $stderr = <$error_handle> // '';
    waitpid($pid, 0);

    die "Node.js harness failed: $stderr" if $? != 0;
    return decode_json($json);
}

sub read_bytes {
    my ($file) = @_;
    open my $handle, '<:raw', $file or die "Cannot read $file: $!";
    local $/;
    return <$handle>;
}

my $observed = run_node_harness();

subtest 'player recovery waits configured interval once and never touches navigation' => sub {
    is($observed->{playerRecovery}{timers}, 1, 'one recovery timer is scheduled');
    is($observed->{playerRecovery}{playsBefore}, 0, 'no play before the interval expires');
    is($observed->{playerRecovery}{playsAfter}, 1, 'play occurs when the interval expires');
    is(
        $observed->{playerRecovery}{pathname},
        '/@creator/live',
        'navigation path remains unchanged'
    );
};

subtest 'user pause and VLC cancel pending recovery' => sub {
    for my $cancellation (@{$observed->{cancellations}}) {
        is($cancellation->{plays}, 0, "$cancellation->{command} cancels recovery");
    }
};

subtest 'media progress cancels attempt without replacing media' => sub {
    is($observed->{mediaProgress}{plays}, 0, 'no recovery play occurs');
    is($observed->{mediaProgress}{currentTime}, 2, 'video time remains unchanged');
};

subtest 'caption websocket activity expires independently from menu' => sub {
    ok($observed->{captionActivity}{initiallyActive}, 'websocket is initially active');
    ok(!$observed->{captionActivity}{expiredActive}, 'websocket activity expires');
    is($observed->{captionActivity}{activityTtlMs}, 15000, 'activity TTL is 15000 ms');
};

subtest 'Android uses byte-identical browser controller and protocol parser' => sub {
    for my $pair (
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'hook.js'],
        ['proto_main.js', 'proto-main.js'],
    ) {
        my ($mobile, $browser) = @$pair;
        is(
            read_bytes(File::Spec->catfile($raw, $mobile)),
            read_bytes(File::Spec->catfile(
                $browser_root, 'plugin-source', 'browser-extension', $browser
            )),
            "$mobile matches $browser byte for byte"
        );
    }
};

subtest 'iOS WebKit bridge receives correlated recovery observations' => sub {
    ok($observed->{iosBridge}{hasObservation}, 'player observation is sent');
    is($observed->{iosBridge}{frameKind}, 'top', 'observation identifies the top frame');
    like(
        $observed->{iosBridge}{documentId},
        qr/^[a-f0-9-]{36}$/,
        'observation contains a UUID document ID'
    );
    is($observed->{iosBridge}{captionText}, 'ios-caption', 'caption reaches the bridge');
};

subtest 'iOS and Android inject identical recovery implementations' => sub {
    my $ios_resources = File::Spec->catdir($ios_root, 'mobile', 'ios', 'Resources');

    for my $pair (
        ['android_recovery.js', 'mobile-recovery.js'],
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'recovery-hook.js'],
        ['export_privacy.js', 'export-privacy.js'],
        ['proto_main.js', 'proto-main.js'],
        ['content_core.js', 'content-core.js'],
    ) {
        my ($android, $ios) = @$pair;
        is(
            read_bytes(File::Spec->catfile($raw, $android)),
            read_bytes(File::Spec->catfile($ios_resources, $ios)),
            "$android matches $ios byte for byte"
        );
    }
};

subtest 'Connection off stops Companion chat delivery, on resumes without touching player' => sub {
    for my $connection (@{$observed->{connection}}) {
        my $platform = $connection->{ios} ? 'iOS' : 'Android';
        is($connection->{chatCountWhileOff}, 0, "$platform suppresses chat while disconnected");
        is($connection->{chatCountAfterResume}, 1, "$platform resumes chat delivery");
        is($connection->{plays}, 0, "$platform does not touch the player");
    }
};

done_testing();
