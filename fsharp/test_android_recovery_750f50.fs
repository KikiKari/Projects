// abstraction-provenance: {"artifact_sha256": "6e5269b10a691bc83a427c99c6feeb7ba7938f5bf9e8674593f30cac0d5d9048", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "fsharp"}
// test_android_recovery.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json
open System.Text.RegularExpressions

let workerScript =
    """
const {createInterface} = require('node:readline');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

const raw = process.argv[1];
const ios = process.argv[2] === '1';
let now = 10000, plays = 0, seq = 0;
const timers = new Map(), intervals = [];
const listeners = {}, events = [];
const video = {
  clientWidth: 100, clientHeight: 100, currentTime: 1, paused: false,
  ended: false, readyState: 4, dataset: {},
  addEventListener(n, f) { listeners[n] = f; },
  play: async () => { plays++; },
  textTracks: []
};
const root = {
  location: {origin: 'https://www.tiktok.com', pathname: '/@creator/live'},
  crypto: {randomUUID: () => `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`},
  Date: class extends Date { static now() { return now; } },
  document: {
    addEventListener(n, f) { listeners[n] = f; },
    scripts: [], body: {innerText: ''},
    querySelectorAll: s => s === 'video' ? [video] : [],
    querySelector: () => null
  },
  tlcBridge: {postMessage: s => events.push(JSON.parse(s))},
  addEventListener(n, f) { listeners[n] = f; },
  postMessage(m) { events.push(m); },
  setInterval: f => { intervals.push(f); return intervals.length; },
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
  root.webkit = {messageHandlers: {tlcBridge: {postMessage: m => events.push(m)}}};
}
root.top = root;
vm.runInNewContext(fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'), root);

function snapshot() {
  return {
    plays,
    timerCount: timers.size,
    pathname: root.location.pathname,
    events
  };
}

const input = createInterface({input: process.stdin, crlfDelay: Infinity});
input.on('line', line => {
  try {
    const request = JSON.parse(line);
    switch (request.op) {
      case 'command':
        root.TLC_MOBILE_RECOVERY.command(request.name, request.payload || {});
        break;
      case 'recover':
        root.TLC_MOBILE_RECOVERY.recover(request.reason);
        break;
      case 'dispatch':
        listeners.message({
          source: vm.runInNewContext('globalThis', root),
          origin: root.location.origin,
          data: {source: 'tiktok-live-companion', ...request.data}
        });
        break;
      case 'set-current-time':
        video.currentTime = request.value;
        break;
      case 'tick':
        now += request.ms;
        for (const f of intervals) f();
        for (const [id, timer] of [...timers]) {
          if (timer.at <= now) {
            timers.delete(id);
            timer.f();
          }
        }
        break;
      default:
        throw new Error(`Unknown operation: ${request.op}`);
    }
    process.stdout.write(JSON.stringify(snapshot()) + '\n');
  } catch (error) {
    process.stdout.write(JSON.stringify({error: String(error && error.stack || error)}) + '\n');
  }
});
"""

let findRepositoryRoot () =
    let rec search (directory: DirectoryInfo) =
        if isNull directory then
            Directory.GetCurrentDirectory()
        elif Directory.Exists(Path.Combine(directory.FullName, "mobile")) then
            directory.FullName
        else
            search directory.Parent

    search (DirectoryInfo(Directory.GetCurrentDirectory()))

let repositoryRoot =
    match Environment.GetEnvironmentVariable("TLC_ANDROID_ROOT") with
    | null
    | "" -> findRepositoryRoot ()
    | value -> Path.GetFullPath(value)

let rawRoot = Path.Combine(repositoryRoot, "mobile", "android", "app", "src", "main", "res", "raw")

let browserRoot =
    match Environment.GetEnvironmentVariable("TLC_BROWSER_ROOT") with
    | null
    | "" -> repositoryRoot
    | value -> Path.GetFullPath(value)

let iosRoot =
    match Environment.GetEnvironmentVariable("TLC_IOS_ROOT") with
    | null
    | "" -> repositoryRoot
    | value -> Path.GetFullPath(value)

