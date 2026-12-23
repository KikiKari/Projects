// abstraction-provenance: {"artifact_sha256": "0b82e0c2bad07cb812739c6a08d443a53ec9b048e6613e93543f2c720669df24", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "fsharp"}
// test_android_recovery.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json

let nodeHarness =
    """
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');
const raw = process.argv[1];

function setup(ios = false) {
  let now = 10000, plays = 0, seq = 0;
  const timers = new Map(), intervals = [], listeners = {}, events = [];
  const video = {
    clientWidth: 100, clientHeight: 100, currentTime: 1, paused: false,
    ended: false, readyState: 4, dataset: {},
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
      scripts: [], body: { innerText: '' },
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
      messageHandlers: { tlcBridge: { postMessage: m => events.push(m) } }
    };
  }

  root.top = root;
  vm.runInNewContext(fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'), root);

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
const initialTimers = recovery.timers.size;
recovery.tick(2999);
const playsAfter2999 = recovery.plays;
recovery.tick(1);
const recoveryResult = {
  initialTimers,
  playsAfter2999,
  finalPlays: recovery.plays,
  pathname: recovery.root.location.pathname
};

const cancelResults = [];
for (const cmd of ['pause', 'set-vlc-active']) {
  const s = setup();
  s.api.command('set-auto-reconnect', { enabled: true });
  s.api.recover('stalled');
  s.api.command(cmd, { active: true });
  s.tick(4000);
  cancelResults.push(s.plays);
}

const progress = setup();
progress.api.command('set-auto-reconnect', { enabled: true });
progress.api.recover('waiting');
progress.video.currentTime = 2;
progress.tick(3000);

const caption = setup();
caption.dispatch({
  type: 'caption',
  caption: { contents: [{ lang: 'de', text: 'test' }] }
});
const websocketAtStart =
  caption.events.filter(x => x.type === 'caption-state').at(-1).payload.websocket;
caption.tick(16000);
const lastCaptionState =
  caption.events.filter(x => x.type === 'caption-state').at(-1).payload;

const ios = setup(true);
ios.tick(1000);
const observation = ios.events.find(x => x.type === 'player-observation');
ios.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
const iosCaption = ios.events.filter(x => x.type === 'caption').at(-1).payload.text;

const connectionResults = [];
for (const isIos of [false, true]) {
  const s = setup(isIos);
  s.api.command('set-connection', { enabled: false });
  s.dispatch({
    type: 'chat-message',
    chatMessage: { content: 'hidden from Companion' }
  });
  const chatsWhileOff = s.events.filter(e => e.type === 'chat').length;
  s.api.command('set-connection', { enabled: true });
  s.dispatch({ type: 'chat-message', chatMessage: { content: 'visible' } });
  connectionResults.push({
    chatsWhileOff,
    chatsAfterResume: s.events.filter(e => e.type === 'chat').length,
    plays: s.plays
  });
}

console.log(JSON.stringify({
  recovery: recoveryResult,
  cancelResults,
  progressPlays: progress.plays,
  caption: {
    websocketAtStart,
    websocketAtEnd: lastCaptionState.websocket,
    activityTtlMs: lastCaptionState.activityTtlMs
  },
  ios: {
    hasObservation: !!observation,
    frameKind: observation && observation.payload.frameKind,
    documentId: observation && observation.payload.documentId,
    caption: iosCaption
  },
  connectionResults
}));
"""

let runNode (rawPath: string) =
    let startInfo = ProcessStartInfo("node")
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.ArgumentList.Add("-e")
    startInfo.ArgumentList.Add(nodeHarness)
    startInfo.ArgumentList.Add(rawPath)

    use process = new Process()
    process.StartInfo <- startInfo
    if not (process.Start()) then
        failwith "Could not start Node.js."

    let output = process.StandardOutput.ReadToEnd()
    let error = process.StandardError.ReadToEnd()
    process.WaitForExit()

    if process.ExitCode <> 0 then
        failwithf "Node.js exited with code %d: %s" process.ExitCode error

    JsonDocument.Parse(output)

let assertEqual name expected actual =
    if actual <> expected then
        failwithf "%s: expected %A, got %A" name expected actual

let assertTrue name condition =
    if not condition then
        failwithf "%s: assertion failed" name

let getString (element: JsonElement) name =
    element.GetProperty(name).GetString()

let getInt (element: JsonElement) name =
    element.GetProperty(name).GetInt32()

