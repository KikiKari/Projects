// abstraction-provenance: {"artifact_sha256": "8ed492926da2db19343fc1ba51f55a5f5fbad756a514ec0c72d2490bf8dfbe5e", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "fsharp"}
// tiktok-get-stream.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Text
open System.Text.Json
open System.Text.Json.Nodes
open System.Text.RegularExpressions
open System.Threading.Tasks
open Microsoft.Playwright

type ExtractionResult = Dictionary<string, obj>

type FallbackExecution =
    { Code: int
      Stdout: string
      Stderr: string }

let fallbackTimeoutMs = 45000
let fallbackMaxOutput = 1024 * 1024

let log (message: string) =
    Console.Error.WriteLine(message)

let timestamp () =
    DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'")

let result (items: (string * obj) list) =
    let value = ExtractionResult(StringComparer.Ordinal)
    for key, item in items do
        value[key] <- item
    value

let getNode (node: JsonNode) (key: string) =
    if isNull node then null else node[key]

let nodeString (node: JsonNode) =
    if isNull node then null
    else
        try node.GetValue<string>()
        with _ -> node.ToJsonString()

let nodeBool (node: JsonNode) =
    if isNull node then false
    else
        try node.GetValue<bool>()
        with _ -> false

let resultString (value: ExtractionResult) (key: string) =
    match value.TryGetValue(key) with
    | true, (:? string as text) -> text
    | _ -> ""

let makeFailure status methodName username message =
    result
        [ "success", box false
          "status", box status
          "method", box methodName
          "username", box username
          "message", box message ]

let normalizeUsername (input: string) =
    let username =
        input.Trim()
        |> fun value -> if value.StartsWith("@", StringComparison.Ordinal) then value.Substring(1) else value

    if String.IsNullOrWhiteSpace(username)
       || not (Regex.IsMatch(username, "^[A-Za-z0-9._]+$")) then
        invalidArg "username" "Invalid TikTok username"
    username

let qualityKeyFromUrl (url: string) =
    let lower = url.ToLowerInvariant()
    if lower.Contains("_origin.flv") then "original"
    elif lower.Contains("_uhd_60.flv") then "1080p60"
    elif lower.Contains("_hd_60.flv") then "720p60"
    elif lower.Contains("_hd.flv") then "720p"
    elif lower.Contains("_sd.flv") then "540p"
    elif lower.Contains("_ld.flv") then "360p"
    else "unknown"

let isAllowedStreamUrl (url: string) =
    match Uri.TryCreate(url, UriKind.Absolute) with
    | true, uri ->
        let host = uri.Host.ToLowerInvariant()
        uri.Scheme = Uri.UriSchemeHttps
        && uri.AbsolutePath.EndsWith(".flv", StringComparison.OrdinalIgnoreCase)
        && (host = "tiktokcdn.com" || host.EndsWith(".tiktokcdn.com", StringComparison.Ordinal))
    | _ -> false

let isSuccessfulStreamResponse status url =
    status >= 200 && status < 300 && isAllowedStreamUrl url

let normalizeExtractorResult (value: JsonNode) methodName username =
    let success = nodeBool (getNode value "success")
    let status = nodeString (getNode value "status")
    let returnedMethod =
        let item = nodeString (getNode value "method")
        if String.IsNullOrWhiteSpace(item) then methodName else item
    let returnedUsername =
        let item = nodeString (getNode value "username")
        if String.IsNullOrWhiteSpace(item) then username else item

    let copied = result []
    if not (isNull value) then
        match value with
        | :? JsonObject as obj ->
            for KeyValue(key, item) in obj do
                if not (isNull item) then copied[key] <- box (item.DeepClone())
        | _ -> ()

    copied["method"] <- box returnedMethod
    copied["username"] <- box returnedUsername

    if success then
        let url = nodeString (getNode value "url")
        if isAllowedStreamUrl url then
            copied["success"] <- box true
            if String.IsNullOrWhiteSpace(status) then copied["status"] <- box "live"
            if String.IsNullOrWhiteSpace(nodeString (getNode value "timestamp")) then
                copied["timestamp"] <- box (timestamp ())
            copied
        else
            makeFailure "technical_error" methodName username "Extractor returned an invalid stream URL"
    else
        copied["success"] <- box false
        if String.IsNullOrWhiteSpace(status) then copied["status"] <- box "technical_error"
        copied

let enforceLoadLimit (_: string) = ()
let forcedOffline (_: string) (_: string) = false

