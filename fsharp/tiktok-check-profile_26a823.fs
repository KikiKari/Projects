// abstraction-provenance: {"artifact_sha256": "93f4a6fe0b9a02f9af708f2eb0819bb1061b0bfa6baf956b27b5bc3758b1c8f2", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "fsharp"}
// tiktok-check-profile.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

#r "nuget: Microsoft.Playwright"

open System
open System.IO
open System.Text.Json
open System.Text.RegularExpressions
open Microsoft.Playwright

let jsonOptions = JsonSerializerOptions(WriteIndented = true)

let timestamp () =
    DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'")

let normalizeUsername (value: string) =
    if String.IsNullOrWhiteSpace(value) then
        invalidArg "username" "A username is required."

    let username = value.Trim().TrimStart('@')

    if not (Regex.IsMatch(username, "^[A-Za-z0-9._]{2,24}$")) then
        invalidArg "username" "Invalid TikTok username."

    username

let enforceLoadLimit (_methodName: string) =
    match Environment.GetEnvironmentVariable("TIKTOK_MAX_SYSTEM_LOAD") with
    | null
    | "" -> ()
    | configuredLimit ->
        let limit = Double.Parse(configuredLimit, Globalization.CultureInfo.InvariantCulture)
        let loadAverage =
            if File.Exists("/proc/loadavg") then
                let contents = File.ReadAllText("/proc/loadavg").Split(' ', StringSplitOptions.RemoveEmptyEntries)
                Double.Parse(contents[0], Globalization.CultureInfo.InvariantCulture)
            else
                0.0

        if loadAverage > limit then
            Console.Error.WriteLine("System overloaded; refusing to start Playwright.")
            Environment.Exit(75)

let liveHrefSelectors (username: string) =
    [| sprintf "a[href=\"/@%s/live\"]" username
       sprintf "a[href=\"/@%s/live/\"]" username
       sprintf "a[href=\"https://www.tiktok.com/@%s/live\"]" username
       sprintf "a[href=\"https://www.tiktok.com/@%s/live/\"]" username |]

let serialize value =
    JsonSerializer.Serialize(value, jsonOptions)

let isExecutable (path: string) =
    if not (File.Exists(path)) then
        false
    elif OperatingSystem.IsWindows() then
        true
    else
        try
            let mode = File.GetUnixFileMode(path)
            (mode &&& (UnixFileMode.UserExecute ||| UnixFileMode.GroupExecute ||| UnixFileMode.OtherExecute)) <> enum<UnixFileMode> 0
        with _ ->
            false

let safeClick (locator: ILocator) =
    task {
        try
            do! locator.ClickAsync()
        with _ ->
            ()
    }

let safeVisible (locator: ILocator) =
    task {
        try
            return! locator.IsVisibleAsync()
        with _ ->
            return false
    }

