// abstraction-provenance: {"artifact_sha256": "c2713139bb6d2ced852a87eae1f7409e4337d16c95858c9fa8098a3bdc89fb65", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "fsharp"}
// vision-check.html — portiert nach fsharp
// Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
// auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

let readSourceFile (outputPath: string) =
    let fullOutputPath = Path.GetFullPath(outputPath)
    let candidates =
        [| Path.Combine(Environment.CurrentDirectory, "vision-check.html")
           Path.Combine(AppContext.BaseDirectory, "vision-check.html")
           Path.Combine(Path.GetDirectoryName(fullOutputPath) |> Option.ofObj |> Option.defaultValue "", "vision-check.html") |]
        |> Array.distinct

    candidates
    |> Array.tryFind File.Exists
    |> Option.defaultWith (fun () ->
        invalidOp "Die Quelldatei vision-check.html wurde nicht gefunden.")

let main (arguments: string array) =
    if arguments.Length <> 1 then
        eprintfn "Verwendung: VisionCheck <Ausgabedatei>"
        2
    else
        try
            let outputPath = Path.GetFullPath(arguments[0])
            let sourcePath = readSourceFile outputPath
            let source = File.ReadAllText(sourcePath, Encoding.UTF8)

            if not (source.Contains("<!DOCTYPE html>", StringComparison.OrdinalIgnoreCase))
               || not (source.Contains("<html", StringComparison.OrdinalIgnoreCase))
               || not (source.Contains("</html>", StringComparison.OrdinalIgnoreCase)) then
                invalidOp "Die Quelldatei enthält kein vollständiges HTML-Dokument."

            let outputDirectory = Path.GetDirectoryName(outputPath)
            if not (String.IsNullOrEmpty(outputDirectory)) then
                Directory.CreateDirectory(outputDirectory) |> ignore

            File.WriteAllText(outputPath, source, UTF8Encoding(false))
            0
        with error ->
            eprintfn "Fehler: %s" error.Message
            1

main (Environment.GetCommandLineArgs() |> Array.skip 1) |> exit
