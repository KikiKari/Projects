// abstraction-provenance: {"artifact_sha256": "f7b18a797d9cc04a400981dd1f1d18e51afc20073dddd45720de44816f219879", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "fsharp"}
// websearch-monitor.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

open System
open System.Net.Http
open System.Text.Json
open System.Text.Json.Nodes

[<EntryPoint>]
let main args =
    let topic = if args.Length > 0 then args.[0] else "Linux kernel security updates"
    printfn "Prüfe: %s" topic

    // Versuche zuerst Tavily CLI
    let processStartInfo = System.Diagnostics.ProcessStartInfo()
    processStartInfo.FileName <- "tvly"
    processStartInfo.Arguments <- $"search \"{topic}\" --topic news --time-range week --max-results 5 --include-answer advanced"
    processStartInfo.RedirectStandardOutput <- true
    processStartInfo.RedirectStandardError <- true
    processStartInfo.UseShellExecute <- false
    processStartInfo.CreateNoWindow <- true

    use process = System.Diagnostics.Process.Start(processStartInfo)
    if process.WaitForExit(5000) then
        let output = process.StandardOutput.ReadToEnd()
        let errorOutput = process.StandardError.ReadToEnd()
        if String.IsNullOrEmpty(errorOutput) then
            try
                let jsonNode = JsonNode.Parse(output)
                let answer = jsonNode?["answer"]
                if answer <> null then
                    printfn "%s" (answer.GetValue<string>())
                else
                    printfn "Keine Zusammenfassung verfügbar"
            with _ ->
                printfn "Keine Zusammenfassung verfügbar"
        else
            // Fallback zu einfacher Web-Suche
            searchFallback topic
    else
        // Fallback zu einfacher Web-Suche
        searchFallback topic

    0

let searchFallback (topic: string) =
    let httpClient = new HttpClient()
    let encodedTopic = Uri.EscapeDataString(topic).Replace("+", "%20")
    let url = $"http://localhost:8888/search?q={encodedTopic}&format=json"
    
    try
        let! response = httpClient.GetStringAsync(url)
        try
            let json = JsonNode.Parse(response)
            let results = json?["results"]
            if results <> null && results.GetValueKind() = JsonValueKind.Array then
                let count = min 3 (results.GetArrayLength())
                for i in 0 .. count - 1 do
                    let item = results.[i]
                    let title = item?["title"]
                    let url = item?["url"]
                    if title <> null && url <> null then
                        printfn "%s" (title.GetValue<string>())
                        printfn "%s" (url.GetValue<string>())
            else
                printfn "Keine Ergebnisse verfügbar"
        with _ ->
            printfn "SearXNG nicht verfügbar"
    with _ ->
        printfn "SearXNG nicht verfügbar"
