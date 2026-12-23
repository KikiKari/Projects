// abstraction-provenance: {"artifact_sha256": "4eb3b424da47ac0824353ec5ba99ede71599b20304419cdf88815d9f122e8f8f", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "fsharp"}
// test_background_runtime.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO

[<EntryPoint>]
let main _ =
    let testFile = Path.Combine(__SOURCE_DIRECTORY__, "test_background_runtime.cjs")

    if not (File.Exists testFile) then
        eprintfn "Test suite not found: %s" testFile
        1
    else
        let startInfo = ProcessStartInfo("node")
        startInfo.UseShellExecute <- false
        startInfo.WorkingDirectory <- __SOURCE_DIRECTORY__
        startInfo.ArgumentList.Add("--test")
        startInfo.ArgumentList.Add(testFile)

        use process = new Process()
        process.StartInfo <- startInfo

        if process.Start() then
            process.WaitForExit()
            process.ExitCode
        else
            eprintfn "Could not start Node.js."
            1
