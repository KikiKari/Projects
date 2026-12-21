// abstraction-provenance: {"artifact_sha256": "46d6366cd12aaba0cf2ac60b74ba9340e7743755cc25115a87b949072f391d96", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "fsharp"}
// websearch-research.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.Globalization
open System.IO
open System.Net.Http
open System.Net.Http.Headers
open System.Text
open System.Text.Json

let private client = new HttpClient()

let private getContent (responseBody: string) =
    try
        use document = JsonDocument.Parse(responseBody)
        let root = document.RootElement
        let mutable choices = Unchecked.defaultof<JsonElement>
        let mutable firstChoice = Unchecked.defaultof<JsonElement>
        let mutable message = Unchecked.defaultof<JsonElement>
        let mutable content = Unchecked.defaultof<JsonElement>

        if root.ValueKind = JsonValueKind.Object
           && root.TryGetProperty("choices", &choices)
           && choices.ValueKind = JsonValueKind.Array
           && choices.GetArrayLength() > 0 then
            firstChoice <- choices.[0]

            if firstChoice.ValueKind = JsonValueKind.Object
               && firstChoice.TryGetProperty("message", &message)
               && message.ValueKind = JsonValueKind.Object
               && message.TryGetProperty("content", &content)
               && content.ValueKind <> JsonValueKind.Null then
                match content.ValueKind with
                | JsonValueKind.String -> content.GetString()
                | JsonValueKind.Object
                | JsonValueKind.Array -> content.GetRawText()
                | _ -> content.GetRawText()
            else
                "Keine Ergebnisse"
        else
            "Keine Ergebnisse"
    with _ ->
        ""

let private post (apiKey: string) (model: string) (query: string) (contentType: string) (includeWebPlugin: bool) =
    try
        let payload =
            if includeWebPlugin then
                JsonSerializer.Serialize(
                    {| model = model
                       messages = [| {| role = "user"; content = query |} |]
                       plugins = [| {| id = "web"; engine = "exa"; max_results = 5 |} |] |}
                )
            else
                JsonSerializer.Serialize(
                    {| model = model
                       messages = [| {| role = "user"; content = query |} |] |}
                )

        use request = new HttpRequestMessage(HttpMethod.Post, "https://openrouter.ai/api/v1/chat/completions")
        request.Headers.TryAddWithoutValidation("Authorization", "Bearer " + apiKey) |> ignore
        request.Content <- new ByteArrayContent(Encoding.UTF8.GetBytes(payload))
        request.Content.Headers.ContentType <- MediaTypeHeaderValue(contentType)

        use response = client.Send(request)
        let responseBody = response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        getContent responseBody
    with _ ->
        ""

[<EntryPoint>]
let main argv =
    let query = if argv.Length > 0 then argv.[0] else ""

    if String.IsNullOrEmpty(query) then
        let scriptName = Environment.GetCommandLineArgs().[0]
        printfn "Verwendung: %s \"Problem Beschreibung\" [OUTPUT_DIR]" scriptName
        1
    else
        let outputDir = if argv.Length > 1 then argv.[1] else "./research"
        Directory.CreateDirectory(outputDir) |> ignore

        let timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss", CultureInfo.InvariantCulture)
        let outputFile = Path.Combine(outputDir, "incident_" + timestamp + ".md")
        let utf8 = UTF8Encoding(false)

        File.WriteAllText(outputFile, "# Incident Research\n", utf8)
        let dateText = DateTime.Now.ToString("ddd MMM d HH:mm:ss yyyy", CultureInfo.CurrentCulture)
        File.AppendAllText(outputFile, "Datum: " + dateText + "\n", utf8)
        File.AppendAllText(outputFile, "Query: " + query + "\n\n", utf8)
        File.AppendAllText(outputFile, "## 1. Schnelle Recherche (EXA)\n", utf8)

        let apiKey =
            match Environment.GetEnvironmentVariable("OPENROUTER_API_KEY") with
            | null -> ""
            | value -> value

        let exaResult =
            post apiKey "openai/gpt-5.6-terra" query "application/json" true

        File.AppendAllText(outputFile, exaResult + "\n\n---\n", utf8)
        File.AppendAllText(outputFile, "## 2. Verifizierte Fakten (Perplexity)\n", utf8)

        let perplexityResult =
            post apiKey "perplexity/sonar:online" (query + " troubleshooting") "application/x-www-form-urlencoded" false

        File.AppendAllText(outputFile, perplexityResult + "\n", utf8)
        printfn "Gespeichert in: %s" outputFile
        0
