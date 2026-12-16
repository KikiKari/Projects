// abstraction-provenance: {"artifact_sha256": "9b99df7f655cc86f11c22c4e015dd40e83595ba8d0c71d1f13b79451617aebbb", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "fsharp"}
// wait-for-text.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.Text.RegularExpressions

[<EntryPoint>]
let main argv =
    let mutable target = ""
    let mutable pattern = ""
    let mutable grepFlag = "-E"
    let mutable timeout = 15
    let mutable interval = 0.5
    let mutable lines = 1000

    let rec parseArgs args =
        match args with
        | [] -> ()
        | "-t" :: value :: rest ->
            target <- value
            parseArgs rest
        | "--target" :: value :: rest ->
            target <- value
            parseArgs rest
        | "-p" :: value :: rest ->
            pattern <- value
            parseArgs rest
        | "--pattern" :: value :: rest ->
            pattern <- value
            parseArgs rest
        | "-F" :: rest ->
            grepFlag <- "-F"
            parseArgs rest
        | "--fixed" :: rest ->
            grepFlag <- "-F"
            parseArgs rest
        | "-T" :: value :: rest ->
            timeout <- int value
            parseArgs rest
        | "--timeout" :: value :: rest ->
            timeout <- int value
            parseArgs rest
        | "-i" :: value :: rest ->
            interval <- float value
            parseArgs rest
        | "--interval" :: value :: rest ->
            interval <- float value
            parseArgs rest
        | "-l" :: value :: rest ->
            lines <- int value
            parseArgs rest
        | "--lines" :: value :: rest ->
            lines <- int value
            parseArgs rest
        | "-h" :: _ ->
            usage()
            exit 0
        | "--help" :: _ ->
            usage()
            exit 0
        | unknown :: _ ->
            eprintfn "Unknown option: %s" unknown
            usage()
            exit 1

    and usage() =
        printfn """Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help"""

    parseArgs argv

    if String.IsNullOrEmpty target || String.IsNullOrEmpty pattern then
        eprintfn "target and pattern are required"
        usage()
        exit 1

    if timeout < 0 then
        eprintfn "timeout must be a non-negative integer number of seconds"
        exit 1

    if lines < 0 then
        eprintfn "lines must be a non-negative integer"
        exit 1

    let startEpoch = DateTime.UtcNow.ToUnixTimeSeconds()
    let deadline = startEpoch + uint64 timeout

    let mutable found = false

    while not found do
        let processStartInfo = ProcessStartInfo()
        processStartInfo.FileName <- "tmux"
        processStartInfo.ArgumentList.Add("capture-pane")
        processStartInfo.ArgumentList.Add("-p")
        processStartInfo.ArgumentList.Add("-J")
        processStartInfo.ArgumentList.Add("-t")
        processStartInfo.ArgumentList.Add(target)
        processStartInfo.ArgumentList.Add("-S")
        processStartInfo.ArgumentList.Add(sprintf "-%d" lines) |> ignore
        processStartInfo.RedirectStandardOutput <- true
        processStartInfo.RedirectStandardError <- true
        processStartInfo.UseShellExecute <- false
        processStartInfo.CreateNoWindow <- true

        use process = Process.Start(processStartInfo)
        let stdout = process.StandardOutput.ReadToEnd()
        let stderr = process.StandardError.ReadToEnd()
        process.WaitForExit()

        if process.ExitCode <> 0 && not (String.IsNullOrEmpty stderr) then
            // Ignore errors if they're just about empty panes, etc.
            ()

        let matchFound =
            if grepFlag = "-F" then
                Regex.IsMatch(stdout, Regex.Escape(pattern), RegexOptions.None)
            else
                Regex.IsMatch(stdout, pattern, RegexOptions.None)

        if matchFound then
            found <- true
        else
            let now = DateTime.UtcNow.ToUnixTimeSeconds()
            if now >= deadline then
                eprintfn "Timed out after %ds waiting for pattern: %s" timeout pattern
                eprintfn "Last %d lines from %s:" lines target
                eprintfn "%s" stdout
                exit 1
            else
                System.Threading.Thread.Sleep(TimeSpan.FromSeconds interval) |> ignore

    0