let checkLiveStatus (username: string) =
    task {
        let! playwright = Playwright.CreateAsync()
        let executablePath = playwright.Chromium.ExecutablePath

        if not (isExecutable executablePath) then
            Console.Error.WriteLine(
                serialize
                    {| error = true
                       status = "dependency_missing"
                       method = "playwright_basic"
                       message = sprintf "Playwright Chromium unavailable: executable not found or not executable: %s" executablePath
                       timestamp = timestamp () |}
            )
            return None
        else
            let! browser = playwright.Chromium.LaunchAsync(BrowserTypeLaunchOptions(Headless = true))
            let mutable result: bool option = None

            try
                let! context =
                    browser.NewContextAsync(
                        BrowserNewContextOptions(
                            UserAgent =
                                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                            ViewportSize = ViewportSize(Width = 1920, Height = 1080)
                        )
                    )

                let! page = context.NewPageAsync()

                try
                    do!
                        page.GotoAsync(
                            sprintf "https://www.tiktok.com/@%s" username,
                            PageGotoOptions(WaitUntil = WaitUntilState.DOMContentLoaded, Timeout = 30000.0)
                        )
                        |> Task.ignore

                    do! page.WaitForTimeoutAsync(2000.0)

                    let verstandenButton =
                        page.Locator(
                            "button:has-text(\"Verstanden\"), [data-e2e=\"cookie-banner-accept\"], button:has-text(\"Accept\")"
                        )

                    if verstandenButton <> null then
                        let! visible = safeVisible verstandenButton
                        if visible then
                            do! safeClick verstandenButton
                            do! page.WaitForTimeoutAsync(1000.0)

                    let cookieSelectors =
                        [| "button:has-text(\"Akzeptieren\")"
                           "button:has-text(\"Alle akzeptieren\")"
                           "button:has-text(\"Allow all\")"
                           "button:has-text(\"Accept all\")"
                           "button.TUXButton:has-text(\"Accept\")"
                           "[data-testid=\"cookie-policy-banner-accept\"]" |]

                    let mutable cookieClicked = false
                    for selector in cookieSelectors do
                        if not cookieClicked then
                            let button = page.Locator(selector)
                            let! visible = safeVisible button
                            if visible then
                                do! safeClick button
                                do! page.WaitForTimeoutAsync(500.0)
                                cookieClicked <- true

                    do! page.WaitForTimeoutAsync(3000.0)

                    try
                        do!
                            page.WaitForLoadStateAsync(
                                LoadState.NetworkIdle,
                                PageWaitForLoadStateOptions(Timeout = 5000.0)
                            )
                    with _ ->
                        ()

                    do! page.WaitForTimeoutAsync(2000.0)

                    if Environment.GetEnvironmentVariable("DEBUG") = "1" then
                        do!
                            page.ScreenshotAsync(
                                PageScreenshotOptions(Path = sprintf "/tmp/tiktok-%s.png" username)
                            )
                            |> Task.ignore

                    let liveLink = page.Locator(String.Join(", ", liveHrefSelectors username)).First
                    let! hasLiveLink = safeVisible liveLink

                    let! liveIconVisible =
                        task {
                            if hasLiveLink then
                                return!
                                    safeVisible (
                                        liveLink.Locator(
                                            "[data-e2e=\"live-icon\"], [class*=\"LiveBadge\"], [class*=\"live-indicator\"]"
                                        ).First
                                    )
                            else
                                return false
                        }

                    let liveBadge =
                        if hasLiveLink then
                            liveLink.Locator("text=/^LIVE$/i").First
                        else
                            page.Locator("body > __never_match__")

                    let! liveBadgeVisible = safeVisible liveBadge

                    let profileSelectors =
                        [| "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]"
                           "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img"
                           "main header img[data-e2e=\"avatar\"]"
                           "main header [class*=\"avatar\"] img" |]

                    let mutable hasLiveBorder = false

                    for selector in profileSelectors do
                        if not hasLiveBorder then
                            let profileImg = page.Locator(selector).First
                            let! imgVisible = safeVisible profileImg

                            if imgVisible then
                                let! styles =
                                    profileImg.EvaluateAsync<string array>(
                                        """el => {
                                            const computed = window.getComputedStyle(el);
                                            const parent = el.parentElement;
                                            const parentComputed = parent ? window.getComputedStyle(parent) : null;
                                            return [
                                                computed.borderColor || "",
                                                computed.outlineColor || "",
                                                computed.boxShadow || "",
                                                parentComputed ? parentComputed.borderColor || "" : ""
                                            ];
                                        }"""
                                    )

                                let redIndicators = [| styles[0]; styles[1]; styles[3] |]

                                for color in redIndicators do
                                    if not (String.IsNullOrEmpty(color))
                                       && (color.Contains("255")
                                           || color.Contains("red")
                                           || color.Contains("rgb(254")
                                           || color.Contains("fe2c55")
                                           || color.Contains("#fe2c")) then
                                        hasLiveBorder <- true

                                if not hasLiveBorder
                                   && not (String.IsNullOrEmpty(styles[2]))
                                   && (styles[2].Contains("255") || styles[2].Contains("254")) then
                                    hasLiveBorder <- true

                    let! liveIndicatorVisible =
                        task {
                            if hasLiveLink then
                                return!
                                    safeVisible (
                                        liveLink.Locator(
                                            "[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]"
                                        ).First
                                    )
                            else
                                return false
                        }

                    let isLive =
                        hasLiveLink
                        || hasLiveBorder
                        || liveIconVisible
                        || liveIndicatorVisible
                        || liveBadgeVisible

                    Console.Out.WriteLine(
                        serialize
                            {| username = username
                               isLive = isLive
                               timestamp = timestamp ()
                               indicators =
                                 {| liveIcon = liveIconVisible
                                    liveBadge = liveBadgeVisible
                                    liveBorder = hasLiveBorder
                                    liveLink = hasLiveLink
                                    liveIndicator = liveIndicatorVisible |} |}
                    )

                    result <- Some isLive
                with error ->
                    Console.Error.WriteLine(
                        serialize
                            {| error = true
                               status = "technical_error"
                               message = error.Message
                               stack = error.StackTrace
                               timestamp = timestamp () |}
                    )
                    result <- None
            with error ->
                Console.Error.WriteLine(
                    serialize
                        {| error = true
                           status = "technical_error"
                           message = error.Message
                           stack = error.StackTrace
                           timestamp = timestamp () |}
                )
                result <- None

            try
                do! browser.CloseAsync()
            with _ ->
                ()

            return result
    }

let main () =
    let args = Environment.GetCommandLineArgs() |> Array.skip 1

    let username =
        try
            let argument = if args.Length > 0 then args[0] else null
            Some(normalizeUsername argument)
        with error ->
            Console.Error.WriteLine("Usage: node tiktok-check-profile.js <username>")
            Console.Error.WriteLine(error.Message)
            None

    match username with
    | None -> 64
    | Some username ->
        enforceLoadLimit "playwright_basic"

        try
            match checkLiveStatus username |> fun work -> work.GetAwaiter().GetResult() with
            | None -> 2
            | Some true -> 0
            | Some false -> 1
        with error ->
            Console.Error.WriteLine(
                serialize
                    {| error = true
                       status = "technical_error"
                       message = error.Message
                       stack = error.StackTrace
                       timestamp = timestamp () |}
            )
            2

let exitCode = main ()
Environment.Exit(exitCode)
