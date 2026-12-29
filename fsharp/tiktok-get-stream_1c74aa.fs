// abstraction-provenance: {"artifact_sha256": "05bb1b6bee934a922d0e1ef3c220507e6e8f114896144e53af0bf1e9e647120d", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "fsharp"}
// tiktok-get-stream.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Concurrent
open System.Diagnostics
open System.Globalization
open System.IO
open System.Text.Json
open System.Text.RegularExpressions
open System.Threading.Tasks
open Microsoft.Playwright

type StreamInfo =
    { url: string
      ``type``: string
      timestamp: string }

type CheckerOutput =
    { stdout: string
      stderr: string
      exitCode: int
      timedOut: bool }

let timestamp () =
    DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture)

let jsonOptions = JsonSerializerOptions(WriteIndented = true)

let writeJsonError value =
    Console.Error.WriteLine(JsonSerializer.Serialize(value))

let tryGetIsLive (output: string) =
    try
        use document = JsonDocument.Parse(output)
        let mutable property = Unchecked.defaultof<JsonElement>
        document.RootElement.TryGetProperty("isLive", &property)
        && property.ValueKind = JsonValueKind.True
    with _ ->
        false

let runChecker username =
    async {
        let checkerPath = Path.Combine(AppContext.BaseDirectory, "tiktok-check-profile.js")
        let startInfo = ProcessStartInfo("node")
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        startInfo.ArgumentList.Add(checkerPath)
        startInfo.ArgumentList.Add(username)

        use process = new Process(StartInfo = startInfo)

        try
            if not (process.Start()) then
                return
                    { stdout = ""
                      stderr = ""
                      exitCode = -1
                      timedOut = false }
            else
                let stdoutTask = process.StandardOutput.ReadToEndAsync()
                let stderrTask = process.StandardError.ReadToEndAsync()
                let waitTask = process.WaitForExitAsync()
                let! completed =
                    Task.WhenAny(waitTask, Task.Delay(60000))
                    |> Async.AwaitTask

                if not (Object.ReferenceEquals(completed, waitTask)) then
                    try
                        process.Kill(true)
                    with _ ->
                        ()

                    try
                        let! _ = process.WaitForExitAsync() |> Async.AwaitTask
                        ()
                    with _ ->
                        ()

                    let! stdout = stdoutTask |> Async.AwaitTask
                    let! stderr = stderrTask |> Async.AwaitTask

                    return
                        { stdout = stdout
                          stderr = stderr
                          exitCode = -1
                          timedOut = true }
                else
                    let! _ = waitTask |> Async.AwaitTask
                    let! stdout = stdoutTask |> Async.AwaitTask
                    let! stderr = stderrTask |> Async.AwaitTask

                    if stdout.Length > 1024 * 1024 || stderr.Length > 1024 * 1024 then
                        return
                            { stdout = ""
                              stderr = ""
                              exitCode = -1
                              timedOut = false }
                    else
                        return
                            { stdout = stdout
                              stderr = stderr
                              exitCode = process.ExitCode
                              timedOut = false }
        with _ ->
            return
                { stdout = ""
                  stderr = ""
                  exitCode = -1
                  timedOut = false }
    }

let verifyLiveStatus username =
    async {
        let! result = runChecker username
        let output =
            if result.exitCode = 0 && not result.timedOut then
                result.stdout
            else if String.IsNullOrEmpty(result.stdout) then
                result.stderr
            else
                result.stdout

        return tryGetIsLive output
    }

let rejectBusyNode () =
    let limitText = Environment.GetEnvironmentVariable("TIKTOK_MAX_LOAD_PER_CPU")
    let mutable limit = 0.0

    if not (Double.TryParse(limitText, NumberStyles.Float, CultureInfo.InvariantCulture, &limit))
       || Double.IsNaN(limit)
       || Double.IsInfinity(limit)
       || limit <= 0.0 then
        None
    else
        let cpuCount = max 1 Environment.ProcessorCount

        let load =
            try
                let fields = File.ReadAllText("/proc/loadavg").Split(' ', StringSplitOptions.RemoveEmptyEntries)
                if fields.Length = 0 then 0.0
                else Double.Parse(fields[0], CultureInfo.InvariantCulture)
            with _ ->
                0.0

        let normalizedLoad = load / float cpuCount

        if normalizedLoad > limit then
            Console.Error.WriteLine(
                $"NODE_BUSY normalizedLoad={normalizedLoad.ToString("F2", CultureInfo.InvariantCulture)} limit={limit.ToString(CultureInfo.InvariantCulture)}"
            )
            Some 75
        else
            None

let quality url =
    let suffixRanks =
        [| "_origin.", 600
           "_uhd_60.", 550
           "_uhd.", 540
           "_hd_60.", 500
           "_hd.", 450
           "_sd.", 350
           "_ld.", 250 |]

    match suffixRanks |> Array.tryFind (fun (suffix, _) -> url.Contains(suffix, StringComparison.Ordinal)) with
    | Some(_, rank) -> rank
    | None ->
        let matched = Regex.Match(url, @"(\d+)p")
        let mutable parsed = 0
        if matched.Success && Int32.TryParse(matched.Groups[1].Value, &parsed) then parsed else 0