type RecoverySetup(ios: bool) =
    let startInfo = ProcessStartInfo()
    do
        startInfo.FileName <- "node"
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardInput <- true
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        startInfo.ArgumentList.Add("-e")
        startInfo.ArgumentList.Add(workerScript)
        startInfo.ArgumentList.Add(rawRoot)
        startInfo.ArgumentList.Add(if ios then "1" else "0")

    let process = new Process(StartInfo = startInfo)
    do
        if not (process.Start()) then
            failwith "Could not start Node.js."

    member _.Send(operation: obj) =
        let line = JsonSerializer.Serialize(operation)
        process.StandardInput.WriteLine(line)
        process.StandardInput.Flush()

        let response = process.StandardOutput.ReadLine()
        if isNull response then
            let error = process.StandardError.ReadToEnd()
            failwith $"Node.js worker terminated unexpectedly. {error}"

        let document = JsonDocument.Parse(response)
        if document.RootElement.TryGetProperty("error") |> fst then
            let message = document.RootElement.GetProperty("error").GetString()
            document.Dispose()
            failwith $"JavaScript recovery worker failed: {message}"
        document

    interface IDisposable with
        member _.Dispose() =
            if not process.HasExited then
                process.StandardInput.Close()
                process.WaitForExit()
            process.Dispose()

let send (setup: RecoverySetup) op =
    setup.Send(op)

let command (setup: RecoverySetup) name payload =
    send setup {| op = "command"; name = name; payload = payload |}

let recover (setup: RecoverySetup) reason =
    send setup {| op = "recover"; reason = reason |}

let dispatch (setup: RecoverySetup) data =
    send setup {| op = "dispatch"; data = data |}

let tick (setup: RecoverySetup) milliseconds =
    send setup {| op = "tick"; ms = milliseconds |}

let setCurrentTime (setup: RecoverySetup) value =
    send setup {| op = "set-current-time"; value = value |}

let assertEqual expected actual =
    if expected <> actual then
        failwith $"Expected {expected}, got {actual}."

let getInt (element: JsonElement) name =
    element.GetProperty(name).GetInt32()

let getString (element: JsonElement) name =
    element.GetProperty(name).GetString()

let eventsOfType (snapshot: JsonElement) eventType =
    snapshot.GetProperty("events").EnumerateArray()
    |> Seq.filter (fun event -> getString event "type" = eventType)
    |> Seq.toArray

let lastEvent snapshot eventType =
    eventsOfType snapshot eventType |> Array.last

let assertFilesEqual left right =
    let leftBytes = File.ReadAllBytes(left)
    let rightBytes = File.ReadAllBytes(right)
    if not (leftBytes.AsSpan().SequenceEqual(rightBytes.AsSpan())) then
        failwith $"Files differ: {left} and {right}."

