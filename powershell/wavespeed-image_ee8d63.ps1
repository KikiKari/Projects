#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "11c816ab19c3b2867ff7d20eba372df4e9e3b22caed6c1b038cd88a5acd06d3a", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "powershell"}
# wavespeed-image.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# WaveSpeed Image Analysis Tool
# User-Requested Only — kostenpflichtig ($0.14/Bild)

$API_BASE = 'https://api.wavespeed.ai/v1'
$MAX_IMAGES = 7
$PRICE_PER_IMAGE = [decimal]0.14
$BANANA_TOKEN = $env:BANANA_TOKEN

function Show-Usage {
    [Console]::WriteLine("`nUsage: wavespeed-image <command> [options]`n`nCommands:`n  analyze <image...>    Analyze one or more images`n`nOptions:`n  --prompt <text>       Analysis prompt (required)`n  --dry-run             Show cost without executing`n  -h, --help            Show this help`n`nExamples:`n  wavespeed-image analyze photo.jpg --prompt `"What's in this image?`"`n  wavespeed-image analyze img1.jpg img2.jpg --prompt `"Compare these`"`n")
}

function Show-CostWarning {
    param([int]$ImageCount)

    $totalCost = ([decimal]($ImageCount * $PRICE_PER_IMAGE)).ToString('F2', [System.Globalization.CultureInfo]::InvariantCulture)
    $price = $PRICE_PER_IMAGE.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)

    [Console]::WriteLine("`n╔════════════════════════════════════════════════════════════╗")
    [Console]::WriteLine("║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║")
    [Console]::WriteLine("╠════════════════════════════════════════════════════════════╣")
    [Console]::WriteLine("║  Anzahl Bilder: $($ImageCount.ToString().PadRight(44))║")
    [Console]::WriteLine("║  Preis pro Bild: `$$($price.PadRight(43))║")
    [Console]::WriteLine("║  Gesamtkosten: ~`$$($totalCost.PadRight(44))║")
    [Console]::WriteLine("╠════════════════════════════════════════════════════════════╣")
    [Console]::WriteLine("║  Abrechnung über dein WaveSpeed Guthaben                   ║")
    [Console]::WriteLine("║  https://wavespeed.ai/account/billing                      ║")
    [Console]::WriteLine("╚════════════════════════════════════════════════════════════╝`n")
}

function Confirm-Execution {
    param([string[]]$Arguments)

    # In OpenClaw context, this would be handled by the system
    # For CLI: require explicit --confirm flag
    return $Arguments -contains '--confirm'
}

function Analyze-Images {
    param(
        [string[]]$ImagePaths,
        [string]$Prompt
    )

    [Console]::WriteLine("`n🖼️  Analysiere $($ImagePaths.Count) Bilder...")
    [Console]::WriteLine("📝 Prompt: `"$Prompt`"")
    [Console]::WriteLine("`n⏳ Anfrage wird gesendet...`n")

    $results = @(
        foreach ($image in $ImagePaths) {
            $file = [System.IO.Path]::GetFileName($image)
            @{
                file     = $file
                analysis = "[Analyse-Ergebnis für $file würde hier stehen]"
            }
        }
    )

    return @{
        success = $true
        results = $results
    }
}

function Invoke-Main {
    param([string[]]$Arguments)

    if ($Arguments.Count -eq 0 -or $Arguments -contains '-h' -or $Arguments -contains '--help') {
        Show-Usage
        exit 0
    }

    # Check auth
    if (-not $BANANA_TOKEN) {
        [Console]::Error.WriteLine('❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env')
        exit 1
    }

    $cmd = $Arguments[0]

    if ($cmd -eq 'analyze') {
        # Parse arguments
        $imagePaths = [System.Collections.Generic.List[string]]::new()
        $prompt = ''
        $i = 1

        while ($i -lt $Arguments.Count) {
            if ($Arguments[$i] -eq '--prompt') {
                $i++
                if ($i -lt $Arguments.Count -and $Arguments[$i]) {
                    $prompt = $Arguments[$i]
                }
                else {
                    $prompt = ''
                }
            }
            elseif ($Arguments[$i] -eq '--dry-run') {
                # Skip
            }
            elseif ($Arguments[$i] -eq '--confirm') {
                # Skip
            }
            elseif (-not $Arguments[$i].StartsWith('--')) {
                $imagePaths.Add($Arguments[$i])
            }
            $i++
        }

        # Validate
        if ($imagePaths.Count -eq 0) {
            [Console]::Error.WriteLine('❌ Fehler: Mindestens ein Bild-Pfad erforderlich')
            exit 1
        }

        if ($imagePaths.Count -gt $MAX_IMAGES) {
            [Console]::Error.WriteLine("❌ Fehler: Maximum $MAX_IMAGES Bilder erlaubt")
            exit 1
        }

        if (-not $prompt) {
            [Console]::Error.WriteLine('❌ Fehler: --prompt erforderlich')
            exit 1
        }

        # Validate files exist
        foreach ($image in $imagePaths) {
            if (-not (Test-Path -LiteralPath $image)) {
                [Console]::Error.WriteLine("❌ Fehler: Datei nicht gefunden: $image")
                exit 1
            }
        }

        # Show cost warning
        Show-CostWarning -ImageCount $imagePaths.Count

        # Dry run
        if ($Arguments -contains '--dry-run') {
            [Console]::WriteLine('✅ Dry-run: Keine API-Anfrage gesendet')
            [Console]::WriteLine()
            exit 0
        }

        # Check for confirmation
        if (-not (Confirm-Execution -Arguments $Arguments)) {
            [Console]::WriteLine()
            [Console]::WriteLine('⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen')
            [Console]::WriteLine("   Befehl: wavespeed-image analyze $($imagePaths -join ' ') --prompt `"$prompt`" --confirm")
            [Console]::WriteLine()
            exit 0
        }

        # Execute
        $result = Analyze-Images -ImagePaths $imagePaths.ToArray() -Prompt $prompt

        if ($result.success) {
            [Console]::WriteLine('✅ Analyse abgeschlossen')
            [Console]::WriteLine()
            foreach ($item in $result.results) {
                [Console]::WriteLine("📄 $($item.file):")
                [Console]::WriteLine("   $($item.analysis)")
                [Console]::WriteLine()
            }
        }
    }
    else {
        [Console]::Error.WriteLine("❌ Unbekannter Befehl: $cmd")
        Show-Usage
        exit 1
    }
}

try {
    Invoke-Main -Arguments @($args)
}
catch {
    [Console]::Error.WriteLine("❌ Fehler: $($_.Exception.Message)")
    exit 1
}
