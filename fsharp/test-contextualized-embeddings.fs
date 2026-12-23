// abstraction-provenance: {"artifact_sha256": "c29f3435c07528c026cca05f6ad9bc98dd6df11d7a2426a58e0a5d9b1df44447", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "fsharp"}
// test-contextualized-embeddings.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Net.Http.Headers
open System.Text
open System.Text.Json

let isJqTruthy (value: JsonElement) =
    value.ValueKind <> JsonValueKind.Null
    && value.ValueKind <> JsonValueKind.False
    && value.ValueKind <> JsonValueKind.Undefined

let getProperty (name: string) (value: JsonElement) =
    let mutable result = Unchecked.defaultof<JsonElement>
    if value.ValueKind = JsonValueKind.Object && value.TryGetProperty(name, &result) then
        result
    else
        Unchecked.defaultof<JsonElement>

let jqLength (value: JsonElement) =
    match value.ValueKind with
    | JsonValueKind.Array -> value.GetArrayLength()
    | JsonValueKind.Object -> value.EnumerateObject() |> Seq.length
    | JsonValueKind.String ->
        let mutable count = 0
        for _ in value.GetString().EnumerateRunes() do
            count <- count + 1
        count
    | JsonValueKind.Null
    | JsonValueKind.False
    | JsonValueKind.Undefined -> 0
    | _ -> failwith "Cannot get length of this JSON value"

let writeElementOrNull (writer: Utf8JsonWriter) (value: JsonElement) =
    if isJqTruthy value then
        value.WriteTo(writer)
    else
        writer.WriteNullValue()

[<EntryPoint>]
let main _ =
    let apiKey = Environment.GetEnvironmentVariable("PERPLEXITY_API_KEY")
    if String.IsNullOrEmpty(apiKey) then
        failwith "PERPLEXITY_API_KEY is required"

    let tempDirectory =
        match Environment.GetEnvironmentVariable("TMPDIR") with
        | null
        | "" -> "/tmp"
        | value -> value

    let outputPath = Path.Combine(tempDirectory, "perplexity-contextualized-embeddings-test.json")

    let payload =
        """{"input":[["OpenClaw can route web search through Perplexity.","The Perplexity MCP server exposes search and reasoning tools.","Contextualized embeddings improve document chunk retrieval."]],"model":"pplx-embed-context-v1-4b"}"""

    use client = new HttpClient()
    use request = new HttpRequestMessage(HttpMethod.Post, "https://api.perplexity.ai/v1/contextualizedembeddings")
    request.Headers.Authorization <- AuthenticationHeaderValue("Bearer", apiKey)
    request.Content <- new StringContent(payload, Encoding.UTF8, "application/json")

    use response = client.Send(request)
    let responseBytes = response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
    File.WriteAllBytes(outputPath, responseBytes)

    printfn "contextualized_embeddings_http=%03d" (int response.StatusCode)

    use document = JsonDocument.Parse(responseBytes)
    let root = document.RootElement
    let data = getProperty "data" root
    let dataLength = if isJqTruthy data then jqLength data else 0

    let firstChunkData =
        if data.ValueKind = JsonValueKind.Array && data.GetArrayLength() > 0 then
            getProperty "data" (data[0])
        else
            Unchecked.defaultof<JsonElement>

    let firstChunkLength =
        if isJqTruthy firstChunkData then jqLength firstChunkData else 0

    use output = new MemoryStream()
    use writer = new Utf8JsonWriter(output, JsonWriterOptions(Indented = true))

    writer.WriteStartObject()

    writer.WritePropertyName("document_count")
    writer.WriteNumberValue(dataLength)

    writer.WritePropertyName("error")
    writeElementOrNull writer (getProperty "error" root)

    writer.WritePropertyName("first_chunk_count")
    writer.WriteNumberValue(firstChunkLength)

    writer.WritePropertyName("keys")
    writer.WriteStartArray()
    match root.ValueKind with
    | JsonValueKind.Object ->
        root.EnumerateObject()
        |> Seq.map (fun property -> property.Name)
        |> Seq.sortWith String.CompareOrdinal
        |> Seq.iter writer.WriteStringValue
    | JsonValueKind.Array ->
        for index in 0 .. root.GetArrayLength() - 1 do
            writer.WriteNumberValue(index)
    | _ -> ()
    writer.WriteEndArray()

    writer.WritePropertyName("model")
    writeElementOrNull writer (getProperty "model" root)

    writer.WriteEndObject()
    writer.Flush()
    Console.WriteLine(Encoding.UTF8.GetString(output.ToArray()))
    0
