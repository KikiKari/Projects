// abstraction-provenance: {"artifact_sha256": "7f0e5a5fcab2abfd9647550482b87aa60f5bafcb7f7390ce415f7356900bb840", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "fsharp"}
// test_mobile_bridge.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

let assertContains (needle: string) =
    if not (source.Contains needle) then
        failwith (sprintf "Expected bridge source to contain: %s" needle)

let assertNotContains (needle: string) =
    if source.Contains needle then
        failwith (sprintf "Expected bridge source not to contain: %s" needle)

let sourceDirectory = __SOURCE_DIRECTORY__
let root = Path.GetFullPath(Path.Combine(sourceDirectory, ".."))
let bridgePath = Path.Combine(root, "mobile-shared", "webview-bridge.js")
let source = File.ReadAllText bridgePath

let psi = ProcessStartInfo()
psi.FileName <- "node"
psi.Arguments <- sprintf "--check \"%s\"" bridgePath
psi.UseShellExecute <- false
psi.RedirectStandardOutput <- true
psi.RedirectStandardError <- true
use proc = Process.Start psi
let stdout = proc.StandardOutput.ReadToEnd()
let stderr = proc.StandardError.ReadToEnd()
proc.WaitForExit()
if proc.ExitCode <> 0 then
    failwith (sprintf "Syntax error in %s: %s%s" bridgePath stderr stdout)

assertContains "location.hostname !== \"www.tiktok.com\""
assertContains "root.top === root"
assertContains "if (!isTop) return"
assertContains "MAX_MESSAGE_BYTES = 64 * 1024"
assertContains "MAX_AUDIO_SECONDS = 12"
assertContains "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"
assertContains "ALLOWED_COMMANDS"
assertContains "\"set-auto-reconnect\""
assertContains "\"set-limiter\""
assertContains "\"scan-recommendations\""
assertContains "\"cancel-recommendation-scan\""
assertContains "MAX_MEDIA_URLS = 12"
assertContains "const mediaUrls = new Map()"
assertContains "emit(\"media-url\""
assertContains "addEventListener(\"message\""
assertNotContains ".send ="
assertNotContains "document.cookie"
assertNotContains "localStorage"
assertContains "FORCE_RETURN_KEY = \"tlc-force-return\""
assertContains "sessionStorage.getItem(FORCE_RETURN_KEY)"
assertNotContains "sessionStorage.clear"
assertNotContains "innerHTML"

let copies =
    [ Path.GetFullPath(Path.Combine(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"))
      Path.GetFullPath(Path.Combine(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")) ]

for copy in copies do
    let copySource = File.ReadAllText copy
    if copySource <> source then
        failwith (sprintf "Bridge copy drifted: %s" copy)

printfn "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