let getBool (element: JsonElement) name =
    element.GetProperty(name).GetBoolean()

let runTest name test =
    test ()
    printfn "ok - %s" name

[<EntryPoint>]
let main _ =
    let rawPath =
        Path.GetFullPath(
            Path.Combine(
                __SOURCE_DIRECTORY__,
                "../../mobile/android/app/src/main/res/raw"
            )
        )

    use results = runNode rawPath
    let root = results.RootElement

    runTest
        "player recovery waits configured interval once and never touches navigation"
        (fun () ->
            let recovery = root.GetProperty("recovery")
            assertEqual "timer count" 1 (getInt recovery "initialTimers")
            assertEqual "plays after 2999ms" 0 (getInt recovery "playsAfter2999")
            assertEqual "plays after configured interval" 1 (getInt recovery "finalPlays")
            assertEqual "navigation path" "/@creator/live" (getString recovery "pathname"))

    runTest
        "user pause and VLC cancel pending recovery"
        (fun () ->
            let cancellations = root.GetProperty("cancelResults").EnumerateArray()
            for plays in cancellations do
                assertEqual "plays after cancellation" 0 plays.GetInt32())

    runTest
        "media progress cancels attempt without replacing media"
        (fun () ->
            assertEqual "plays after media progress" 0 (getInt root "progressPlays"))

    runTest
        "caption websocket activity expires independently from menu"
        (fun () ->
            let caption = root.GetProperty("caption")
            assertEqual "websocket initially active" true (getBool caption "websocketAtStart")
            assertEqual "websocket expires" false (getBool caption "websocketAtEnd")
            assertEqual "activity TTL" 15000 (getInt caption "activityTtlMs"))

    runTest
        "Android uses byte-identical browser controller and protocol parser"
        (fun () ->
            let pairs =
                [ "hook_recovery.js", "hook-recovery.js"
                  "recovery_hook.js", "hook.js"
                  "proto_main.js", "proto-main.js" ]

            let browser = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "../browser-extension"))
            for mobileName, browserName in pairs do
                let mobileBytes = File.ReadAllBytes(Path.Combine(rawPath, mobileName))
                let browserBytes = File.ReadAllBytes(Path.Combine(browser, browserName))
                assertTrue
                    (sprintf "%s and %s must be byte-identical" mobileName browserName)
                    (mobileBytes.AsSpan().SequenceEqual(browserBytes.AsSpan())))

    runTest
        "iOS WebKit bridge receives correlated recovery observations"
        (fun () ->
            let ios = root.GetProperty("ios")
            assertTrue "player observation exists" (getBool ios "hasObservation")
            assertEqual "top frame" "top" (getString ios "frameKind")
            let documentId = getString ios "documentId"
            assertTrue
                "document ID is a UUID"
                (System.Text.RegularExpressions.Regex.IsMatch(
                    documentId,
                    "^[a-f0-9-]{36}$"
                ))
            assertEqual "iOS caption" "ios-caption" (getString ios "caption"))

    runTest
        "iOS and Android inject identical recovery implementations"
        (fun () ->
            let iosPath =
                Path.GetFullPath(
                    Path.Combine(__SOURCE_DIRECTORY__, "../../mobile/ios/Resources")
                )

            let pairs =
                [ "android_recovery.js", "mobile-recovery.js"
                  "hook_recovery.js", "hook-recovery.js"
                  "recovery_hook.js", "recovery-hook.js"
                  "export_privacy.js", "export-privacy.js"
                  "proto_main.js", "proto-main.js"
                  "content_core.js", "content-core.js" ]

            for androidName, iosName in pairs do
                let androidBytes = File.ReadAllBytes(Path.Combine(rawPath, androidName))
                let iosBytes = File.ReadAllBytes(Path.Combine(iosPath, iosName))
                assertTrue
                    (sprintf "%s and %s must be byte-identical" androidName iosName)
                    (androidBytes.AsSpan().SequenceEqual(iosBytes.AsSpan())))

    runTest
        "Connection off stops Companion chat delivery, on resumes without touching player"
        (fun () ->
            for connection in root.GetProperty("connectionResults").EnumerateArray() do
                assertEqual "no chat while disconnected" 0 (getInt connection "chatsWhileOff")
                assertEqual "chat resumes" 1 (getInt connection "chatsAfterResume")
                assertEqual "player remains untouched" 0 (getInt connection "plays"))

    0
