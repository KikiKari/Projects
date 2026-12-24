// abstraction-provenance: {"artifact_sha256": "77a667d13419d99b412acd4fe0bf883fbe9054a51e0ea6d5b5ad95b875c9b208", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "fsharp"}
// tiktok-check-profile.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Runtime.InteropServices
open System.Text.Json
open System.Threading.Tasks
open Microsoft.Playwright

[<DllImport("libc", SetLastError = true)>]
extern int access(string pathname, int mode)

let jsonOptions = JsonSerializerOptions(WriteIndented = true)

let writeJsonToError value =
    Console.Error.WriteLine(JsonSerializer.Serialize(value, jsonOptions))

let writeJson value =
    Console.WriteLine(JsonSerializer.Serialize(value, jsonOptions))

let timestamp () =
    DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'")

let normalizeUsername (value: string) =
    if String.IsNullOrWhiteSpace(value) then
        invalidArg "username" "A username is required."

    let normalized = value.Trim().TrimStart('@')

    if String.IsNullOrWhiteSpace(normalized)
       || normalized.Contains('/')
       || normalized.Contains('?')
       || normalized.Contains('#') then
        invalidArg "username" "Invalid username."

    normalized

let enforceLoadLimit (_: string) =
    ()

let humanDelay (minimum: int) (maximum: int) =
    Random.Shared.Next(minimum, maximum + 1)

let delay minimum maximum =
    Task.Delay(humanDelay minimum maximum)

let liveHrefSelectors (username: string) =
    let escaped = username.Replace("\\", "\\\\").Replace("\"", "\\\"")
    [|
        $"a[href=\"/@{escaped}/live\"]"
        $"a[href=\"https://www.tiktok.com/@{escaped}/live\"]"
        $"a[href=\"https://www.tiktok.com/@{escaped}/live/\"]"
    |]

let isSuccessfulStreamResponse (status: int) (url: string) =
    try
        let uri = Uri(url)
        let host = uri.Host.ToLowerInvariant()
        let allowedHost =
            [ "tiktokcdn.com"; "tiktokv.com"; "byteoversea.com"; "ibytedtos.com"; "musical.ly" ]
            |> List.exists (fun domain -> host = domain || host.EndsWith("." + domain, StringComparison.Ordinal))

        status >= 200
        && status < 300
        && allowedHost
        && uri.AbsolutePath.EndsWith(".flv", StringComparison.OrdinalIgnoreCase)
    with _ ->
        false

let classifyDirectLiveState
    (username: string)
    (currentPath: string)
    (title: string)
    (bodyText: string)
    (successfulStreamResponse: bool) =
    let combined = $"{title}\n{bodyText}".ToLowerInvariant()
    let path = currentPath.ToLowerInvariant()

    let restrictedPhrases =
        [ "age-restricted"; "age restricted"; "年龄限制"; "18+"; "log in to see"; "log in to watch"
          "sign in to watch"; "this content is not available"; "content unavailable" ]

    let overloadedPhrases =
        [ "too many requests"; "temporarily unavailable"; "server is busy"; "try again later"
          "service unavailable"; "429"; "503" ]

    let isRestricted =
        (restrictedPhrases |> List.exists combined.Contains)
        || path.Contains("/login")
        || path.Contains("/age-gate")
        || path.Contains("/restricted")

    let isOverloaded = overloadedPhrases |> List.exists combined.Contains

    if isRestricted then
        {| status = "restricted"; reason = "The LIVE page is restricted or requires access." |}
    elif successfulStreamResponse then
        {| status = "live"; reason = null |}
    elif isOverloaded then
        {| status = "overloaded"; reason = "TikTok is temporarily unavailable or overloaded." |}
    elif path.Contains("/@" + username.ToLowerInvariant() + "/live") then
        {| status = "offline"; reason = null |}
    else
        {| status = "offline"; reason = null |}

