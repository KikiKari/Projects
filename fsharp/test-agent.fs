// abstraction-provenance: {"artifact_sha256": "c87144c17ff79ddbfc8d6846515d4e0706311d83faaf64942f8bfcf5c4d10216", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "fsharp"}
// test-agent.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text.Json

let [<Literal>] PerplexityApiKeyEnvVar = "PERPLEXITY_API_KEY"

let getEnvVar name =
    match Environment.GetEnvironmentVariable(name) with
    | null -> failwith $"{name} is required"
    | value -> value

let getTempDir () =
    match Environment.GetEnvironmentVariable("TMPDIR") with
    | null -> "/tmp"
    | tmpdir -> tmpdir

let createRequestContent (prompt: string) =
    let json = JsonSerializer.Serialize({| preset = "fast-search"; input = prompt |})
    new StringContent(json, Text.Encoding.UTF8, "application/json")

let parseResponse (response: string) =
    let doc = JsonDocument.Parse(response)
    let root = doc.RootElement
    
    let outputCount = 
        if root.TryGetProperty("output", &_)
        then root.GetProperty("output").GetArrayLength()
        else 0
    
    let getPropertyString (name: string) =
        if root.TryGetProperty(name, &_)
        then root.GetProperty(name).GetString() |> Option.ofObj
        else None
    
    {| keys = root.EnumerateObject() |> Seq.map (fun p -> p.Name) |> Seq.toArray
       id = getPropertyString "id"
       status = getPropertyString "status"
       outputCount = outputCount
       error = getPropertyString "error" |}

[<EntryPoint>]
let main argv =
    try
        let apiKey = getEnvVar PerplexityApiKeyEnvVar
        let prompt = if argv.Length > 0 then argv[0] else "Compare recent open-source LLMs in terms of performance, licensing, and practical use."
        let tempDir = getTempDir ()
        let outFile = Path.Combine(tempDir, "perplexity-agent-test.json")
        
        use client = new HttpClient()
        client.DefaultRequestHeaders.Add("Authorization", $"Bearer {apiKey}")
        
        use content = createRequestContent prompt
        use response = client.PostAsync("https://api.perplexity.ai/v1/agent", content).Result
        
        let statusCode = int response.StatusCode
        let responseContent = response.Content.ReadAsStringAsync().Result
        
        File.WriteAllText(outFile, responseContent)
        
        printfn $"agent_http={statusCode}"
        
        let result = parseResponse responseContent
        printfn $"""{{"keys": {JsonSerializer.Serialize(result.keys)}, "id": {JsonSerializer.Serialize(result.id)}, "status": {JsonSerializer.Serialize(result.status)}, "output_count": {result.outputCount}, "error": {JsonSerializer.Serialize(result.error)}}}"""
        
        0
    with
    | ex ->
        eprintfn $"Error: {ex.Message}"
        1
