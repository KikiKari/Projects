// abstraction-provenance: {"artifact_sha256": "1103bb48a027e7391a6c741489281623648e787362322362f9cd71aef606a82b", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "fsharp"}
// tiktok-check-profile.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Globalization
open System.IO
open System.Text.Json
open System.Text.RegularExpressions
open System.Threading.Tasks
open Microsoft.Playwright

let timestamp () =
    DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture)

let jsonOptions =
    JsonSerializerOptions(WriteIndented = true, PropertyNamingPolicy = JsonNamingPolicy.CamelCase)

let writeJson value =
    Console.WriteLine(JsonSerializer.Serialize(value, jsonOptions))

let loadAverage () =
    if OperatingSystem.IsWindows() then
        0.0
    else
        try
            let firstValue =
                File.ReadAllText("/proc/loadavg").Split([| ' '; '\t'; '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries).[0]

            match Double.TryParse(firstValue, NumberStyles.Float, CultureInfo.InvariantCulture) with
            | true, value -> value
            | _ -> 0.0
        with _ ->
            0.0

let rejectBusyNode () =
    let rawLimit = Environment.GetEnvironmentVariable("TIKTOK_MAX_LOAD_PER_CPU")
    let mutable limit = 0.0

    let hasValidLimit =
        not (isNull rawLimit)
        && Double.TryParse(rawLimit, NumberStyles.Float, CultureInfo.InvariantCulture, &limit)
        && not (Double.IsNaN(limit) || Double.IsInfinity(limit))
        && limit > 0.0

    if hasValidLimit then
        let cpuCount = max 1 Environment.ProcessorCount
        let normalizedLoad = loadAverage () / float cpuCount

        if normalizedLoad > limit then
            Console.Error.WriteLine(
                $"NODE_BUSY normalizedLoad={normalizedLoad.ToString("F2", CultureInfo.InvariantCulture)} limit={limit.ToString(CultureInfo.InvariantCulture)}"
            )
            75
        else
            0
    else
        0

let checkLiveStatus (username: string) =
    task {
        let! playwright = Playwright.CreateAsync()
        let! browser = playwright.Chromium.LaunchAsync(BrowserTypeLaunchOptions(Headless = true))

        try
            let! context =
                browser.NewContextAsync(
                    BrowserNewContextOptions(
                        UserAgent =
                            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                        ViewportSize = Nullable<ViewportSize>(ViewportSize(Width = 1920, Height = 1080))
                    )
                )

            let! page = context.NewPageAsync()

            try
                // Zum Profil navigieren
                let! _ =
                    page.GotoAsync(
                        $"https://www.tiktok.com/@{username}",
                        PageGotoOptions(WaitUntil = WaitUntilState.DOMContentLoaded, Timeout = 30000.0)
                    )

                // Auf den initialen Seitenaufbau warten
                do! page.WaitForTimeoutAsync(2000.0)

                // DSGVO-Banner schließen – mehrere Varianten probieren
                // Variante 1: „Verstanden“-Button (deutsch)
                let! verstandenButton =
                    page.QuerySelectorAsync(
                        "button:has-text(\"Verstanden\"), [data-e2e=\"cookie-banner-accept\"], button:has-text(\"Accept\")"
                    )

                if not (isNull verstandenButton) then
                    try
                        do! verstandenButton.ClickAsync()
                    with _ ->
                        ()

                    do! page.WaitForTimeoutAsync(1000.0)

                // Variante 2: Andere Cookie-Buttons
                let cookieSelectors =
                    [|
                        "button:has-text(\"Akzeptieren\")"
                        "button:has-text(\"Alle akzeptieren\")"
                        "button:has-text(\"Allow all\")"
                        "button:has-text(\"Accept all\")"
                        "button.TUXButton:has-text(\"Accept\")"
                        "[data-testid=\"cookie-policy-banner-accept\"]"
                    |]

                let mutable cookieButtonClicked = false

                for selector in cookieSelectors do
                    if not cookieButtonClicked then
                        let! button = page.QuerySelectorAsync(selector)

                        if not (isNull button) then
                            try
                                do! button.ClickAsync()
                            with _ ->
                                ()

                            do! page.WaitForTimeoutAsync(500.0)
                            cookieButtonClicked <- true

                // Auf das vollständige Laden („Erneute Veröffentlichungen“-Reiter) warten
                // Dieser Reiter erscheint erst, wenn die Seite komplett geladen ist
                do! page.WaitForTimeoutAsync(3000.0)

                // Zusätzlich auf network idle für API-Aufrufe warten
                try
                    do!
                        page.WaitForLoadStateAsync(
                            LoadState.NetworkIdle,
                            PageWaitForLoadStateOptions(Timeout = 5000.0)
                        )
                with _ ->
                    // Ignorieren – die Seite sollte trotzdem ausreichend geladen sein
                    ()

                // Noch einmal auf die Live-Status-Prüfung durch TikTok warten
                do! page.WaitForTimeoutAsync(2000.0)

                // Screenshot zur Fehlersuche (optional, nur wenn DEBUG=1)
                if Environment.GetEnvironmentVariable("DEBUG") = "1" then
                    do! page.ScreenshotAsync(PageScreenshotOptions(Path = $"/tmp/tiktok-{username}.png"))

                // Nach LIVE-Indikatoren suchen
                // Methode 1: data-e2e="live-icon"
                let profileScope =
                    page.Locator("[data-e2e=\"creator-page-header\"], [data-e2e=\"profile-avatar\"]")

                let liveIcon = profileScope.Locator("[data-e2e=\"live-icon\"]").First
                let! liveIconVisible =
                    task {
                        try
                            return! liveIcon.IsVisibleAsync()
                        with _ ->
                            return false
                    }

                // Methode 2: LIVE-Text/Badge (auf Profilkopf/Avatar beschränkt)
                let profileBadge = profileScope.GetByText(Regex("^LIVE$", RegexOptions.IgnoreCase)).First

                let! liveBadgeVisible =
                    task {
                        try
                            return! profileBadge.IsVisibleAsync()
                        with _ ->
                            return false
                    }

                // Methode 3: Roter Rahmen um das Profilbild – mehrere Selektoren
                let profileSelectors =
                    [|
                        "img[data-e2e=\"avatar\"]"
                        "div[data-e2e=\"profile-avatar\"] img"
                        "[data-e2e=\"creator-page-header\"] img[alt*=\"profile\"]"
                    |]

                let mutable hasLiveBorder = false

                for selector in profileSelectors do
                    if not hasLiveBorder then
                        let! profileImage = page.QuerySelectorAsync(selector)

                        if not (isNull profileImage) then
                            let! stylesJson =
                                profileImage.EvaluateAsync<string>(
                                    """el => JSON.stringify((() => {
                                        const computed = window.getComputedStyle(el);
                                        const parent = el.parentElement;
                                        const parentComputed = parent ? window.getComputedStyle(parent) : null;
                                        return {
                                            borderColor: computed.borderColor,
                                            outlineColor: computed.outlineColor,
                                            boxShadow: computed.boxShadow,
                                            parentBorderColor: parentComputed ? parentComputed.borderColor : null
                                        };
                                    })())"""
                                )

                            use stylesDocument = JsonDocument.Parse(stylesJson)
                            let styles = stylesDocument.RootElement

                            let getStyle name =
                                let mutable value = Unchecked.defaultof<JsonElement>

                                if styles.TryGetProperty(name, &value) && value.ValueKind = JsonValueKind.String then
                                    value.GetString()
                                else
                                    null

                            // Auf rote/live-farbige Rahmen prüfen
                            let redIndicators =
                                [
                                    getStyle "borderColor"
                                    getStyle "outlineColor"
                                    getStyle "parentBorderColor"
                                ]

                            for color in redIndicators do
                                if
                                    not (isNull color)
                                    && (
                                        color.Contains("255", StringComparison.Ordinal)
                                        || color.Contains("red", StringComparison.Ordinal)
                                        || color.Contains("rgb(254", StringComparison.Ordinal)
                                        || color.Contains("fe2c55", StringComparison.Ordinal)
                                        || color.Contains("#fe2c", StringComparison.Ordinal)
                                    )
                                then
                                    hasLiveBorder <- true

                            // Box-Shadow als Live-Indikator (TikTok verwendet häufig Glow-Effekte)
                            let boxShadow = getStyle "boxShadow"

                            if
                                not (isNull boxShadow)
                                && (
                                    boxShadow.Contains("255", StringComparison.Ordinal)
                                    || boxShadow.Contains("254", StringComparison.Ordinal)
                                )
                            then
                                hasLiveBorder <- true

                // Methode 4: Auf Live-Link oder Live-Button prüfen
                let! liveLink = page.QuerySelectorAsync($"a[href*=\"/@{username}/live\"]")
                let hasLiveLink = not (isNull liveLink)

                // Methode 5: Auf pulsierenden roten Punkt (Live-Indikator) prüfen
                let liveIndicator =
                    profileScope.Locator("[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]").First

                let! liveIndicatorVisible =
                    task {
                        try
                            return! liveIndicator.IsVisibleAsync()
                        with _ ->
                            return false
                    }

                let isLive =
                    liveIconVisible
                    || liveBadgeVisible
                    || hasLiveBorder
                    || hasLiveLink
                    || liveIndicatorVisible

                writeJson
                    {|
                        username = username
                        isLive = isLive
                        timestamp = timestamp ()
                        indicators =
                            {|
                                liveIcon = liveIconVisible
                                liveBadge = liveBadgeVisible
                                liveBorder = hasLiveBorder
                                liveLink = hasLiveLink
                                liveIndicator = liveIndicatorVisible
                            |}
                    |}

                do! browser.CloseAsync()
                return if isLive then 0 else 1
            with error ->
                try
                    do! browser.CloseAsync()
                with _ ->
                    ()

                writeJson
                    {|
                        error = true
                        message = error.Message
                        stack = error.ToString()
                        timestamp = timestamp ()
                    |}

                return 1
        with error ->
            try
                do! browser.CloseAsync()
            with _ ->
                ()

            Console.Error.WriteLine(
                JsonSerializer.Serialize(
                    {| error = true; message = error.Message; timestamp = timestamp () |},
                    jsonOptions
                )
            )

            return 1
    }

[<EntryPoint>]
let main argv =
    if argv.Length = 0 || String.IsNullOrEmpty(argv.[0]) then
        Console.Error.WriteLine("Usage: node tiktok-check-profile.js <username>")
        1
    else
        let username = argv.[0].TrimStart('@')

        if String.IsNullOrEmpty(username) then
            Console.Error.WriteLine("Username must not be empty")
            1
        else
            let busyCode = rejectBusyNode ()

            if busyCode <> 0 then
                busyCode
            else
                try
                    checkLiveStatus username
                        .GetAwaiter()
                        .GetResult()
                with error ->
                    Console.Error.WriteLine(
                        JsonSerializer.Serialize(
                            {| error = true; message = error.Message; timestamp = timestamp () |},
                            jsonOptions
                        )
                    )

                    1
