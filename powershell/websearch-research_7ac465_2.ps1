#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a184e9675b0474739d7f8bcef785a358461614e0058fffabb546eb6f3c1deec8", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "powershell"}
# websearch-research.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.ps1 "Beschreibung des Problems"

param(
    [string]$Query,
    [string]$OutputDir = "./research"
)

if ([string]::IsNullOrEmpty($Query)) {
    Write-Output "Verwendung: $($MyInvocation.MyCommand.Name) `"Problem Beschreibung`" [OUTPUT_DIR]"
    exit 1
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$OutputFile = Join-Path $OutputDir "incident_$timestamp.md"

$builder = [System.Text.StringBuilder]::new()
[void]$builder.AppendLine("# Incident Research")
[void]$builder.AppendLine("Datum: $(Get-Date)")
[void]$builder.AppendLine("Query: $Query")
[void]$builder.AppendLine()
[void]$builder.AppendLine("## 1. Schnelle Recherche (EXA)")

$headers = @{
    Authorization = "Bearer $env:OPENROUTER_API_KEY"
}

$exaBody = @{
    model    = "openai/gpt-5.4-mini"
    messages = @(
        @{
            role    = "user"
            content = $Query
        }
    )
    plugins  = @(
        @{
            id          = "web"
            engine      = "exa"
            max_results = 5
        }
    )
} | ConvertTo-Json -Depth 10 -Compress

try {
    $exaResponse = Invoke-RestMethod `
        -Method Post `
        -Uri "https://openrouter.ai/api/v1/chat/completions" `
        -Headers $headers `
        -ContentType "application/json" `
        -Body $exaBody `
        -ErrorAction Stop

    $exaContent = $exaResponse.choices[0].message.content
    if ($null -eq $exaContent) {
        $exaContent = "Keine Ergebnisse"
    }
}
catch {
    $exaContent = "Keine Ergebnisse"
}

[void]$builder.AppendLine([string]$exaContent)
[void]$builder.AppendLine()
[void]$builder.AppendLine("---")
[void]$builder.AppendLine("## 2. Verifizierte Fakten (Perplexity)")

$perplexityBody = @{
    model    = "perplexity/sonar:online"
    messages = @(
        @{
            role    = "user"
            content = "$Query troubleshooting"
        }
    )
} | ConvertTo-Json -Depth 10 -Compress

try {
    $perplexityResponse = Invoke-RestMethod `
        -Method Post `
        -Uri "https://openrouter.ai/api/v1/chat/completions" `
        -Headers $headers `
        -ContentType "application/json" `
        -Body $perplexityBody `
        -ErrorAction Stop

    $perplexityContent = $perplexityResponse.choices[0].message.content
    if ($null -eq $perplexityContent) {
        $perplexityContent = "Keine Ergebnisse"
    }
}
catch {
    $perplexityContent = "Keine Ergebnisse"
}

[void]$builder.AppendLine([string]$perplexityContent)

[System.IO.File]::WriteAllText(
    $OutputFile,
    $builder.ToString(),
    [System.Text.UTF8Encoding]::new($false)
)

Write-Output "Gespeichert in: $OutputFile"
