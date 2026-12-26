// abstraction-provenance: {"artifact_sha256": "34f1729220ebdcfa031e63b5b7f07e5785940f39294258e826284167e7c5ba33", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "fsharp"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach fsharp
// Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        fprintfn stderr "Aufruf: %s <Ausgabedatei>" (Environment.GetCommandLineArgs().[0])
        1
    else
        let beginMarker = "/*HTML_CONTENT_BEGIN\n"
        let endMarker = "HTML_CONTENT_END*/"
        
        // Read the current assembly (executable) as a file
        let exePath = Environment.GetCommandLineArgs().[0]
        let contents =
            try
                File.ReadAllText(exePath, Encoding.UTF8)
            with ex ->
                fprintfn stderr "Fehler beim Lesen der Quelldatei %s" exePath
                exit 1
        
        let beginIndex = contents.IndexOf(beginMarker, StringComparison.Ordinal)
        if beginIndex < 0 then
            fprintfn stderr "Fehler beim Lesen der Quelldatei %s" exePath
            exit 1
        
        let beginContentIndex = beginIndex + beginMarker.Length
        let endIndex = contents.IndexOf(endMarker, beginContentIndex, StringComparison.Ordinal)
        if endIndex < 0 then
            fprintfn stderr "Fehler beim Lesen der Quelldatei %s" exePath
            exit 1
        
        let htmlSize = endIndex - beginContentIndex
        let htmlContent = contents.Substring(beginContentIndex, htmlSize)
        
        let outputPath = argv.[0]
        try
            File.WriteAllText(outputPath, htmlContent, Encoding.UTF8)
            0
        with ex ->
            fprintfn stderr "Fehler beim Schreiben der Datei %s" outputPath
            exit 1
