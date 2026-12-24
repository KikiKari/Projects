// abstraction-provenance: {"artifact_sha256": "3fc4c0f6ab0640d56a4aa8e9125e48e3904b1bd3b01cb5155ce0d9a1e58797ec", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "fsharp"}
// test_status_overview.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO

let findTestFile (arguments: string array) =
    let candidates =
        seq {
            yield! arguments
            yield Path.Combine(__SOURCE_DIRECTORY__, "test_status_overview.cjs")
            yield Path.Combine(Environment.CurrentDirectory, "test_status_overview.cjs")
        }

    candidates
    |> Seq.map (fun path -> Path.GetFullPath(path))
    |> Seq.tryFind File.Exists

match findTestFile fsi.CommandLineArgs.[1..] with
| None ->
    eprintfn "Die Datei test_status_overview.cjs wurde nicht gefunden."
    Environment.ExitCode <- 1
| Some testFile ->
    let startInfo = ProcessStartInfo()
    startInfo.FileName <- "node"
    startInfo.ArgumentList.Add("--test")
    startInfo.ArgumentList.Add(testFile)
    startInfo.UseShellExecute <- false

    use process = new Process()
    process.StartInfo <- startInfo

    try
        if process.Start() then
            process.WaitForExit()
            Environment.ExitCode <- process.ExitCode
        else
            eprintfn "Node.js konnte nicht gestartet werden."
            Environment.ExitCode <- 1
    with ex ->
        eprintfn "%s" ex.Message
        Environment.ExitCode <- 1