let closeDSGVOBanner (page: IPage) =
    task {
        let selectors =
            [|
                "button:has-text(\"Verstanden\")"
                "[data-e2e=\"cookie-banner-accept\"]"
                "button:has-text(\"Accept\")"
                "button:has-text(\"Akzeptieren\")"
                "button:has-text(\"Alle akzeptieren\")"
                "button:has-text(\"Allow all\")"
                "button:has-text(\"Accept all\")"
                "button.TUXButton:has-text(\"Accept\")"
                "[data-testid=\"cookie-policy-banner-accept\"]"
            |]

        let mutable closed = false
        let mutable index = 0

        while not closed && index < selectors.Length do
            try
                let locator = page.Locator(selectors[index]).First
                if (let! count = locator.CountAsync() in count > 0) then
                    do! locator.ClickAsync()
                    do! delay 1000 2000
                    closed <- true
            with _ ->
                ()

            index <- index + 1

        return closed
    }

let waitForPageReady (page: IPage) =
    task {
        do! delay 2000 3000
        let mutable pageReady = false

        try
            let! _ =
                page.WaitForSelectorAsync(
                    "text=\"Erneute Veröffentlichungen\"",
                    PageWaitForSelectorOptions(State = Nullable(WaitForSelectorState.Visible), Timeout = Nullable(25000.0))
                )
            pageReady <- true
        with _ ->
            try
                let! _ =
                    page.WaitForSelectorAsync(
                        "text=\"Reposts\"",
                        PageWaitForSelectorOptions(State = Nullable(WaitForSelectorState.Visible), Timeout = Nullable(5000.0))
                    )
                pageReady <- true
            with _ ->
                try
                    do!
                        page.WaitForLoadStateAsync(
                            LoadState.NetworkIdle,
                            PageWaitForLoadStateOptions(Timeout = Nullable(10000.0))
                        )
                with _ ->
                    ()

        do! delay 2000 3000
        return pageReady
    }

let detectLiveStatus (page: IPage) (username: string) =
    task {
        let mutable liveIcon = false
        let mutable liveBadge = false
        let mutable liveBorder = false
        let mutable liveLink = false
        let mutable liveIndicator = false
        let mutable detectionMethod = "none"
        let mutable isLive = false
        let selector = String.Join(", ", liveHrefSelectors username)

        try
            let link = page.Locator(selector).First
            let icon =
                link.Locator(
                    "[data-e2e=\"live-icon\"], [class*=\"LiveBadge\"], [class*=\"live-indicator\"]"
                ).First
            if (try let! visible = icon.IsVisibleAsync() in visible with _ -> false) then
                liveIcon <- true
                detectionMethod <- "live-icon"
                isLive <- true
        with _ ->
            ()

        if not isLive then
            try
                let badge = page.Locator(selector).First.Locator("text=/^LIVE$/i").First
                if (try let! visible = badge.IsVisibleAsync() in visible with _ -> false) then
                    liveBadge <- true
                    detectionMethod <- "live-badge"
                    isLive <- true
            with _ ->
                ()

        if not isLive then
            try
                let profileSelectors =
                    [|
                        "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]"
                        "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img"
                        "main header img[data-e2e=\"avatar\"]"
                        "main header [class*=\"avatar\"] img"
                    |]

                let mutable index = 0
                while not isLive && index < profileSelectors.Length do
                    let! count = page.Locator(profileSelectors[index]).CountAsync()
                    if count > 0 then
                        let image = page.Locator(profileSelectors[index]).First
                        let! styles =
                            image.EvaluateAsync<string>(
                                """el => {
                                    const c = window.getComputedStyle(el);
                                    const p = el.parentElement;
                                    const pc = p ? window.getComputedStyle(p) : null;
                                    const gp = p ? p.parentElement : null;
                                    const gpc = gp ? window.getComputedStyle(gp) : null;
                                    return [
                                      c.borderColor, c.outlineColor, c.boxShadow,
                                      pc ? pc.borderColor : "", pc ? pc.boxShadow : "",
                                      gpc ? gpc.borderColor : "", gpc ? gpc.boxShadow : ""
                                    ].join("\u001f");
                                }"""
                            )

                        let values = styles.Split('\u001f')
                        let isRed (value: string) =
                            not (String.IsNullOrEmpty(value))
                            && value <> "none"
                            && ([| "255"; "red"; "rgb(254"; "fe2c55"; "#fe2c"; "rgb(255, 0"; "rgb(255, 44" |]
                                |> Array.exists (fun token -> value.Contains(token, StringComparison.OrdinalIgnoreCase)))

                        let colors = [| values[0]; values[1]; values[3]; values[5] |]
                        let shadows = [| values[2]; values[4]; values[6] |]

                        if (colors |> Array.exists isRed)
                           || (shadows |> Array.exists isRed) then
                            liveBorder <- true
                            detectionMethod <- "live-border"
                            isLive <- true

                    index <- index + 1
            with _ ->
                ()

        if not isLive then
            try
                let indicator =
                    page.Locator(selector).First.Locator(
                        "[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]"
                    ).First
                if (try let! visible = indicator.IsVisibleAsync() in visible with _ -> false) then
                    liveIndicator <- true
                    detectionMethod <- "live-indicator"
                    isLive <- true
            with _ ->
                ()

        if not isLive then
            try
                if (try let! visible = page.Locator(selector).First.IsVisibleAsync() in visible with _ -> false) then
                    liveLink <- true
                    detectionMethod <- "live-link"
                    isLive <- true
            with _ ->
                ()

        return
            {|
                isLive = isLive
                detectionMethod = detectionMethod
                indicators =
                    {| liveIcon = liveIcon
                       liveBadge = liveBadge
                       liveBorder = liveBorder
                       liveLink = liveLink
                       liveIndicator = liveIndicator |}
            |}
    }

