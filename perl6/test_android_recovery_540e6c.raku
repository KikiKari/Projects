#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "2e97bf8461e01b21c3ee1506f5a40396d4d4d3b65b9dd4865d961f5949db9b09", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "perl6"}
# test_android_recovery.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

my $base = $*PROGRAM.parent.absolute;
my $raw = ($base / '../../mobile/android/app/src/main/res/raw').absolute;

my $js = q:to/JS/;
const vm = require('node:vm');
const raw = process.argv[1];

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
        location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
        crypto: {
            randomUUID: () =>
                `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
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
                tlcBridge: { postMessage: m => events.push(m) }
            }
        };
    }

    root.top = root;
    vm.runInNewContext(
        require('node:fs').readFileSync(
            require('node:path').join(raw, 'android_recovery.js'),
            'utf8'
        ),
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

const result = {};

{
    const s = setup();
    s.api.command('set-auto-reconnect', { enabled: true, delaySeconds: 3 });
    s.api.recover('stalled');
    const scheduled = s.timers.size;
    s.tick(2999);
    const before = s.plays;
    s.tick(1);
    result.recovery = {
        scheduled,
        before,
        after: s.plays,
        pathname: s.root.location.pathname
    };
}

result.cancellations = [];
for (const cmd of ['pause', 'set-vlc-active']) {
    const s = setup();
    s.api.command('set-auto-reconnect', { enabled: true });
    s.api.recover('stalled');
    s.api.command(cmd, { active: true });
    s.tick(4000);
    result.cancellations.push(s.plays);
}

{
    const s = setup();
    s.api.command('set-auto-reconnect', { enabled: true });
    s.api.recover('waiting');
    s.video.currentTime = 2;
    s.tick(3000);
    result.progressPlays = s.plays;
}

{
    const s = setup();
    s.dispatch({
        type: 'caption',
        caption: { contents: [{ lang: 'de', text: 'test' }] }
    });
    const initial = s.events.filter(x => x.type === 'caption-state').at(-1);
    s.tick(16000);
    const final = s.events.filter(x => x.type === 'caption-state').at(-1);
    result.caption = {
        initialWebsocket: initial.payload.websocket,
        finalWebsocket: final.payload.websocket,
        activityTtlMs: final.payload.activityTtlMs
    };
}

{
    const s = setup(true);
    s.tick(1000);
    const observation = s.events.find(x => x.type === 'player-observation');
    s.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
    const caption = s.events.filter(x => x.type === 'caption').at(-1);
    result.ios = {
        found: Boolean(observation),
        frameKind: observation && observation.payload.frameKind,
        documentId: observation && observation.payload.documentId,
        captionText: caption && caption.payload.text
    };
}

result.connections = [];
for (const ios of [false, true]) {
    const s = setup(ios);
    s.api.command('set-connection', { enabled: false });
    s.dispatch({
        type: 'chat-message',
        chatMessage: { content: 'hidden from Companion' }
    });
    const off = s.events.filter(e => e.type === 'chat').length;
    s.api.command('set-connection', { enabled: true });
    s.dispatch({
        type: 'chat-message',
        chatMessage: { content: 'visible' }
    });
    result.connections.push({
        off,
        on: s.events.filter(e => e.type === 'chat').length,
        plays: s.plays
    });
}

process.stdout.write(JSON.stringify(result));
JS

my $proc = Proc::Async.new('node', '-e', $js, $raw.Str);
my $output = '';
$proc.stdout.tap(-> $chunk { $output ~= $chunk.Str });
my $status = await $proc.start;
die "Node test harness failed with exit status $status" unless $status == 0;

my %result = from-json($output);

is %result<recovery><scheduled>, 1,
    'player recovery schedules one attempt';
is %result<recovery><before>, 0,
    'recovery waits for the configured interval';
is %result<recovery><after>, 1,
    'recovery plays after the configured interval';
is %result<recovery><pathname>, '/@creator/live',
    'recovery does not touch navigation';

is-deeply %result<cancellations>, [0, 0],
    'user pause and VLC cancel pending recovery';

is %result<progressPlays>, 0,
    'media progress cancels the attempt without replacing media';

is %result<caption><initialWebsocket>, True,
    'caption websocket activity is reported';
is %result<caption><finalWebsocket>, False,
    'caption websocket activity expires independently';
is %result<caption><activityTtlMs>, 15000,
    'caption activity reports its TTL';

ok %result<ios><found>,
    'iOS WebKit bridge receives a player observation';
is %result<ios><frameKind>, 'top',
    'iOS observation identifies the top frame';
like %result<ios><documentId>, /^<[a..f 0..9 \-]> ** 36$/,
    'iOS observation has a UUID document ID';
is %result<ios><captionText>, 'ios-caption',
    'iOS WebKit bridge receives caption messages';

for [
    ['hook_recovery.js', 'hook-recovery.js'],
    ['recovery_hook.js', 'hook.js'],
    ['proto_main.js', 'proto-main.js']
] -> [$mobile, $browser] {
    my $mobile-bytes = ($raw / $mobile).slurp(:bin);
    my $browser-bytes = ($base / '../browser-extension' / $browser).absolute.slurp(:bin);
    is-deeply $mobile-bytes, $browser-bytes,
        "$mobile is byte-identical to $browser";
}

my $ios-raw = ($base / '../../mobile/ios/Resources').absolute;
for [
    ['android_recovery.js', 'mobile-recovery.js'],
    ['hook_recovery.js', 'hook-recovery.js'],
    ['recovery_hook.js', 'recovery-hook.js'],
    ['export_privacy.js', 'export-privacy.js'],
    ['proto_main.js', 'proto-main.js'],
    ['content_core.js', 'content-core.js']
] -> [$android, $ios] {
    my $android-bytes = ($raw / $android).slurp(:bin);
    my $ios-bytes = ($ios-raw / $ios).slurp(:bin);
    is-deeply $android-bytes, $ios-bytes,
        "$android is byte-identical to iOS $ios";
}

is-deeply %result<connections>[0], { off => 0, on => 1, plays => 0 },
    'Android connection toggles Companion chat delivery without touching the player';
is-deeply %result<connections>[1], { off => 0, on => 1, plays => 0 },
    'iOS connection toggles Companion chat delivery without touching the player';

done-testing;