let tests: (string * (unit -> unit)) list =
    [
        "player recovery waits configured interval once and never touches navigation",
        (fun () ->
            use setup = new RecoverySetup(false)
            command setup "set-auto-reconnect" {| enabled = true; delaySeconds = 3 |} |> ignore
            recover setup "stalled" |> ignore
            let initial = send setup {| op = "tick"; ms = 0 |}
            assertEqual 1 (getInt initial.RootElement "timerCount")
            initial.Dispose()

            let before = tick setup 2999
            assertEqual 0 (getInt before.RootElement "plays")
            before.Dispose()

            let after = tick setup 1
            assertEqual 1 (getInt after.RootElement "plays")
            assertEqual "/@creator/live" (getString after.RootElement "pathname")
            after.Dispose())

        "user pause and VLC cancel pending recovery",
        (fun () ->
            for cmd in [ "pause"; "set-vlc-active" ] do
                use setup = new RecoverySetup(false)
                command setup "set-auto-reconnect" {| enabled = true |} |> ignore
                recover setup "stalled" |> ignore
                command setup cmd {| active = true |} |> ignore
                let snapshot = tick setup 4000
                assertEqual 0 (getInt snapshot.RootElement "plays")
                snapshot.Dispose())

        "media progress cancels attempt without replacing media",
        (fun () ->
            use setup = new RecoverySetup(false)
            command setup "set-auto-reconnect" {| enabled = true |} |> ignore
            recover setup "waiting" |> ignore
            setCurrentTime setup 2 |> ignore
            let snapshot = tick setup 3000
            assertEqual 0 (getInt snapshot.RootElement "plays")
            snapshot.Dispose())

        "caption websocket activity expires independently from menu",
        (fun () ->
            use setup = new RecoverySetup(false)
            dispatch setup {| type' = "caption"; caption = {| contents = [| {| lang = "de"; text = "test" |} |] |} |} |> ignore
            let initial = send setup {| op = "tick"; ms = 0 |}
            let first = lastEvent initial.RootElement "caption-state"
            assertEqual true (first.GetProperty("payload").GetProperty("websocket").GetBoolean())
            initial.Dispose()

            let expired = tick setup 16000
            let event = lastEvent expired.RootElement "caption-state"
            let payload = event.GetProperty("payload")
            assertEqual false (payload.GetProperty("websocket").GetBoolean())
            assertEqual 15000 (payload.GetProperty("activityTtlMs").GetInt32())
            expired.Dispose())

        "Android uses byte-identical browser controller and protocol parser",
        (fun () ->
            for mobile, browser in
                [ "hook_recovery.js", "hook-recovery.js"
                  "recovery_hook.js", "hook.js"
                  "proto_main.js", "proto-main.js" ] do
                assertFilesEqual
                    (Path.Combine(rawRoot, mobile))
                    (Path.Combine(browserRoot, "plugin-source", "browser-extension", browser)))

        "iOS WebKit bridge receives correlated recovery observations",
        (fun () ->
            use setup = new RecoverySetup(true)
            let observed = tick setup 1000
            let event = eventsOfType observed.RootElement "player-observation" |> Array.tryHead
            match event with
            | None -> failwith "Expected a player-observation event."
            | Some event ->
                let payload = event.GetProperty("payload")
                assertEqual "top" (getString payload "frameKind")
                let documentId = getString payload "documentId"
                if not (Regex.IsMatch(documentId, "^[a-f0-9-]{36}$")) then
                    failwith $"Unexpected documentId: {documentId}"
            observed.Dispose()

            let sent = dispatch setup {| type' = "caption"; caption = {| text = "ios-caption" |} |}
            let caption = lastEvent sent.RootElement "caption"
            assertEqual "ios-caption" (getString (caption.GetProperty("payload")) "text")
            sent.Dispose())

        "iOS and Android inject identical recovery implementations",
        (fun () ->
            let pairs =
                [ "android_recovery.js", "mobile-recovery.js"
                  "hook_recovery.js", "hook-recovery.js"
                  "recovery_hook.js", "recovery-hook.js"
                  "export_privacy.js", "export-privacy.js"
                  "proto_main.js", "proto-main.js"
                  "content_core.js", "content-core.js" ]

            for androidFile, iosFile in pairs do
                assertFilesEqual
                    (Path.Combine(rawRoot, androidFile))
                    (Path.Combine(iosRoot, "mobile", "ios", "Resources", iosFile)))

        "Connection off stops Companion chat delivery, on resumes without touching player",
        (fun () ->
            for ios in [ false; true ] do
                use setup = new RecoverySetup(ios)
                command setup "set-connection" {| enabled = false |} |> ignore
                dispatch setup {| type' = "chat-message"; chatMessage = {| content = "hidden from Companion" |} |} |> ignore
                let hidden = send setup {| op = "tick"; ms = 0 |}
                assertEqual 0 (eventsOfType hidden.RootElement "chat" |> Array.length)
                hidden.Dispose()

                command setup "set-connection" {| enabled = true |} |> ignore
                let visible = dispatch setup {| type' = "chat-message"; chatMessage = {| content = "visible" |} |}
                assertEqual 1 (eventsOfType visible.RootElement "chat" |> Array.length)
                assertEqual 0 (getInt visible.RootElement "plays")
                visible.Dispose())
    ]

[<EntryPoint>]
let main _ =
    let mutable failures = 0

    for name, test in tests do
        try
            test ()
            printfn "PASS %s" name
        with error ->
            failures <- failures + 1
            eprintfn "FAIL %s: %s" name error.Message

    if failures = 0 then
        printfn "All %d tests passed." tests.Length
        0
    else
        eprintfn "%d of %d tests failed." failures tests.Length
        1