let inspectDirectLiveState (page: IPage) (username: string) =
    task {
        let mutable successfulStreamResponse = false
        let responseHandler =
            EventHandler<IResponse>(fun _ response ->
                if isSuccessfulStreamResponse response.Status response.Url then
                    successfulStreamResponse <- true)

        page.Response.Add(responseHandler)

        try
            do!
                page.GotoAsync(
                    $"https://www.tiktok.com/@{username}/live",
                    PageGotoOptions(WaitUntil = Nullable(WaitUntilState.DOMContentLoaded), Timeout = Nullable(30000.0))
                )
                |> Task.Ignore

            do! delay 8000 10000

            let uri = Uri(page.Url)
            let! bodyText =
                task {
                    try
                        return! page.Locator("body").InnerTextAsync()
                    with _ ->
                        return ""
                }
            let! title = page.TitleAsync()

            let result =
                classifyDirectLiveState username uri.AbsolutePath title bodyText successfulStreamResponse

            return {| status = result.status; reason = result.reason |}
        with error ->
            return {| status = "technical_error"; reason = error.Message |}
        finally
            page.Response.Remove(responseHandler)
    }

let hasExecutablePermission (path: string) =
    if not (File.Exists(path)) then
        false
    elif OperatingSystem.IsWindows() then
        true
    else
        access(path, 1) = 0

