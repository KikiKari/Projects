// abstraction-provenance: {"artifact_sha256": "1704bfab96ff8cd404a845adce44f32aca6b7fcef744b17092b762277776210b", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "fsharp"}
// test_mobile_bridge.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Collections.Generic

let assertOk condition message =
    if not condition then failwith message

let validateJsSyntax (code: string) =
    let mutable i = 0
    let stack = Stack<char>()
    let n = code.Length
    let mutable inSingle = false
    let mutable inDouble = false
    let mutable inTemplate = false
    let mutable inLineComment = false
    let mutable inBlockComment = false
    let mutable escaped = false
    while i < n do
        let c = code.[i]
        if inLineComment then
            if c = '\n' then inLineComment <- false
        elif inBlockComment then
            if c = '*' && i + 1 < n && code.[i+1] = '/' then
                inBlockComment <- false
                i <- i + 1
        elif inSingle then
            if escaped then escaped <- false
            elif c = '\\' then escaped <- true
            elif c = '\'' then inSingle <- false
        elif inDouble then
            if escaped then escaped <- false
            elif c = '\\' then escaped <- true
            elif c = '"' then inDouble <- false
        elif inTemplate then
            if escaped then escaped <- false
            elif c = '\\' then escaped <- true
            elif c = '`' then inTemplate <- false
        else
            match c with
            | '/' when i + 1 < n && code.[i+1] = '/' ->
                inLineComment <- true
                i <- i + 1
            | '/' when i + 1 < n && code.[i+1] = '*' ->
                inBlockComment <- true
                i <- i + 1
            | '\'' -> inSingle <- true
            | '"' -> inDouble <- true
            | '`' -> inTemplate <- true
            | '(' | '[' | '{' -> stack.Push(c)
            | ')' ->
                if stack.Count = 0 || stack.Pop() <> '(' then failwith "Unbalanced parentheses"
            | ']' ->
                if stack.Count = 0 || stack.Pop() <> '[' then failwith "Unbalanced brackets"
            | '}' ->
                if stack.Count = 0 || stack.Pop() <> '{' then failwith "Unbalanced braces"
            | _ -> ()
        i <- i + 1
    if inSingle || inDouble || inTemplate then failwith "Unterminated string literal"
    if inBlockComment then failwith "Unterminated block comment"
    if stack.Count > 0 then failwith "Unbalanced delimiters"

[<EntryPoint>]
let main argv =
    let root = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
    let bridgePath = Path.Combine(root, "mobile-shared", "webview-bridge.js")
    let source = File.ReadAllText(bridgePath)
    validateJsSyntax source

    assertOk (source.Contains("location.hostname !== \"www.tiktok.com\"")) "missing hostname guard"
    assertOk (source.Contains("root.top === root")) "missing top frame check"
    assertOk (source.Contains("if (!isTop) return")) "missing isTop return"
    assertOk (source.Contains("MAX_MESSAGE_BYTES = 64 * 1024")) "missing MAX_MESSAGE_BYTES"
    assertOk (source.Contains("MAX_AUDIO_SECONDS = 12")) "missing MAX_AUDIO_SECONDS"
    assertOk (source.Contains("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")) "missing cooldown"
    assertOk (source.Contains("ALLOWED_COMMANDS")) "missing ALLOWED_COMMANDS"
    assertOk (source.Contains("\"set-auto-reconnect\"")) "missing set-auto-reconnect"
    assertOk (source.Contains("\"set-limiter\"")) "missing set-limiter"
    assertOk (source.Contains("\"scan-recommendations\"")) "missing scan-recommendations"
    assertOk (source.Contains("\"cancel-recommendation-scan\"")) "missing cancel-recommendation-scan"
    assertOk (source.Contains("MAX_MEDIA_URLS = 12")) "missing MAX_MEDIA_URLS"
    assertOk (source.Contains("const mediaUrls = new Map()")) "missing mediaUrls map"
    assertOk (source.Contains("emit(\"media-url\"")) "missing media-url emit"
    assertOk (source.Contains("addEventListener(\"message\"")) "missing message listener"
    assertOk (not (source.Contains(".send ="))) "unexpected .send assignment"
    assertOk (not (source.Contains("document.cookie"))) "unexpected document.cookie"
    assertOk (not (source.Contains("localStorage"))) "unexpected localStorage"
    assertOk (source.Contains("FORCE_RETURN_KEY = \"tlc-force-return\"")) "missing FORCE_RETURN_KEY"
    assertOk (source.Contains("sessionStorage.getItem(FORCE_RETURN_KEY)")) "missing sessionStorage getItem"
    assertOk (not (source.Contains("sessionStorage.clear"))) "unexpected sessionStorage.clear"
    assertOk (not (source.Contains("innerHTML"))) "unexpected innerHTML"

    let iosRoot = Environment.GetEnvironmentVariable("TLC_IOS_ROOT")
    let copies =
        [ if not (String.IsNullOrEmpty(iosRoot)) then
              yield Path.Combine(iosRoot, "mobile", "ios", "Resources", "webview-bridge.js")
          yield Path.Combine(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js") ]

    for copy in copies do
        let copySource = File.ReadAllText(copy)
        if copySource <> source then
            failwith (sprintf "Bridge copy drifted: %s" copy)

    printfn "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
    0
