// abstraction-provenance: {"artifact_sha256": "c0b18d48678d41a4583858b73085754ca4a9cd41435485a073a0ceed6a44ebad", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "fsharp"}
// tiktok-get-stream.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Globalization
open System.IO
open System.Text.Json
open System.Text.RegularExpressions
open System.Threading.Tasks
open Microsoft.Playwright

module TikTokGetStream =
    let private methodName = "playwright_network_basic"

    let private timestamp () =
        DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture)

    let private normalizeUsername (value: string) =
        if String.IsNullOrWhiteSpace(value) then
            invalidArg "username" "A username is required."

        let normalized =
            value.Trim().TrimStart('@').Trim()

        if not (Regex.IsMatch(normalized, "^[A-Za-z0-9._]{1,24}$")) then
            invalidArg "username" "Invalid TikTok username."

        normalized

    let private enforceLoadLimit () =
        let value =
            Environment.GetEnvironmentVariable("TIKTOK_OVERLOAD")
            |> Option.ofObj

        match value with
        | Some configured
            when String.Equals(configured, "1", StringComparison.OrdinalIgnoreCase)
                 || String.Equals(configured, "true", StringComparison.OrdinalIgnoreCase)
                 || String.Equals(configured, methodName, StringComparison.OrdinalIgnoreCase) ->
            true
        | _ -> false

    let private forcedOffline (username: string) =
        match Environment.GetEnvironmentVariable("TIKTOK_FORCE_OFFLINE") with
        | null -> false
        | value when String.Equals(value, "1", StringComparison.OrdinalIgnoreCase)
                     || String.Equals(value, "true", StringComparison.OrdinalIgnoreCase) -> true
        | value -> String.Equals(value.TrimStart('@'), username, StringComparison.OrdinalIgnoreCase)

    let private isSuccessfulStreamResponse (status: int) (url: string) =
        try
            let uri = Uri(url)
            let host = uri.Host.ToLowerInvariant()

            let isTikTokCdn =
                [| "tiktokcdn.com"
                   "tiktokcdn-us.com"
                   "tiktokcdn-eu.com"
                   "tiktokcdn-in.com"
                   "tiktokv.com" |]
                |> Array.exists (fun suffix ->
                    host = suffix || host.EndsWith("." + suffix, StringComparison.Ordinal))

            status >= 200
            && status < 300
            && uri.Scheme = Uri.UriSchemeHttps
            && isTikTokCdn
            && uri.AbsolutePath.EndsWith(".flv", StringComparison.OrdinalIgnoreCase)
        with _ ->
            false

    let private qualityNumber (url: string) =
        let matched = Regex.Match(url, "(\\d+)p")

        if matched.Success then
            match Int32.TryParse(matched.Groups[1].Value, NumberStyles.Integer, CultureInfo.InvariantCulture) with
            | true, quality -> quality
            | _ -> 0
        else
            0

    let private qualityKeyFromUrl (url: string) =
        let matched = Regex.Match(url, "(\\d+)p")

        if matched.Success then matched.Value else ""

    let private isExecutable (path: string) =
        if not (File.Exists(path)) then
            false
        elif OperatingSystem.IsWindows() then
            true
        else
            try
                let mode = File.GetUnixFileMode(path)
                let executeBits =
                    UnixFileMode.UserExecute
                    ||| UnixFileMode.GroupExecute
                    ||| UnixFileMode.OtherExecute

                (mode &&& executeBits) <> enum<UnixFileMode> 0
            with _ ->
                false

    let private serialize (value: obj) =
        JsonSerializer.Serialize(value)

    let private run (username: string) (jsonOutput: bool) =
        task {
            let mutable playwright: IPlaywright = null
            let mutable browser: IBrowser = null

            try
                playwright <- Playwright.CreateAsync().GetAwaiter().GetResult()

                let executablePath = playwright.Chromium.ExecutablePath

                if not (isExecutable executablePath) then
                    let error =
                        {| error = true
                           status = "dependency_missing"
                           method = methodName
                           message = $"Playwright Chromium unavailable: Chromium executable is missing or not executable: {executablePath}"
                           timestamp = timestamp () |}

                    Console.Error.WriteLine(serialize error)
                    return 2
                else
                    let launchOptions = BrowserTypeLaunchOptions()
                    launchOptions.Headless <- true
                    browser <- playwright.Chromium.LaunchAsync(launchOptions).GetAwaiter().GetResult()

                    let contextOptions = BrowserNewContextOptions()
                    contextOptions.UserAgent <-
                        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"

                    let! context = browser.NewContextAsync(contextOptions)
                    let! page = context.NewPageAsync()

                    let flvUrls = ResizeArray<string * int * string>()
                    let maxCollectedUrls = 100
                    let gate = obj ()

                    page.Response.Add(fun response ->
                        let url = response.Url
                        let status = response.Status

                        if isSuccessfulStreamResponse status url then
                            lock gate (fun () ->
                                if flvUrls.Count < maxCollectedUrls then
                                    flvUrls.Add(url, status, timestamp ())))

                    try
                        let gotoOptions = PageGotoOptions()
                        gotoOptions.WaitUntil <- WaitUntilState.Load
                        gotoOptions.Timeout <- 60000.0

                        let! _ =
                            page.GotoAsync(
                                $"https://www.tiktok.com/@{username}/live",
                                gotoOptions
                            )

                        do! page.WaitForTimeoutAsync(3000.0)

                        let! acceptButton =
                            page.QuerySelectorAsync("button[data-e2e=\"cookie-banner-accept\"]")

                        if not (isNull acceptButton) then
                            do! acceptButton.ClickAsync()
                            do! page.WaitForTimeoutAsync(1000.0)

                        do! page.WaitForTimeoutAsync(8000.0)

                        let! video = page.QuerySelectorAsync("video")

                        if not (isNull video) then
                            try
                                let! _ = video.EvaluateAsync<obj>("v => v.play()")
                                ()
                            with _ ->
                                ()

                            do! page.WaitForTimeoutAsync(3000.0)

                        let collected =
                            lock gate (fun () -> flvUrls |> Seq.toArray)

                        if collected.Length > 0 then
                            let positions = Dictionary<string, int>(StringComparer.Ordinal)
                            let unique = ResizeArray<string * int * string>()

                            for item in collected do
                                let url, _, _ = item

                                match positions.TryGetValue(url) with
                                | true, index -> unique[index] <- item
                                | _ ->
                                    positions[url] <- unique.Count
                                    unique.Add(item)

                            let sorted =
                                unique
                                |> Seq.mapi (fun index item -> index, item)
                                |> Seq.sortBy (fun (index, (url, _, _)) -> -qualityNumber url, index)
                                |> Seq.toArray

                            let streams =
                                sorted
                                |> Seq.truncate 10
                                |> Seq.map (fun (_, (url, status, observedAt)) ->
                                    {| url = url
                                       status = status
                                       timestamp = observedAt
                                       quality = qualityKeyFromUrl url |})
                                |> Seq.toArray

                            let bestUrl, _, _ = snd sorted[0]

                            if jsonOutput then
                                let result =
                                    {| success = true
                                       status = "live"
                                       method = "playwright"
                                       username = username
                                       isLive = true
                                       streamCount = unique.Count
                                       streams = streams
                                       url = bestUrl
                                       timestamp = timestamp () |}

                                Console.Out.WriteLine(serialize result)
                            else
                                Console.Out.WriteLine(bestUrl)

                            return 0
                        else
                            let result =
                                {| success = false
                                   status = "offline"
                                   method = "playwright"
                                   username = username
                                   isLive = false
                                   error = "No stream URLs found - user may not be live"
                                   timestamp = timestamp () |}

                            Console.Error.WriteLine(serialize result)
                            return 1
                    with error ->
                        let result =
                            {| error = true
                               status = "technical_error"
                               method = "playwright"
                               message = error.Message
                               timestamp = timestamp () |}

                        Console.Error.WriteLine(serialize result)
                        return 2
            with error ->
                let result =
                    {| error = true
                       status = "technical_error"
                       method = "playwright"
                       message = error.Message
                       timestamp = timestamp () |}

                Console.Error.WriteLine(serialize result)
                return 2
            finally
                if not (isNull browser) then
                    try
                        do! browser.CloseAsync()
                    with _ ->
                        ()

                if not (isNull playwright) then
                    (playwright :> IDisposable).Dispose()
        }

    [<EntryPoint>]
    let main argv =
        let username =
            try
                if argv.Length < 1 then
                    invalidArg "username" "A username is required."

                normalizeUsername argv[0]
            with error ->
                Console.Error.WriteLine("Usage: node tiktok-get-stream.js <username>")
                Console.Error.WriteLine(error.Message)
                Environment.Exit(64)
                ""

        if enforceLoadLimit () then
            Environment.Exit(75)

        let jsonOutput = argv |> Array.contains "--json"

        if forcedOffline username then
            1
        else
            run username jsonOutput
                .GetAwaiter()
                .GetResult()