let checkLiveStatus (username: string) =
    task {
        let mutable playwright: IPlaywright = null
        let mutable browser: IBrowser = null

        let! status =
            task {
                try
                    playwright <- Playwright.CreateAsync().GetAwaiter().GetResult()
                    let executablePath = playwright.Chromium.ExecutablePath

                    if not (hasExecutablePermission executablePath) then
                        let message = $"Playwright Chromium unavailable: executable not found or not executable: {executablePath}"
                        writeJsonToError
                            {| error = true
                               status = "dependency_missing"
                               method = "playwright_enhanced"
                               message = message
                               timestamp = timestamp () |}
                        return "dependency_missing"
                    else
                        try
                            browser <- playwright.Chromium.LaunchAsync(BrowserTypeLaunchOptions(Headless = Nullable(true))).GetAwaiter().GetResult()

                            let context =
                                browser.NewContextAsync(
                                    BrowserNewContextOptions(
                                        UserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                                        ViewportSize = {| width = 1920; height = 1080 |}
                                    )
                                ).GetAwaiter().GetResult()

                            let page = context.NewPageAsync().GetAwaiter().GetResult()

                            page.GotoAsync(
                                $"https://www.tiktok.com/@{username}",
                                PageGotoOptions(WaitUntil = Nullable(WaitUntilState.DOMContentLoaded), Timeout = Nullable(30000.0))
                            ).GetAwaiter().GetResult()
                            |> ignore

                            let bannerClosed = closeDSGVOBanner page |> fun t -> t.GetAwaiter().GetResult()
                            let pageReady = waitForPageReady page |> fun t -> t.GetAwaiter().GetResult()

                            if Environment.GetEnvironmentVariable("DEBUG") = "1" then
                                page.ScreenshotAsync(
                                    PageScreenshotOptions(Path = $"/tmp/tiktok-{username}-v2.png", FullPage = Nullable(true))
                                ).GetAwaiter().GetResult()
                                |> ignore

                            let liveResult = detectLiveStatus page username |> fun t -> t.GetAwaiter().GetResult()
                            let directResult = inspectDirectLiveState page username |> fun t -> t.GetAwaiter().GetResult()

                            let finalStatus =
                                if directResult.status = "restricted" then
                                    "restricted"
                                elif liveResult.isLive || directResult.status = "live" then
                                    "live"
                                else
                                    directResult.status

                            let detectionMethod =
                                if directResult.status = "restricted" then
                                    "account-live-restricted"
                                else
                                    liveResult.detectionMethod

                            writeJson
                                {| username = username
                                   status = finalStatus
                                   isLive = finalStatus = "live" || finalStatus = "restricted"
                                   detectionMethod = detectionMethod
                                   isAgeRestricted = finalStatus = "restricted"
                                   ageRestrictionReason = if finalStatus = "restricted" then directResult.reason else null
                                   indicators = liveResult.indicators
                                   bannerClosed = bannerClosed
                                   pageFullyLoaded = pageReady
                                   timestamp = timestamp ()
                                   version = "2.1" |}

                            return finalStatus
                        with error ->
                            writeJsonToError
                                {| username = username
                                   isLive = false
                                   status = "technical_error"
                                   detectionMethod = "error"
                                   isAgeRestricted = false
                                   ageRestrictionReason = null
                                   indicators = {| |}
                                   error = error.Message
                                   timestamp = timestamp ()
                                   version = 2 |}
                            return "technical_error"
                with error ->
                    writeJsonToError
                        {| username = username
                           isLive = false
                           status = "technical_error"
                           detectionMethod = "error"
                           isAgeRestricted = false
                           ageRestrictionReason = null
                           indicators = {| |}
                           error = error.Message
                           timestamp = timestamp ()
                           version = 2 |}
                    return "technical_error"
            }

        if not (isNull browser) then
            try
                do! browser.CloseAsync()
            with _ ->
                ()

        if not (isNull playwright) then
            (playwright :> IDisposable).Dispose()

        return status
    }

let main () =
    let username =
        try
            normalizeUsername (if Environment.GetCommandLineArgs().Length > 1 then Environment.GetCommandLineArgs()[1] else null)
        with error ->
            Console.Error.WriteLine("Usage: node tiktok-check-profile.js <username>")
            Console.Error.WriteLine(error.Message)
            Environment.Exit(64)
            ""

    enforceLoadLimit "playwright_enhanced"

    let status = checkLiveStatus username |> fun task -> task.GetAwaiter().GetResult()

    if status = "live" then
        0
    elif status = "offline" || status = "restricted" then
        1
    else
        2

[<EntryPoint>]
let entryPoint _ =
    main () |> Environment.Exit
    0
