// abstraction-provenance: {"artifact_sha256": "0aa0deca2d08860f618f282d686d10557aa0581f08fe78d6be20dc3d8f329ace", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "fsharp"}
// websearch-research.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text
open System.Text.Json
open System.Threading.Tasks

module WebSearchResearch =

    let private serialize (obj: obj) =
        let options = JsonSerializerOptions(PropertyNamingPolicy = JsonNamingPolicy.CamelCase)
        JsonSerializer.Serialize(obj, options)

    let private deserialize<'T> (json: string) =
        let options = JsonSerializerOptions(PropertyNamingPolicy = JsonNamingPolicy.CamelCase)
        JsonSerializer.Deserialize<'T>(json, options)

    type OpenRouterResponse = {
        choices: Choice[]
    }

    and Choice = {
        message: Message
    }

    and Message = {
        content: string
    }

    let private fetchFromOpenRouter (apiKey: string) (model: string) (query: string) (plugins: obj option) : Task<string> =
        let client = new HttpClient()
        let endpoint = "https://openrouter.ai/api/v1/chat/completions"

        let messages = [
            dict [
                "role", "user"
                "content", query
            ]
        ]

        let mutable body = dict [
            "model", model
            "messages", messages
        ]

        match plugins with
        | Some p -> body.["plugins"] <- p
        | None -> ()

        let jsonBody = serialize body
        let content = new StringContent(jsonBody, Encoding.UTF8, "application/json")

        client.DefaultRequestHeaders.Add("Authorization", $"Bearer {apiKey}")
        client.DefaultRequestHeaders.Add("Content-Type", "application/json")

        async {
            let! response = client.PostAsync(endpoint, content) |> Async.AwaitTask
            let! responseContent = response.Content.ReadAsStringAsync() |> Async.AwaitTask
            return responseContent
        } |> Async.RunSynchronously

    let private safeGetContent (json: string) =
        try
            let response = deserialize<OpenRouterResponse> json
            if response.choices.Length > 0 then
                response.choices.[0].message.content
            else
                "Keine Ergebnisse"
        with _ ->
            "Keine Ergebnisse"

    [<EntryPoint>]
    let main args =
        if args.Length < 1 then
            printfn "Verwendung: dotnet run -- \"Problem Beschreibung\" [OUTPUT_DIR]"
            1
        else
            let query = args.[0]
            let outputDir = if args.Length >= 2 then args.[1] else "./research"
            let apiKey = Environment.GetEnvironmentVariable("OPENROUTER_API_KEY")

            if String.IsNullOrEmpty(apiKey) then
                eprintfn "Fehler: Umgebungsvariable OPENROUTER_API_KEY ist nicht gesetzt."
                1
            else
                Directory.CreateDirectory(outputDir) |> ignore
                let timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss")
                let outputFile = Path.Combine(outputDir, $"incident_{timestamp}.md")

                use writer = new StreamWriter(outputFile)

                writer.WriteLine("# Incident Research")
                writer.WriteLine($"Datum: {DateTime.Now}")
                writer.WriteLine($"Query: {query}")
                writer.WriteLine()

                // 1. EXA für schnelle Recherche
                writer.WriteLine("## 1. Schnelle Recherche (EXA)")
                let exaPlugins = [
                    dict [
                        "id", "web"
                        "engine", "exa"
                        "max_results", 5
                    ]
                ]
                let exaJson = serialize exaPlugins
                let exaResponse = fetchFromOpenRouter apiKey "openai/gpt-4o-mini" query (Some exaJson)
                let exaContent = safeGetContent exaResponse.Result
                writer.WriteLine(exaContent)
                writer.WriteLine()
                writer.WriteLine("---")
                writer.WriteLine()

                // 2. Verifizierte Quellen (Perplexity)
                writer.WriteLine("## 2. Verifizierte Fakten (Perplexity)")
                let perplexityQuery = $"{query} troubleshooting"
                let perplexityResponse = fetchFromOpenRouter apiKey "perplexity/sonar:online" perplexityQuery None
                let perplexityContent = safeGetContent perplexityResponse.Result
                writer.WriteLine(perplexityContent)
                writer.WriteLine()
                writer.WriteLine($"Gespeichert in: {outputFile}")

                0
