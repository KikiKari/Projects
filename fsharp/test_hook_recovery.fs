// abstraction-provenance: {"artifact_sha256": "57476881da9b7cbee471f726c1314b400fb3bb28652a9cb983f976d16d7ba740", "source_sha256": "c46a458cc9e1022b130a67b867b90b80af403cadde65b4fe937e465291d13218", "target_language": "fsharp"}
// test_hook_recovery.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_hook_recovery.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_hook_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO

[<EntryPoint>]
let main _ =
    let testFile = Path.Combine(__SOURCE_DIRECTORY__, "test_hook_recovery.cjs")

    if not (File.Exists testFile) then
        eprintfn "Testdatei nicht gefunden: %s" testFile
        1
    else
        let node = Environment.GetEnvironmentVariable("NODE") |> Option.ofObj |> Option.defaultValue "node"
        let startInfo = ProcessStartInfo(node)
        startInfo.ArgumentList.Add("--test")
        startInfo.ArgumentList.Add(testFile)
        startInfo.WorkingDirectory <- __SOURCE_DIRECTORY__
        startInfo.UseShellExecute <- false

        try
            use process = Process.Start(startInfo)
            process.WaitForExit()
            process.ExitCode
        with ex ->
            eprintfn "Tests konnten nicht gestartet werden: %s" ex.Message
            1
