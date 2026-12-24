// abstraction-provenance: {"artifact_sha256": "b35c8aff14ea536421ef1d229e9ff22683608be495d78dceea6bd935382c2b42", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "fsharp"}
// test_mobile_bridge.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

module TestMobileBridge

open System
open System.IO
open System.Text

let ensure condition message =
    if not condition then
        failwith message

let readUtf8 path =
    Encoding.UTF8.GetString(File.ReadAllBytes(path))

let root = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let bridgePath = Path.Combine(root, "mobile-shared", "webview-bridge.js")
let source = readUtf8 bridgePath

let contains text =
    source.IndexOf(text, StringComparison.Ordinal) >= 0

ensure (contains "location.hostname !== \"www.tiktok.com\"") "Expected TikTok origin guard"
ensure (contains "root.top === root") "Expected top-frame guard"
ensure (contains "if (!isTop) return") "Expected non-top-frame return"
ensure (contains "MAX_MESSAGE_BYTES = 64 * 1024") "Expected message-size limit"
ensure (contains "MAX_AUDIO_SECONDS = 12") "Expected audio-duration limit"
ensure (contains "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") "Expected reload cooldown"
ensure (contains "ALLOWED_COMMANDS") "Expected allowed commands"
ensure (contains "\"set-auto-reconnect\"") "Expected set-auto-reconnect command"
ensure (contains "\"set-limiter\"") "Expected set-limiter command"
ensure (contains "\"scan-recommendations\"") "Expected scan-recommendations command"
ensure (contains "\"cancel-recommendation-scan\"") "Expected cancel-recommendation-scan command"
ensure (contains "MAX_MEDIA_URLS = 12") "Expected media URL limit"
ensure (contains "const mediaUrls = new Map()") "Expected media URL map"
ensure (contains "emit(\"media-url\"") "Expected media URL event"
ensure (contains "addEventListener(\"message\"") "Expected message listener"
ensure (not (contains ".send =")) "Unexpected send override"
ensure (not (contains "document.cookie")) "Unexpected cookie access"
ensure (not (contains "localStorage")) "Unexpected localStorage access"
ensure (contains "FORCE_RETURN_KEY = \"tlc-force-return\"") "Expected force-return key"
ensure (contains "sessionStorage.getItem(FORCE_RETURN_KEY)") "Expected force-return session lookup"
ensure (not (contains "sessionStorage.clear")) "Unexpected session storage clearing"
ensure (not (contains "innerHTML")) "Unexpected innerHTML usage"

let parent = Path.GetFullPath(Path.Combine(root, ".."))

let iosRoot =
    match Environment.GetEnvironmentVariable("TLC_IOS_ROOT") with
    | null
    | "" -> parent
    | value -> value

let androidRoot =
    match Environment.GetEnvironmentVariable("TLC_ANDROID_ROOT") with
    | null
    | "" -> parent
    | value -> value

let copies =
    [ Path.Combine(iosRoot, "mobile", "ios", "Resources", "webview-bridge.js")
      Path.Combine(androidRoot, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js") ]

for copy in copies do
    let copySource = readUtf8 copy
    ensure
        (String.Equals(copySource, source, StringComparison.Ordinal))
        (sprintf "Bridge copy drifted: %s" copy)

printfn "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
