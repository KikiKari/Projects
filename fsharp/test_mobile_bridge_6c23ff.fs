// abstraction-provenance: {"artifact_sha256": "1a67972e357cd4b93b6a1f9082088edd4d770804806f3113b1e748ac42ea28fc", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "fsharp"}
// test_mobile_bridge.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text

let readUtf8PreservingBom path =
    File.ReadAllBytes(path) |> Encoding.UTF8.GetString

let root = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let bridgePath = Path.Combine(root, "mobile-shared", "webview-bridge.js")
let source = readUtf8PreservingBom bridgePath

let startInfo = ProcessStartInfo()
startInfo.FileName <- "node"
startInfo.ArgumentList.Add("--check")
startInfo.ArgumentList.Add(bridgePath)
startInfo.UseShellExecute <- false
startInfo.RedirectStandardError <- true

use process = new Process()
process.StartInfo <- startInfo

if not (process.Start()) then
    failwith "Could not start Node.js to validate the bridge script."

let syntaxError = process.StandardError.ReadToEnd()
process.WaitForExit()

if process.ExitCode <> 0 then
    failwith syntaxError

let assertTrue condition message =
    if not condition then
        failwith message

let contains text = source.Contains(text, StringComparison.Ordinal)

assertTrue (contains "location.hostname !== \"www.tiktok.com\"") "Missing origin guard."
assertTrue (contains "root.top === root") "Missing main-frame guard."
assertTrue (contains "if (!isTop) return") "Missing non-top-frame return."
assertTrue (contains "MAX_MESSAGE_BYTES = 64 * 1024") "Missing message size limit."
assertTrue (contains "MAX_AUDIO_SECONDS = 12") "Missing audio duration limit."
assertTrue (contains "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") "Missing reload cooldown."
assertTrue (contains "ALLOWED_COMMANDS") "Missing allowed commands."
assertTrue (contains "\"set-auto-reconnect\"") "Missing set-auto-reconnect command."
assertTrue (contains "\"set-limiter\"") "Missing set-limiter command."
assertTrue (contains "\"scan-recommendations\"") "Missing scan-recommendations command."
assertTrue (contains "\"cancel-recommendation-scan\"") "Missing cancel-recommendation-scan command."
assertTrue (contains "MAX_MEDIA_URLS = 12") "Missing media URL limit."
assertTrue (contains "const mediaUrls = new Map()") "Missing media URL map."
assertTrue (contains "emit(\"media-url\"") "Missing media-url event."
assertTrue (contains "addEventListener(\"message\"") "Missing message event listener."
assertTrue (not (contains ".send =")) "Unexpected send override."
assertTrue (not (contains "document.cookie")) "Unexpected cookie access."
assertTrue (not (contains "localStorage")) "Unexpected localStorage access."
assertTrue (contains "FORCE_RETURN_KEY = \"tlc-force-return\"") "Missing force-return key."
assertTrue (contains "sessionStorage.getItem(FORCE_RETURN_KEY)") "Missing force-return session storage read."
assertTrue (not (contains "sessionStorage.clear")) "Unexpected session storage clearing."
assertTrue (not (contains "innerHTML")) "Unexpected innerHTML access."

let iosCopy =
    Path.GetFullPath(
        Path.Combine(
            root,
            "..",
            "mobile",
            "ios",
            "Resources",
            "webview-bridge.js"
        )
    )

let copies =
    match Environment.GetEnvironmentVariable("TLC_ANDROID_ROOT") with
    | null
    | "" -> [ iosCopy ]
    | androidRoot ->
        [ iosCopy
          Path.Combine(
              androidRoot,
              "mobile",
              "android",
              "app",
              "src",
              "main",
              "res",
              "raw",
              "webview_bridge.js"
          ) ]

for copy in copies do
    let copySource = readUtf8PreservingBom copy

    if copySource <> source then
        failwith $"Bridge copy drifted: {copy}"

printfn "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
