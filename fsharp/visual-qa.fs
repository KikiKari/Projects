// abstraction-provenance: {"artifact_sha256": "45d3a931b4310674da02e44f7e01111c7931075836918a39d3c45305bd6d0738", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "fsharp"}
// visual-qa.mjs — portiert nach fsharp
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.RegularExpressions
open Microsoft.Playwright

type Resolution =
    { Name: string
      Width: int
      Height: int }

type ScreenshotEntry =
    { Engine: string
      Resolution: string
      File: string
      Phase: string }

let parseIntLikeJavaScript (value: string) =
    let matched = Regex.Match(value.TrimStart(), @"^[+-]?\d+")
    if matched.Success then
        match Double.TryParse(matched.Value, Globalization.NumberStyles.Integer, Globalization.CultureInfo.InvariantCulture) with
        | true, number -> number
        | _ -> Double.NaN
    else
        Double.NaN

let getFlag (args: string array) (name: string) (defaultValue: string) =
    let flagName = "--" + name
    let index = Array.IndexOf(args, flagName)

    if index >= 0
       && index + 1 < args.Length
       && not (String.IsNullOrEmpty(args[index + 1]))
       && not (args[index + 1].StartsWith("--", StringComparison.Ordinal)) then
        args[index + 1]
    else
        defaultValue

let hasFlag (args: string array) (name: string) =
    Array.contains ("--" + name) args

let launch (playwright: IPlaywright) (engine: string) =
    task {
        match engine with
        | "chrome" ->
            let proxyValue =
                let upper = Environment.GetEnvironmentVariable("HTTPS_PROXY")
                if not (String.IsNullOrEmpty(upper)) then upper
                else
                    let lower = Environment.GetEnvironmentVariable("https_proxy")
                    if String.IsNullOrEmpty(lower) then null else lower

            let proxy =
                if isNull proxyValue then null
                else ProxySettings(Server = proxyValue, Bypass = "localhost,127.0.0.1,::1")

            let launchArgs =
                [| "--autoplay-policy=no-user-gesture-required"
                   "--no-sandbox" |]
                |> fun args ->
                    if isNull proxyValue then args
                    else Array.append args [| "--ssl-version-max=tls1.2" |]

            let options =
                BrowserTypeLaunchOptions(
                    ExecutablePath = "/usr/bin/google-chrome-stable",
                    Proxy = proxy,
                    Args = launchArgs
                )

            return! playwright.Chromium.LaunchAsync(options)
        | "firefox" ->
            return! playwright.Firefox.LaunchAsync()
        | "webkit" ->
            return! playwright.Webkit.LaunchAsync()
        | _ ->
            return raise (InvalidOperationException(sprintf "Unbekannte Engine: %s" engine))
    }

[<EntryPoint>]
let main argv =
    task {
        let args = argv
        let positional = args |> Array.filter (fun arg -> not (arg.StartsWith("--", StringComparison.Ordinal)))
        let url = if positional.Length > 0 then positional[0] else "http://localhost:3000"
        let outputDirectory = getFlag args "out" "/tmp/visual-qa"
        let waitMilliseconds = parseIntLikeJavaScript (getFlag args "wait" "3500")
        let clickName = getFlag args "click" null
        let fullPage = hasFlag args "full"
        let engines =
            getFlag args "engines" "chrome"
                .Split([| ',' |])
            |> Array.map (fun engine -> engine.Trim())

        let resolutions =
            [| { Name = "desktop-1920"; Width = 1920; Height = 1080 }
               { Name = "desktop-1366"; Width = 1366; Height = 768 }
               { Name = "laptop-1440"; Width = 1440; Height = 900 }
               { Name = "tablet-1024"; Width = 1024; Height = 768 }
               { Name = "mobile-390"; Width = 390; Height = 844 } |]

        Directory.CreateDirectory(outputDirectory) |> ignore
        let manifest = ResizeArray<ScreenshotEntry>()
        let! playwright = Playwright.CreateAsync()

        for engine in engines do
            let! browserResult =
                task {
                    try
                        let! browser = launch playwright engine
                        return Some browser
                    with error ->
                        Console.Error.WriteLine(sprintf "[%s] Start fehlgeschlagen: %s" engine error.Message)
                        return None
                }

            match browserResult with
            | None -> ()
            | Some browser ->
                for resolution in resolutions do
                    let contextOptions =
                        BrowserNewContextOptions(
                            ViewportSize = ViewportSize(Width = resolution.Width, Height = resolution.Height),
                            DeviceScaleFactor = 1.0
                        )

                    let! context = browser.NewContextAsync(contextOptions)
                    let! page = context.NewPageAsync()

                    try
                        try
                            let navigationOptions =
                                PageGotoOptions(
                                    WaitUntil = WaitUntilState.NetworkIdle,
                                    Timeout = 60000.0
                                )

                            let! _ = page.GotoAsync(url, navigationOptions)
                            do! page.WaitForTimeoutAsync(waitMilliseconds)

                            if not (isNull clickName) then
                                try
                                    let clickOptions = PageGetByRoleOptions(Name = clickName)
                                    let! _ =
                                        page
                                            .GetByRole(AriaRole.Button, clickOptions)
                                            .First
                                            .ClickAsync(LocatorClickOptions(Timeout = 8000.0))
                                    do! page.WaitForTimeoutAsync(2000.0)
                                with error ->
                                    Console.Error.WriteLine(
                                        sprintf "[%s/%s] Klick '%s' fehlgeschlagen: %s"
                                            engine resolution.Name clickName error.Message
                                    )

                            let file =
                                Path.Combine(outputDirectory, sprintf "%s-%s.png" engine resolution.Name)

                            let screenshotOptions =
                                PageScreenshotOptions(Path = file, FullPage = fullPage)

                            let! _ = page.ScreenshotAsync(screenshotOptions)

                            let! phase =
                                task {
                                    try
                                        return! page.Locator("[data-pond-phase]").GetAttributeAsync("data-pond-phase")
                                    with _ ->
                                        return null
                                }

                            manifest.Add(
                                { Engine = engine
                                  Resolution = resolution.Name
                                  File = file
                                  Phase = phase }
                            )

                            let displayedPhase = if isNull phase then "-" else phase

                            Console.WriteLine(
                                sprintf "OK  %s %s phase=%s  %s"
                                    (engine.PadRight(8))
                                    (resolution.Name.PadRight(13))
                                    displayedPhase
                                    file
                            )
                        with error ->
                            Console.Error.WriteLine(
                                sprintf "ERR %s/%s: %s" engine resolution.Name error.Message
                            )
                    finally
                        do! context.CloseAsync()

                do! browser.CloseAsync()

        Console.WriteLine(sprintf "\n%d Screenshots in %s" manifest.Count outputDirectory)
        return 0
    }
        .GetAwaiter()
        .GetResult()
