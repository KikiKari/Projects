// abstraction-provenance: {"artifact_sha256": "b7eea737917486d921b1484eede6beac22866264ecec0ccc1f0610b26054623a", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "fsharp"}
// test-embeddings.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text
open System.Text.Json

// : "${PERPLEXITY_API_KEY:?PERPLEXITY_API_KEY is required}"
let apiKey =
    match Environment.GetEnvironmentVariable "PERPLEXITY_API_KEY" with
    | null
    | "" -> failwith "PERPLEXITY_API_KEY is required"
    | key -> key

// out="${TMPDIR:-/tmp}/perplexity-embeddings-test.json"
let tmpDir =
    match Environment.GetEnvironmentVariable "TMPDIR" with
    | null
    | "" -> "/tmp"
    | dir -> dir

let outFile = Path.Combine(tmpDir, "perplexity-embeddings-test.json")

// jq -nc '{input: [...], model: "pplx-embed-v1-4b"}'
let payload =
    use ms = new MemoryStream()
    use writer = new Utf8JsonWriter(ms)
    writer.WriteStartObject()
    writer.WriteStartArray("input")

    [ "Scientists explore the universe driven by curiosity."
      "Curiosity compels us to seek explanations, not just observations."
      "Historical discoveries began with curious questions."
      "The pursuit of knowledge distinguishes human curiosity from mere stimulus response."
      "Philosophy examines the nature of curiosity." ]
    |> List.iter writer.WriteStringValue

    writer.WriteEndArray()
    writer.WriteString("model", "pplx-embed-v1-4b")
    writer.WriteEndObject()
    writer.Flush()
    Encoding.UTF8.GetString(ms.ToArray())

// jq-Hilfsfunktionen fuer die Auswertung der Antwort
let tryProp (name: string) (el: JsonElement) =
    if el.ValueKind = JsonValueKind.Object then
        match el.TryGetProperty name with
        | true, value -> Some value
        | _ -> None
    else
        None

// jq-Semantik von `// alternative`: fehlend, null oder false -> Alternative
let alt (name: string) (el: JsonElement) =
    match tryProp name el with
    | Some v when v.ValueKind <> JsonValueKind.Null && v.ValueKind <> JsonValueKind.False -> Some v
    | _ -> None

// jq-Semantik von `length`
let jqLength (el: JsonElement) =
    match el.ValueKind with
    | JsonValueKind.Array -> el.GetArrayLength()
    | JsonValueKind.Object -> el.EnumerateObject() |> Seq.length
    | JsonValueKind.String -> el.GetString().Length
    | _ -> 0

// Gibt den Wert wie `expr // alternative` aus, sonst JSON-null
let writeAlt (writer: Utf8JsonWriter) (name: string) (el: JsonElement) (prop: string) =
    writer.WritePropertyName(name)
    match alt prop el with
    | Some v -> v.WriteTo(writer)
    | None -> writer.WriteNullValue()

// POST mit curl-Semantik: Statuscode ermitteln, Body in Datei schreiben
let runRequest () =
    use request = new HttpRequestMessage(HttpMethod.Post, "https://api.perplexity.ai/v1/embeddings")
    request.Content <- new StringContent(payload, Encoding.UTF8, "application/json")
    request.Headers.Add("Authorization", sprintf "Bearer %s" apiKey)

    use client = new HttpClient()
    use response = client.SendAsync(request).GetAwaiter().GetResult()
    let code = int response.StatusCode
    let body = response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
    File.WriteAllText(outFile, body)
    code

// jq '{keys: keys, model: ..., item_count: ..., first_dim: ..., error: ...}' "$out"
let printSummary () =
    use doc = JsonDocument.Parse(File.ReadAllText(outFile))
    let root = doc.RootElement

    use ms = new MemoryStream()
    use writer = new Utf8JsonWriter(ms, JsonWriterOptions(Indented = true))
    writer.WriteStartObject()

    // keys: keys  (Objektschluessel, sortiert)
    writer.WriteStartArray("keys")

    match root.ValueKind with
    | JsonValueKind.Object ->
        root.EnumerateObject()
        |> Seq.map (fun p -> p.Name)
        |> Seq.sort
        |> Seq.iter writer.WriteStringValue
    | _ -> ()

    writer.WriteEndArray()

    // model: (.model // null)
    writeAlt writer "model" root "model"

    // item_count: ((.data // []) | length)
    writer.WritePropertyName("item_count")
    writer.WriteNumberValue(alt "data" root |> Option.map jqLength |> Option.defaultValue 0)

    // first_dim: (((.data // [])[0].
