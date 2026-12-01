// abstraction-provenance: {"artifact_sha256": "975c2c7bb11834fd28f5931728a7cf539c94d60303f2a9fc0ff257f17419f0bd", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "fsharp"}
// test_mobile_bridge.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

let root = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let bridgePath = Path.Combine(root, "mobile-shared", "webview-bridge.js")
let source = File.ReadAllText(bridgePath)

// Try to compile the JavaScript to validate syntax
try
    use process = new Process()
    process.StartInfo.FileName <- "node"
    process.StartInfo.Arguments <- "--check"
    process.StartInfo.UseShellExecute <- false
    process.StartInfo.RedirectStandardInput <- true
    process.StartInfo.RedirectStandardOutput <- true
    process.StartInfo.RedirectStandardError <- true
    process.Start()
    
    use stdin = process.StandardInput
    stdin.Write(source)
    stdin.Close()
    
    process.WaitForExit()
    if process.ExitCode <> 0 then
        failwith $"JavaScript compilation failed: {process.StandardError.ReadToEnd()}"
with
| :? FileNotFoundException -> 
    Console.WriteLine("Warning: Node.js not found, skipping JavaScript syntax check")

let assertContains text = 
    if not (source.Contains(text)) then
        failwith $"Source does not contain: {text}"

let assertNotContains text = 
    if source.Contains(text) then
        failwith $"Source should not contain: {text}"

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

let copies = [
    Path.Combine(root, "..", "mobile", "ios", "Resources", "webview-bridge.js")
    Path.Combine(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
]

for copyPath in copies do
    let copyContent = File.ReadAllText(copyPath)
    if copyContent <> source then
        failwith $"Bridge copy drifted: {copyPath}"

Console.WriteLine("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