let readBounded (reader: StreamReader) =
    task {
        let buffer = Array.zeroCreate<char> 8192
        let builder = StringBuilder()
        let mutable byteCount = 0
        let mutable overflow = false
        let mutable finished = false

        while not finished do
            let! count = reader.ReadAsync(buffer.AsMemory(0, buffer.Length))
            if count = 0 then
                finished <- true
            else
                let chunk = String(buffer, 0, count)
                let size = Encoding.UTF8.GetByteCount(chunk)
                if byteCount + size > fallbackMaxOutput then
                    overflow <- true
                elif not overflow then
                    builder.Append(chunk) |> ignore
                    byteCount <- byteCount + size

        return builder.ToString(), overflow
    }

let runFallback (scriptPath: string) (args: string list) =
    task {
        use child = new Process()
        child.StartInfo.FileName <- "bash"
        child.StartInfo.UseShellExecute <- false
        child.StartInfo.RedirectStandardOutput <- true
        child.StartInfo.RedirectStandardError <- true
        child.StartInfo.RedirectStandardInput <- false
        child.StartInfo.CreateNoWindow <- true
        child.StartInfo.ArgumentList.Add(scriptPath)
        for argument in args do
            child.StartInfo.ArgumentList.Add(argument)

        try
            if not (child.Start()) then
                return { Code = 2; Stdout = ""; Stderr = "failed to start fallback process" }
            else
                let stdoutTask = readBounded child.StandardOutput
                let stderrTask = readBounded child.StandardError
                let exitTask = child.WaitForExitAsync()
                let timeoutTask = Task.Delay(fallbackTimeoutMs)
                let! completed = Task.WhenAny(exitTask, timeoutTask)

                let timedOut = completed = timeoutTask
                if timedOut then
                    try child.Kill(true) with _ -> ()
                    try
                        let! _ = Task.WhenAny(exitTask, Task.Delay(3000))
                        ()
                    with _ -> ()

                let! stdoutResult = stdoutTask
                let! stderrResult = stderrTask
                if not timedOut then do! exitTask

                if stdoutResult |> snd || stderrResult |> snd then
                    return { Code = 2; Stdout = ""; Stderr = "fallback output exceeded limit" }
                elif timedOut then
                    let error = (stderrResult |> fst) + "\nfallback timeout"
                    return { Code = 2; Stdout = stdoutResult |> fst; Stderr = error.Trim() }
                else
                    return
                        { Code = child.ExitCode
                          Stdout = (stdoutResult |> fst).Trim()
                          Stderr = (stderrResult |> fst).Trim() }
        with error ->
            return { Code = 2; Stdout = ""; Stderr = error.Message }
    }

let parseFallbackResult methodName username execution =
    let candidates = [ execution.Stdout; execution.Stderr ]
    let mutable parsed = None

    for text in candidates do
        if parsed.IsNone && not (String.IsNullOrWhiteSpace(text)) then
            try
                let value = JsonNode.Parse(text)
                match value with
                | :? JsonObject -> parsed <- Some(normalizeExtractorResult value methodName username)
                | _ -> ()
            with _ -> ()

    match parsed with
    | Some value -> value
    | None ->
        let status = if execution.Code = 75 then "overloaded" else "technical_error"
        makeFailure status methodName username
            (if String.IsNullOrWhiteSpace(execution.Stderr) then
                 $"fallback exited {execution.Code}"
             else execution.Stderr)

let playwrightPreflight () =
    try
        let executable = Microsoft.Playwright.Program.Main
        ignore executable
        Choice1Of2 ()
    with error ->
        Choice2Of2 $"Playwright Chromium unavailable: {error.Message}"

let humanDelay minValue maxValue =
    Random.Shared.Next(minValue, maxValue + 1)

let waitHuman (page: IPage) minValue maxValue =
    page.WaitForTimeoutAsync(float (humanDelay minValue maxValue))