let getStreamUrl username =
    async {
        let! isLive = verifyLiveStatus username

        if not isLive then
            writeJsonError
                {| username = username
                   isLive = false
                   error = "User is not currently live."
                   timestamp = timestamp () |}

            return false
        else
            let mutable browser: IBrowser option = None

            try
                let! playwright = Playwright.CreateAsync() |> Async.AwaitTask
                let! launchedBrowser =
                    playwright.Chromium.LaunchAsync(BrowserTypeLaunchOptions(Headless = true))
                    |> Async.AwaitTask

                browser <- Some launchedBrowser

                let contextOptions =
                    BrowserNewContextOptions(
                        UserAgent =
                            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
                    )

                let! context = launchedBrowser.NewContextAsync(contextOptions) |> Async.AwaitTask
                let! page = context.NewPageAsync() |> Async.AwaitTask
                let flvUrls = ConcurrentQueue<StreamInfo>()

                page.Request.Add(fun request ->
                    let url = request.Url
                    if url.Contains(".flv", StringComparison.Ordinal) || url.Contains("pull-flv", StringComparison.Ordinal) then
                        flvUrls.Enqueue(
                            { url = url
                              ``type`` = request.ResourceType
                              timestamp = timestamp () }
                        ))

                let navigationOptions =
                    PageGotoOptions(WaitUntil = Nullable<WaitUntilState>(WaitUntilState.Load), Timeout = 60000.0)

                let! _ =
                    page.GotoAsync($"https://www.tiktok.com/@{username}/live", navigationOptions)
                    |> Async.AwaitTask

                do! page.WaitForTimeoutAsync(3000.0) |> Async.AwaitTask

                let! acceptButton = page.QuerySelectorAsync("button[data-e2e=\"cookie-banner-accept\"]") |> Async.AwaitTask

                if not (isNull acceptButton) then
                    do! acceptButton.ClickAsync() |> Async.AwaitTask
                    do! page.WaitForTimeoutAsync(1000.0) |> Async.AwaitTask

                do! page.WaitForTimeoutAsync(8000.0) |> Async.AwaitTask
                do! page.WaitForTimeoutAsync(10000.0) |> Async.AwaitTask

                let! video = page.QuerySelectorAsync("video") |> Async.AwaitTask

                if not (isNull video) then
                    try
                        let! _ = video.EvaluateAsync("v => v.play()") |> Async.AwaitTask
                        ()
                    with _ ->
                        ()

                    do! page.WaitForTimeoutAsync(3000.0) |> Async.AwaitTask

                do! launchedBrowser.CloseAsync() |> Async.AwaitTask
                browser <- None
                playwright.Dispose()

                let collected = flvUrls.ToArray()
                let latestByUrl = Collections.Generic.Dictionary<string, StreamInfo>(StringComparer.Ordinal)
                let urlOrder = Collections.Generic.List<string>()

                for item in collected do
                    if latestByUrl.ContainsKey(item.url) then
                        latestByUrl[item.url] <- item
                    else
                        latestByUrl.Add(item.url, item)
                        urlOrder.Add(item.url)

                let uniqueUrls =
                    urlOrder
                    |> Seq.map (fun url -> latestByUrl[url])
                    |> Seq.sortByDescending (fun item -> quality item.url)
                    |> Seq.toArray

                if uniqueUrls.Length > 0 then
                    Console.Out.WriteLine(
                        JsonSerializer.Serialize(
                            {| username = username
                               isLive = true
                               streamCount = uniqueUrls.Length
                               streams = uniqueUrls
                               vlcCommand = $"vlc \"{uniqueUrls[0].url}\""
                               timestamp = timestamp () |},
                            jsonOptions
                        )
                    )

                    return true
                else
                    writeJsonError
                        {| username = username
                           isLive = false
                           error = "No stream URLs found - user may not be live"
                           timestamp = timestamp () |}

                    return false
            with error ->
                match browser with
                | Some activeBrowser ->
                    try
                        do! activeBrowser.CloseAsync() |> Async.AwaitTask
                    with _ ->
                        ()
                | None ->
                    ()

                writeJsonError
                    {| error = true
                       message = error.Message
                       timestamp = timestamp () |}

                return false
    }

[<EntryPoint>]
let main _ =
    let arguments = Environment.GetCommandLineArgs()

    if arguments.Length < 2 || String.IsNullOrEmpty(arguments[1]) then
        Console.Error.WriteLine("Usage: node tiktok-get-stream.js <username>")
        1
    else
        let username = arguments[1].TrimStart([| '@' |])

        if String.IsNullOrEmpty(username) then
            Console.Error.WriteLine("Username must not be empty")
            1
        else
            match rejectBusyNode () with
            | Some exitCode -> exitCode
            | None ->
                try
                    let success = getStreamUrl username |> Async.RunSynchronously
                    if success then 0 else 1
                with error ->
                    writeJsonError
                        {| error = true
                           message = error.Message
                           timestamp = timestamp () |}
                    1
