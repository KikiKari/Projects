// abstraction-provenance: {"artifact_sha256": "d9bb36f109f80519732650cde60cb898f32d511194b98d46bf4d0ae6a9216acf", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "fsharp"}
// test_extension.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO

let candidates =
    [ Path.Combine(__SOURCE_DIRECTORY__, "test_extension.cjs")
      Path.Combine(Environment.CurrentDirectory, "test_extension.cjs") ]
    |> List.distinct

match candidates |> List.tryFind File.Exists with
| None ->
    eprintfn "test_extension.cjs wurde nicht gefunden."
    Environment.ExitCode <- 1
| Some testFile ->
    let startInfo = ProcessStartInfo()
    startInfo.FileName <- "node"
    startInfo.ArgumentList.Add(testFile)
    startInfo.WorkingDirectory <- Path.GetDirectoryName(Path.GetFullPath(testFile))
    startInfo.UseShellExecute <- false

    use child = new Process()
    child.StartInfo <- startInfo

    try
        if child.Start() then
            child.WaitForExit()
            Environment.ExitCode <- child.ExitCode
        else
            eprintfn "Node.js konnte nicht gestartet werden."
            Environment.ExitCode <- 1
    with ex ->
        eprintfn "%s" ex.Message
        Environment.ExitCode <- 1