let handlePopups (page: IPage) =
    task {
        let mutable closed = false

        let dsgvoSelectors =
            [ "button:has-text(\"Verstanden\")"
              "[data-e2e=\"cookie-banner-accept\"]"
              "button:has-text(\"Accept\")"
              "button:has-text(\"Akzeptieren\")"
              "button:has-text(\"Alle akzeptieren\")"
              "button:has-text(\"Allow all\")"
              "button:has-text(\"Accept all\")"
              "[data-testid=\"cookie-policy-banner-accept\"]" ]

        let mutable foundCookie = false
        for selector in dsgvoSelectors do
            if not foundCookie then
                try
                    let! button =
                        page.WaitForSelectorAsync(
                            selector,
                            PageWaitForSelectorOptions(State = Nullable(WaitForSelectorState.Visible), Timeout = Nullable(3000.0))
                        )
                    if not (isNull button) then
                        do! button.ClickAsync()
                        do! waitHuman page 1000 2000
                        closed <- true
                        foundCookie <- true
                with _ -> ()

        try
            let! loginText = page.QuerySelectorAsync("text=\"Bei TikTok anmelden\"")
            if not (isNull loginText) then
                let! closeButton =
                    page.QuerySelectorAsync(
                        "div[role=\"dialog\"] [aria-label=\"Close\"], div[role=\"dialog\"] button[aria-label=\"Schließen\"], div[role=\"dialog\"] svg"
                    )
                if not (isNull closeButton) then
                    do! closeButton.ClickAsync()
                    do! waitHuman page 1000 2000
                    closed <- true
        with _ -> ()

        try
            let! skipButton =
                page.QuerySelectorAsync("button:has-text(\"Jetzt nicht\"), button:has-text(\"Not now\")")
            if not (isNull skipButton) then
                do! skipButton.ClickAsync()
                do! waitHuman page 1000 2000
                closed <- true
        with _ -> ()

        return closed
    }

let checkRestrictions (page: IPage) =
    task {
        let restrictionTexts =
            [ "text=\"Bei TikTok anmelden\""
              "text=/Dieses LIVE enthält Themen/"
              "text=\"Melde dich an für das vollständige Erlebnis\""
              "text=/Melde dich an für das volle/"
              "text=\"Log in to TikTok\""
              "text=/mature content/"
              "text=/age-restricted/" ]

        let mutable found = None
        for selector in restrictionTexts do
            if found.IsNone then
                try
                    let! element = page.QuerySelectorAsync(selector)
                    if not (isNull element) then
                        let! visible = element.IsVisibleAsync()
                        if visible then
                            let reason =
                                selector.Replace("text=", "").Replace("/", "").Replace("\"", "")
                            found <- Some reason
                with _ -> ()

        return
            match found with
            | Some reason -> true, reason
            | None -> false, ""
    }

