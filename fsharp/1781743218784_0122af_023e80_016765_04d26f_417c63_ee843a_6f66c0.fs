// abstraction-provenance: {"artifact_sha256": "9514e21948cb4cc5f6db49821f58fd9cfb17909d4807192030274be47cd5a9ea", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "fsharp"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach fsharp
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

[<EntryPoint>]
let main args =
    if args.Length <> 1 then
        Console.Error.WriteLine("Aufruf: <Programm> <Ausgabedatei>")
        1
    else
        let scriptPath = Environment.GetCommandLineArgs().[0]
        let scriptText = File.ReadAllText(scriptPath, Encoding.UTF8)
        let lines = scriptText.Split('\n') |> Array.toList
        let mutable htmlLines = []
        let mutable inHtml = false

        for line in lines do
            if not inHtml then
                if line = "#|<!DOCTYPE html>" then
                    inHtml <- true
                    htmlLines <- (line.Substring(2)) :: htmlLines
            else
                if line = "#|</html>" then
                    htmlLines <- (line.Substring(2)) :: htmlLines
                    htmlLines <- htmlLines |> List.rev
                    let htmlContent = String.Join("\n", htmlLines)
                    let outputPath = args.[0]
                    try
                        File.WriteAllText(outputPath, htmlContent, Encoding.UTF8)
                        0
                    with ex ->
                        Console.Error.WriteLine($"Fehler beim Schreiben der Datei {outputPath}")
                        1
                else
                    htmlLines <- (line.Substring(2)) :: htmlLines

        // Wenn wir das Ende des HTML-Blocks nicht erreicht haben, ist das Skript fehlerhaft
        if not inHtml then
            Console.Error.WriteLine("Fehler: HTML-Block nicht gefunden")
            1
        else
            0
