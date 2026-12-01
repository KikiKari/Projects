// abstraction-provenance: {"artifact_sha256": "0fe03b962636938cfa71ad19f0cfc17f2db137d0f9e0fd952869409697fb6466", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "fsharp"}
// test_external_speech_filter.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

module Test_external_speech_filter

open Node.Test
open Node.Assert.Strict
open Content_core

[<Tests>]
let tests =
    let testCases = 
        [false; true]
        |> List.collect (fun enabled ->
            [".Text"; ". Text"; "  .Text"; "\t\n. Text"; "Normal"; "Ein Satz. Noch einer"; ""]
            |> List.map (fun text -> (enabled, text))
        )
    
    testCases
    |> List.iter (fun (enabled, text) ->
        let testName = sprintf "%A" (enabled, text)
        test testName (fun () ->
            let expected = enabled && text.TrimStart().StartsWith(".")
            Assert.equal(filter text enabled, expected)
        )
    )