let extractWithPlaywright username qualityPreference =
    task {
        match playwrightPreflight () with
        | Choice2Of2 error ->
            return result
                [ "success", box false
                  "method", box "playwright"
                  "status", box "dependency_missing"
                  "error", box error ]
        | Choice1Of2 () ->
            let mutable browser: IBrowser option = None
            try
                let! playwright = Playwright.CreateAsync()
                let! launched =
                    playwright.Chromium.LaunchAsync(
                        BrowserTypeLaunchOptions(
                            Headless = Nullable(true),
                            Args = [| "--no-sandbox"; "--disable-setuid-sandbox"; "--disable-gpu"; "--disable-dev-shm-usage" |]
                        )
                    )
                browser <- Some launched

                let! context =
                    launched.NewContextAsync(
                        BrowserNewContextOptions(
                            UserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                            ViewportSize = Nullable(Width = 1920, Height = 1080)
                        )
                    )
                let! page = context.NewPageAsync()
                let collectedUrls = ResizeArray<string>()

                page.Response.Add(fun response ->
                    try
                        let url = response.Url
                        if collectedUrls.Count < 100 && isSuccessfulStreamResponse response.Status url then
                            collectedUrls.Add(url)
                    with _ -> ())

                do!
                    page.GotoAsync(
                        $"https://www.tiktok.com/@{username}/live",
                        PageGotoOptions(
                            WaitUntil = Nullable(WaitUntilState.DOMContentLoaded),
                            Timeout = Nullable(30000.0)
                        )
                    )
                    :> Task

                let! _ = handlePopups page
                do! waitHuman page 3000 5000
                try
                    do!
                        page.WaitForLoadStateAsync(
                            LoadState.NetworkIdle,
                            PageWaitForLoadStateOptions(Timeout = Nullable(10000.0))
                        )
                with _ -> ()

                let! restricted, reason = checkRestrictions page
                if restricted then
                    log $"Playwright: Stream restricted - {reason}"
                    return result
                        [ "success", box false
                          "method", box "playwright"
                          "status", box "restricted"
                          "restricted", box true
                          "reason", box reason ]
                else
                    try
                        let! video = page.QuerySelectorAsync("video")
                        if not (isNull video) then
                            try
                                let! _ = video.EvaluateAsync("v => v.play()")
                                ()
                            with _ -> ()
                    with _ -> ()

                    do! waitHuman page 8000 12000
                    let! _ = handlePopups page
                    do! waitHuman page 3000 5000

                    let! restrictedAgain, reasonAgain = checkRestrictions page
                    if restrictedAgain then
                        log $"Playwright: Stream became restricted after wait - {reasonAgain}"
                        return result
                            [ "success", box false
                              "method", box "playwright"
                              "status", box "restricted"
                              "restricted", box true
                              "reason", box reasonAgain ]
                    elif collectedUrls.Count = 0 then
                        log "Playwright: No FLV URLs captured via network monitoring."
                        return result
                            [ "success", box false
                              "method", box "playwright"
                              "status", box "offline"
                              "restricted", box false
                              "reason", box "No FLV URLs found" ]
                    else
                        let uniqueUrls =
                            collectedUrls
                            |> Seq.distinctBy (fun url -> url.Split('?')[0])
                            |> Seq.toList

                        let qualityOrder =
                            match qualityPreference with
                            | "original"
                            | "auto" -> [ "_origin.flv"; "_uhd_60.flv"; "_hd_60.flv"; "_hd.flv"; "_sd.flv"; "_ld.flv" ]
                            | "1080p60" -> [ "_uhd_60.flv"; "_hd_60.flv"; "_hd.flv"; "_sd.flv"; "_ld.flv" ]
                            | "720p60" -> [ "_hd_60.flv"; "_hd.flv"; "_sd.flv"; "_ld.flv" ]
                            | "720p" -> [ "_hd.flv"; "_sd.flv"; "_ld.flv" ]
                            | "540p" -> [ "_sd.flv"; "_ld.flv" ]
                            | "360p" -> [ "_ld.flv" ]
                            | _ -> []

                        let bestUrl =
                            qualityOrder
                            |> List.tryPick (fun suffix -> uniqueUrls |> List.tryFind (fun url -> url.Contains(suffix)))
                            |> function
                                | Some url -> Some url
                                | None when qualityPreference = "auto" || qualityPreference = "original" ->
                                    uniqueUrls |> List.tryHead
                                | None -> None

                        match bestUrl with
                        | None ->
                            return result
                                [ "success", box false
                                  "method", box "playwright"
                                  "status", box "quality_unavailable"
                                  "reason", box $"Requested quality {qualityPreference} was not captured in this fresh browser session" ]
                        | Some selected ->
                            let allUrls =
                                uniqueUrls
                                |> List.map (fun url ->
                                    result
                                        [ "url", box url
                                          "quality", box (qualityKeyFromUrl url) ])
                            return result
                                [ "success", box true
                                  "status", box "live"
                                  "method", box "playwright"
                                  "username", box username
                                  "url", box selected
                                  "quality", box qualityPreference
                                  "allUrls", box allUrls
                                  "allUrlsCount", box uniqueUrls.Length
                                  "timestamp", box (timestamp ()) ]
            with error ->
                log $"Playwright error: {error.Message}"
                return result
                    [ "success", box false
                      "method", box "playwright"
                      "status", box "technical_error"
                      "error", box error.Message ]
            finally
                match browser with
                | Some value ->
                    try do! value.CloseAsync() with _ -> ()
                | None -> ()
    }

let tryStreamlink username quality =
    task {
        let scriptPath =
            Path.Combine(AppContext.BaseDirectory, "extraction-methods", "extract-tiktok-streamlink.sh")
        let! execution = runFallback scriptPath [ username; quality; "--json" ]
        return parseFallbackResult "streamlink" username execution
    }

let tryYtDlp username quality =
    task {
        let formats =
            dict
                [ "original", "hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld"
                  "1080p60", "hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld"
                  "720p60", "hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld"
                  "720p", "hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld"
                  "540p", "hls-sd/hls-ld/flv-sd/flv-ld"
                  "360p", "hls-ld/flv-ld"
                  "auto", "hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld" ]

        let scriptPath =
            Path.Combine(AppContext.BaseDirectory, "extraction-methods", "extract-tiktok-yt-dlp.sh")
        let! execution = runFallback scriptPath [ username; formats[quality]; "--json" ]
        return parseFallbackResult "yt-dlp" username execution
    }

let classifyFinalFailure (results: ExtractionResult list) =
    let statuses = results |> List.map (fun item -> resultString item "status")
    if statuses |> List.exists ((=) "offline") then "offline"
    elif statuses |> List.exists ((=) "dependency_missing") then "dependency_missing"
    elif statuses |> List.exists ((=) "quality_unavailable") then "quality_unavailable"
    else "technical_error"

