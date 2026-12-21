// abstraction-provenance: {"artifact_sha256": "0167e9afa739fe04627514f8c803254437d404af2ce4ad03fcb4704a6d13abf4", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "fsharp"}
// websearch-crawl.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text
open System.Text.Json
open System.Threading

let getApiKey () =
    let configuredKey = Environment.GetEnvironmentVariable("FIRECRAWL_API_KEY")

    if not (String.IsNullOrEmpty(configuredKey)) then
        configuredKey
    else
        let envFile =
            Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
                ".openclaw",
                "openclaw.env"
            )

        try
            File.ReadAllLines(envFile)
            |> Array.filter (fun line -> line.Contains("OPENROUTER", StringComparison.Ordinal))
            |> Array.map (fun line ->
                let parts = line.Split('"')
                if parts.Length > 1 then parts.[1] else line)
            |> String.concat Environment.NewLine
            |> fun value -> value.TrimEnd('\r', '\n')
        with _ ->
            ""

let tryGetJsonProperty (json: string) propertyName =
    try
        use document = JsonDocument.Parse(json)
        match document.RootElement.TryGetProperty(propertyName) with
        | true, value -> Some value
        | false, _ -> None
    with _ ->
        None

let jqRawValue (value: JsonElement) =
    match value.ValueKind with
    | JsonValueKind.String -> value.GetString()
    | JsonValueKind.Null -> "null"
    | _ -> value.GetRawText()

let getCrawlId (response: string) =
    match tryGetJsonProperty response "id" with
    | Some value when value.ValueKind <> JsonValueKind.Null ->
        let result = jqRawValue value
        if String.IsNullOrEmpty(result) then None else Some result
    | _ -> None

let getStatus (response: string) =
    match tryGetJsonProperty response "status" with
    | Some value when value.ValueKind <> JsonValueKind.Null -> jqRawValue value
    | _ -> "unknown"

let prettyJsonOrRaw (response: string) =
    try
        use document = JsonDocument.Parse(response)
        JsonSerializer.Serialize(
            document.RootElement,
            JsonSerializerOptions(WriteIndented = true)
        )
    with _ ->
        response

[<EntryPoint>]
let main argv =
    let programName =
        let args = Environment.GetCommandLineArgs()
        if args.Length > 0 then args.[0] else "websearch-crawl.sh"

    if argv.Length = 0 then
        printfn "Verwendung: %s <URL> [OUTPUT_DIR]" programName
        1
    else
        let websiteUrl = argv.[0]
        let outputDir = if argv.Length > 1 then argv.[1] else "./crawled"
        let apiKey = getApiKey ()

        Directory.CreateDirectory(outputDir) |> ignore
        printfn "Crawling %s..." websiteUrl

        use client = new HttpClient()

        let sendRequest (methodName: HttpMethod) (url: string) (body: string option) =
            try
                use request = new HttpRequestMessage(methodName, url)
                request.Headers.TryAddWithoutValidation("Authorization", "Bearer " + apiKey)
                |> ignore

                match body with
                | Some content ->
                    request.Content <- new StringContent(content, Encoding.UTF8, "application/json")
                | None -> ()

                use response = client.Send(request)
                response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            with _ ->
                ""

        let crawlBody =
            JsonSerializer.Serialize(
                {| url = websiteUrl
                   limit = 100
                   scrapeOptions = {| formats = [| "markdown" |] |} |}
            )

        let crawlResponse =
            sendRequest
                HttpMethod.Post
                "https://api.firecrawl.dev/v1/crawl"
                (Some crawlBody)

        match getCrawlId crawlResponse with
        | None ->
            printfn "Fehler: Crawl konnte nicht gestartet werden"
            printfn "%s" (prettyJsonOrRaw crawlResponse)
            1
        | Some crawlId ->
            printfn "Crawl ID: %s" crawlId

            let mutable finished = false
            let mutable exitCode = 0

            while not finished do
                let statusResponse =
                    sendRequest
                        HttpMethod.Get
                        ("https://api.firecrawl.dev/v1/crawl/" + crawlId)
                        None

                let status = getStatus statusResponse
                printfn "Status: %s" status

                if status = "completed" then
                    let fileName = DateTime.Now.ToString("yyyyMMdd") + "_crawl.json"
                    File.WriteAllText(
                        Path.Combine(outputDir, fileName),
                        statusResponse + Environment.NewLine
                    )
                    printfn "Gespeichert in %s" outputDir
                    finished <- true
                elif status = "failed" then
                    printfn "Crawl fehlgeschlagen"
                    exitCode <- 1
                    finished <- true
                else
                    Thread.Sleep(5000)

            exitCode
