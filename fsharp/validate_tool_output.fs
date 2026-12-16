// abstraction-provenance: {"artifact_sha256": "e9d52daf8f8eb69ad26330849a74ca33dacdf1da0de83f2106e44a3411fb9c34", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "fsharp"}
// validate_tool_output.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

module validate_tool_output

// Validiert Tool-Outputs gegen ein JSON-Schema.
// Für OpenClaw Tool-Call-Validierung.

open System
open System.IO
open System.Text.Json
open System.Text.Json.Nodes
open System.Text.RegularExpressions
open System.Text.Encodings.Web

// ---------------------------------------------------------------------------
// json_processor: Parsen, Reparieren und Validieren von JSON
// ---------------------------------------------------------------------------

/// Fehler bei der JSON-Validierung (entspricht JSONValidationError).
type JSONValidationError(msg: string) =
    inherit Exception(msg)

/// Feldtypen des dynamischen Modells.
type FieldType =
    | TString
    | TInteger
    | TNumber
    | TBoolean
    | TArray
    | TObject

/// Spezifikation eines Modellfeldes.
type FieldSpec =
    { Type: FieldType
      InRequired: bool
      Default: JsonElement option
      Description: string }

/// Dynamisches Modell (entspricht dem per create_model erzeugten Pydantic-Modell).
type DynamicModel =
    { Fields: (string * FieldSpec) list }

module private Json =

    let tryProp (name: string) (el: JsonElement) : JsonElement option =
        match el.ValueKind with
        | JsonValueKind.Object ->
            match el.TryGetProperty name with
            | true, v -> Some v
            | _ -> None
        | _ -> None

    let tryString (name: string) (el: JsonElement) : string option =
        match tryProp name el with
        | Some v when v.ValueKind = JsonValueKind.String -> Some(v.GetString())
        | _ -> None

    let tryStringList (name: string) (el: JsonElement) : string list =
        match tryProp name el with
        | Some v when v.ValueKind = JsonValueKind.Array ->
            v.EnumerateArray()
            |> Seq.filter (fun x -> x.ValueKind = JsonValueKind.String)
            |> Seq.map (fun x -> x.GetString())
            |> List.ofSeq
        | _ -> []

    let deepCopy (el: JsonElement) : JsonElement =
        JsonDocument.Parse(el.GetRawText()).RootElement

    let ofString (s: string) : JsonElement =
        JsonDocument.Parse(JsonSerializer.Serialize(s)).RootElement

    let ofInt64 (i: int64) : JsonElement =
        JsonDocument.Parse(string i).RootElement

    let ofDouble (d: float) : JsonElement =
        JsonDocument.Parse(JsonSerializer.Serialize(d)).RootElement

    let ofBool (b: bool) : JsonElement =
        JsonDocument.Parse(if b then "true" else "false").RootElement

    let nullElement : JsonElement =
        JsonDocument.Parse("null").RootElement

    let typeName (el: JsonElement) : string =
        match el.ValueKind with
        | JsonValueKind.String -> "string"
        | JsonValueKind.Number -> "number"
        | JsonValueKind.True
        | JsonValueKind.False -> "boolean"
        | JsonValueKind.Array -> "array"
        | JsonValueKind.Object -> "object"
        | JsonValueKind.Null -> "null"
        | _ -> "unknown"

    let fieldTypeName (t: FieldType) : string =
        match t with
        | TString -> "string"
        | TInteger -> "integer"
        | TNumber -> "number"
        | TBoolean -> "boolean"
        | TArray -> "array"
        | TObject -> "object"
