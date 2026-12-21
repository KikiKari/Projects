// abstraction-provenance: {"artifact_sha256": "719bd8e0519512b51094a5a48e18a3d5b05541e9ee4b800db2b57fa3e1a32b04", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "fsharp"}
// wavespeed-image.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.Globalization
open System.IO

// Konfiguration
let private apiBase = "https://api.wavespeed.ai/v1"
let private maxImages = 7
let private pricePerImage = 0.14

let private showUsage () =
    Console.WriteLine(
        "\nUsage: wavespeed-image <command> [options]\n\nCommands:\n  analyze <image...>    Analyze one or more images\n\nOptions:\n  --prompt <text>       Analysis prompt (required)\n  --dry-run             Show cost without executing\n  -h, --help            Show this help\n\nExamples:\n  wavespeed-image analyze photo.jpg --prompt \"What's in this image?\"\n  wavespeed-image analyze img1.jpg img2.jpg --prompt \"Compare these\"\n"
    )

let private showCostWarning imageCount =
    let totalCost = (float imageCount * pricePerImage).ToString("0.00", CultureInfo.InvariantCulture)
    let price = pricePerImage.ToString("0.##", CultureInfo.InvariantCulture)

    Console.WriteLine("\n╔════════════════════════════════════════════════════════════╗")
    Console.WriteLine("║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║")
    Console.WriteLine("╠════════════════════════════════════════════════════════════╣")
    Console.WriteLine($"║  Anzahl Bilder: {imageCount.ToString().PadRight(44)}║")
    Console.WriteLine($"║  Preis pro Bild: ${price.PadRight(43)}║")
    Console.WriteLine($"║  Gesamtkosten: ~${totalCost.PadRight(44)}║")
    Console.WriteLine("╠════════════════════════════════════════════════════════════╣")
    Console.WriteLine("║  Abrechnung über dein WaveSpeed Guthaben                   ║")
    Console.WriteLine("║  https://wavespeed.ai/account/billing                      ║")
    Console.WriteLine("╚════════════════════════════════════════════════════════════╝\n")

let private confirmExecution (args: string list) =
    // Im OpenClaw-Kontext würde dies vom System übernommen.
    // Für die CLI ist ein explizites --confirm erforderlich.
    args |> List.contains "--confirm"

type private AnalysisResult =
    {
        File: string
        Analysis: string
    }

let private analyzeImages (imagePaths: string list) (prompt: string) =
    Console.WriteLine($"\n🖼️  Analysiere {imagePaths.Length} Bilder...")
    Console.WriteLine($"📝 Prompt: \"{prompt}\"")
    Console.WriteLine("\n⏳ Anfrage wird gesendet...\n")

    // Die Antwort wird derzeit simuliert.
    let results =
        imagePaths
        |> List.map (fun imagePath ->
            let fileName = Path.GetFileName(imagePath)
            {
                File = fileName
                Analysis = $"[Analyse-Ergebnis für {fileName} würde hier stehen]"
            })

    true, results

let private main (args: string array) =
    let arguments = Array.toList args

    if arguments.IsEmpty || arguments |> List.exists (fun arg -> arg = "-h" || arg = "--help") then
        showUsage ()
        0
    else
        // Token aus der Umgebung laden und prüfen.
        let bananaToken = Environment.GetEnvironmentVariable("BANANA_TOKEN")

        if String.IsNullOrEmpty bananaToken then
            Console.Error.WriteLine("❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env")
            1
        else
            let command = arguments.Head

            if command = "analyze" then
                let imagePaths = ResizeArray<string>()
                let mutable prompt = ""
                let mutable i = 1

                while i < arguments.Length do
                    if arguments[i] = "--prompt" then
                        i <- i + 1
                        prompt <- if i < arguments.Length then arguments[i] else ""
                    elif arguments[i] = "--dry-run" || arguments[i] = "--confirm" then
                        ()
                    elif not (arguments[i].StartsWith("--", StringComparison.Ordinal)) then
                        imagePaths.Add(arguments[i])

                    i <- i + 1

                if imagePaths.Count = 0 then
                    Console.Error.WriteLine("❌ Fehler: Mindestens ein Bild-Pfad erforderlich")
                    1
                elif imagePaths.Count > maxImages then
                    Console.Error.WriteLine($"❌ Fehler: Maximum {maxImages} Bilder erlaubt")
                    1
                elif String.IsNullOrEmpty prompt then
                    Console.Error.WriteLine("❌ Fehler: --prompt erforderlich")
                    1
                else
                    let missingFile =
                        imagePaths
                        |> Seq.tryFind (fun imagePath -> not (File.Exists imagePath))

                    match missingFile with
                    | Some imagePath ->
                        Console.Error.WriteLine($"❌ Fehler: Datei nicht gefunden: {imagePath}")
                        1
                    | None ->
                        showCostWarning imagePaths.Count

                        if arguments |> List.contains "--dry-run" then
                            Console.WriteLine("✅ Dry-run: Keine API-Anfrage gesendet\n")
                            0
                        elif not (confirmExecution arguments) then
                            let paths = String.Join(" ", imagePaths)
                            Console.WriteLine("\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen")
                            Console.WriteLine($"   Befehl: wavespeed-image analyze {paths} --prompt \"{prompt}\" --confirm\n")
                            0
                        else
                            let success, results = analyzeImages (List.ofSeq imagePaths) prompt

                            if success then
                                Console.WriteLine("✅ Analyse abgeschlossen\n")

                                for result in results do
                                    Console.WriteLine($"📄 {result.File}:")
                                    Console.WriteLine($"   {result.Analysis}\n")

                            0
            else
                Console.Error.WriteLine($"❌ Unbekannter Befehl: {command}")
                showUsage ()
                1

[<EntryPoint>]
let entryPoint args =
    try
        main args
    with error ->
        Console.Error.WriteLine($"❌ Fehler: {error.Message}")
        1
