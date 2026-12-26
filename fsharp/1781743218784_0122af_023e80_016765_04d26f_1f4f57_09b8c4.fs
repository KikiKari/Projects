// abstraction-provenance: {"artifact_sha256": "b61eeeb5e54ad1f89b12277fb98e94c9c068b5265851548b0514996f664590e8", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "fsharp"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach fsharp
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        fprintfn stderr "Aufruf: %s <Ausgabedatei>" (Path.GetFileName(System.Diagnostics.Process.GetCurrentProcess().MainModule.FileName))
        exit 1

    let outputPath = argv.[0]

    // Lese das Skript selbst ein, um den HTML-Teil zu extrahieren
    let scriptPath = System.Diagnostics.Process.GetCurrentProcess().MainModule.FileName
    let sourceText = File.ReadAllText(scriptPath, Encoding.UTF8)
    let lines = sourceText.Split('\n') |> Array.toList

    // Extrahiere HTML-Inhalt
    let rec extractHtml lines inHtml htmlLines =
        match lines with
        | [] -> htmlLines |> List.rev
        | line :: rest ->
            if line = "#|__END_HTML__" then
                htmlLines |> List.rev
            elif inHtml then
                if line.StartsWith("#|") then
                    extractHtml rest true ((line.Substring(2)) :: htmlLines)
                else
                    extractHtml rest true htmlLines
            elif line.StartsWith("#|<!DOCTYPE html>") then
                extractHtml rest true ([line.Substring(2)] :: htmlLines)
            else
                extractHtml rest false htmlLines

    let htmlLines = extractHtml lines false []
    let htmlContent = String.Join("\n", htmlLines)

    // Versuche, die HTML-Datei zu schreiben
    try
        File.WriteAllText(outputPath, htmlContent, Encoding.UTF8)
    with ex ->
        fprintfn stderr "Fehler beim Schreiben der Datei %s" outputPath
        exit 1

    0
