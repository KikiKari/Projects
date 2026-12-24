// abstraction-provenance: {"artifact_sha256": "f2d2d4c0847d6d1cb4e36ed2a7941a410404cea6ff269704c385448ecbedd8ce", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "fsharp"}
// test_vlc_switch.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Threading.Tasks

[<EntryPoint>]
let main _ =
    let testFile = Path.Combine(__SOURCE_DIRECTORY__, "test_vlc_switch.cjs")

    if not (File.Exists testFile) then
        eprintfn "Cannot find %s" testFile
        1
    else
        let startInfo = ProcessStartInfo()
        startInfo.FileName <- "node"
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        startInfo.ArgumentList.Add(testFile)

        use process = new Process()
        process.StartInfo <- startInfo

        try
            if not (process.Start()) then
                eprintfn "Could not start Node.js."
                1
            else
                let stdoutTask = process.StandardOutput.ReadToEndAsync()
                let stderrTask = process.StandardError.ReadToEndAsync()
                process.WaitForExit()

                Task.WaitAll [| stdoutTask :> Task; stderrTask :> Task |]

                let stdout = stdoutTask.Result
                let stderr = stderrTask.Result

                if not (String.IsNullOrEmpty stdout) then
                    Console.Out.Write(stdout)

                if not (String.IsNullOrEmpty stderr) then
                    Console.Error.Write(stderr)

                process.ExitCode
        with error ->
            eprintfn "%s" error.Message
            1