let getStreamUrl username qualityPreference =
    task {
        let initialTimestamp = timestamp ()

        log $"[1/3] Trying Playwright for @{username}..."
        let! playwrightResult = extractWithPlaywright username qualityPreference
        if nodeBool (JsonValue.Create(resultString playwrightResult "success")) then
            playwrightResult["timestamp"] <- box initialTimestamp
            return playwrightResult
        elif resultString playwrightResult "status" = "restricted"
             || resultString playwrightResult "status" = "overloaded" then
            return playwrightResult
        else
            let reason =
                let value = resultString playwrightResult "reason"
                if value <> "" then value else resultString playwrightResult "error"
            log $"Playwright result: {if reason = "" then "failed" else reason}"

            log $"[2/3] Trying streamlink for @{username} (quality: {qualityPreference})..."
            let! streamlinkResult = tryStreamlink username qualityPreference
            if resultString streamlinkResult "success" = "true" then
                return streamlinkResult
            elif resultString streamlinkResult "status" = "restricted"
                 || resultString streamlinkResult "status" = "overloaded" then
                return streamlinkResult
            else
                let reason =
                    let value = resultString streamlinkResult "message"
                    if value <> "" then value else resultString streamlinkResult "error"
                log $"Streamlink result: {if reason = "" then "failed" else reason}"

                log $"[3/3] Trying yt-dlp for @{username}..."
                let! ytResult = tryYtDlp username qualityPreference
                if resultString ytResult "success" = "true" then
                    return ytResult
                elif resultString ytResult "status" = "restricted"
                     || resultString ytResult "status" = "overloaded" then
                    return ytResult
                else
                    let reason =
                        let value = resultString ytResult "message"
                        if value <> "" then value else resultString ytResult "error"
                    log $"yt-dlp result: {if reason = "" then "failed" else reason}"

                    let status = classifyFinalFailure [ playwrightResult; streamlinkResult; ytResult ]
                    let getReason (value: ExtractionResult) first second =
                        let primary = resultString value first
                        if primary <> "" then primary
                        else
                            let alternate = resultString value second
                            if alternate = "" then null else alternate

                    return result
                        [ "success", box false
                          "status", box status
                          "username", box username
                          "message", box "All extraction methods failed (Playwright, streamlink, yt-dlp)."
                          "playwrightReason", box (getReason playwrightResult "reason" "error")
                          "streamlinkReason", box (getReason streamlinkResult "message" "error")
                          "ytdlpReason", box (getReason ytResult "message" "error")
                          "timestamp", box initialTimestamp ]
    }

let exitCodeForResult (value: ExtractionResult) =
    if resultString value "success" = "true" then 0
    else
        match resultString value "status" with
        | "offline"
        | "restricted"
        | "quality_unavailable" -> 1
        | "overloaded" -> 75
        | "dependency_missing"
        | "technical_error" -> 2
        | _ -> 1

let jsonOptions = JsonSerializerOptions(WriteIndented = true)

[<EntryPoint>]
let main argv =
    if argv.Length < 1 then
        Console.Error.WriteLine("Usage: dotnet tiktok-get-stream.dll <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]")
        1
    else
        let cliUsername =
            try
                normalizeUsername argv[0]
            with error ->
                Console.Error.WriteLine(error.Message)
                ""

        if cliUsername = "" then
            64
        else
            enforceLoadLimit "playwright_streamlink_ytdlp"
            if forcedOffline "playwright_streamlink_ytdlp" cliUsername then
                1
            else
                let cliQuality =
                    argv
                    |> Array.skip 1
                    |> Array.tryFind (fun argument -> not (argument.StartsWith("--", StringComparison.Ordinal)))
                    |> Option.defaultValue "auto"

                let cliJson = argv |> Array.contains "--json"
                let validQualities = [ "original"; "1080p60"; "720p60"; "720p"; "540p"; "360p"; "auto" ]

                if not (List.contains cliQuality validQualities) then
                    Console.Error.WriteLine("Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto")
                    64
                else
                    try
                        let output = getStreamUrl cliUsername cliQuality |> fun work -> work.GetAwaiter().GetResult()
                        if cliJson then
                            let serialized =
                                output
                                |> Seq.map (fun pair -> pair.Key, pair.Value)
                                |> dict
                                |> fun value -> JsonSerializer.Serialize(value, jsonOptions)
                            Console.WriteLine(serialized)
                        elif resultString output "success" = "true" then
                            Console.WriteLine(resultString output "url")
                        else
                            Console.Error.WriteLine(resultString output "message")
                        exitCodeForResult output
                    with error ->
                        Console.Error.WriteLine($"Unhandled error: {error.Message}")
                        2
