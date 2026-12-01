// abstraction-provenance: {"artifact_sha256": "815301cc03f615b92ed46dd0b74f8519ba0d0760689e1d4cde73cbb22f9520d9", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "fsharp"}
// test-search.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text
open System.Text.Json
open System.Threading.Tasks

let perplexityApiKey = 
    match Environment.GetEnvironmentVariable("PERPLEXITY_API_KEY") with
    | null | "" -> failwith "PERPLEXITY_API_KEY is required"
    | key -> key

let query = 
    match Array.tryItem 0 Environment.GetCommandLineArgs() with
    | Some q -> q
    | None -> "Perplexity API Platform"

let maxResults = 
    match Environment.GetEnvironmentVariable("PERPLEXITY_MAX_RESULTS") with
    | null | "" -> 3
    | value -> int value

let maxTokensPerPage = 
    match Environment.GetEnvironmentVariable("PERPLEXITY_MAX_TOKENS_PER_PAGE") with
    | null | "" -> 256
    | value -> int value

let tempDir = 
    match Environment.GetEnvironmentVariable("TMPDIR") with
    | null | "" -> Path.GetTempPath()
    | dir -> dir

let outFile = Path.Combine(tempDir, "perplexity-search-test.json")

let createJsonPayload() =
    let payload = {| 
        query = query
        max_results = maxResults
        max_tokens_per_page = maxTokensPerPage
    |}
    JsonSerializer.Serialize(payload)

let processResponseContent (content: string) =
    let doc = JsonDocument.Parse(content)
    let root = doc.RootElement
    
    let keys = 
        root.EnumerateObject()
        |> Seq.map (fun prop -> prop.Name)
        |> Seq.toArray
    
    let results = 
        match root.TryGetProperty("results") with
        | true -> root.GetProperty("results")
        | false -> 
            match root.TryGetProperty("data") with
            | true -> root.GetProperty("data")
            | false -> JsonDocument.Parse("[]").RootElement
    
    let resultCount = 
        if results.ValueKind = JsonValueKind.Array then
            results.GetArrayLength()
        else
            0
    
    let firstResult = 
        if resultCount > 0 && results.GetArrayLength() > 0 then
            Some (results.[0].GetRawText())
        else
            None
    
    {| keys = keys; result_count = resultCount; first = firstResult |}

[<AsyncCustomOperation("RunSearch")>]
let runSearch() = async {
    use client = new HttpClient()
    
    let jsonPayload = createJsonPayload()
    let content = new StringContent(jsonPayload, Encoding.UTF8, "application/json")
    
    client.DefaultRequestHeaders.Add("Authorization", $"Bearer {perplexityApiKey}")
    
    try
        let! response = client.PostAsync("https://api.perplexity.ai/search", content) |> Async.AwaitTask
        let! responseContent = response.Content.ReadAsStringAsync() |> Async.AwaitTask
        
        // Write response to file
        File.WriteAllText(outFile, responseContent)
        
        let statusCode = int response.StatusCode
        printfn "search_http=%d" statusCode
        
        let processed = processResponseContent responseContent
        printfn "{ \"keys\": [%s], \"result_count\": %d, \"first\": %s }"
            (processed.keys |> Array.map (sprintf "\"%s\"") |> String.concat ", ")
            processed.result_count
            (match processed.first with | Some f -> f | None -> "null")
            
        return statusCode
    with
    | ex -> 
        eprintf "Error: %s" ex.Message
        return -1
}

// Main execution
[<EntryPoint>]
let main argv =
    let result = runSearch() |> Async.RunSynchronously
    0
