#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "8ab3945ee11c5a89c23de432f5c03989cc7729199de773bf7d75448899307061", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "powershell"}
# websearch-research.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.ps1 "Beschreibung des Problems"

param(
    [Parameter(Position = 0)]
    [string]$Query,

    [Parameter(Position = 1)]
    [string]$OutputDir = './research'
)

if ([string]::IsNullOrEmpty($Query)) {
    Write-Host "Verwendung: $($MyInvocation.MyCommand.Name) `"Problem Beschreibung`" [OUTPUT_DIR]"
    exit 1
}

if ([string]::IsNullOrEmpty($OutputDir)) {
    $OutputDir = './research'
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$OutputFile = Join-Path -Path $OutputDir -ChildPath ('incident_{0}.md' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

$ApiUri = 'https://openrouter.ai/api/v1/chat/completions'
$ApiKey = $env:OPENROUTER_API_KEY

function Invoke-OpenRouter {
    param(
        [Parameter(Mandatory)][string]$Body,
        [Parameter(Mandatory)][hashtable]$Headers,
        [string]$ContentType
    )

    $requestParams = @{
        Uri     = $ApiUri
        Method  = 'Post'
        Headers = $Headers
        Body    = $Body
    }
    if ($ContentType) { $requestParams['ContentType'] = $ContentType }

    try {
        $response = Invoke-RestMethod @requestParams -ErrorAction Stop
        $content = $response.choices[0].message.content
        if ([string]::IsNullOrEmpty($content)) {
            return 'Keine Ergebnisse'
        }
        return $content
    }
    catch {
        return 'Keine Ergebnisse'
    }
}

Add-Content -Path $OutputFile -Value '# Incident Research'
Add-Content -Path $OutputFile -Value "Datum: $(Get-Date)"
Add-Content -Path $OutputFile -Value "Query: $Query"
Add-Content -Path $OutputFile -Value ''

# 1. EXA für schnelle Recherche
Add-Content -Path $OutputFile -Value '## 1. Schnelle Recherche (EXA)'

$exaBody = [ordered]@{
    model    = 'openai/gpt-5.6-terra'
    messages = @(@{ role = 'user'; content = $Query })
    plugins  = @(@{ id = 'web'; engine = 'exa'; max_results = 5 })
} | ConvertTo-Json -Depth 10 -Compress

$exaHeaders = @{
    'Authorization' = "Bearer $ApiKey"
}

$exaResult = Invoke-OpenRouter -Body $exaBody -Headers $exaHeaders -ContentType 'application/json'
Add-Content -Path $OutputFile -Value $exaResult

Add-Content -Path $OutputFile -Value ''
Add-Content -Path $OutputFile -Value '---'

# 2. Verifizierte Quellen (Perplexity) falls verfügbar
Add-Content -Path $OutputFile -Value '## 2. Verifizierte Fakten (Perplexity)'

$perplexityBody = [ordered]@{
    model    = 'perplexity/sonar:online'
    messages = @(@{ role = 'user'; content = "$Query troubleshooting" })
} | ConvertTo-Json -Depth 10 -Compress

$perplexityHeaders = @{
    'Authorization' = "Bearer $ApiKey"
}

$perplexityResult = Invoke-OpenRouter -Body $perplexityBody -Headers $perplexityHeaders
Add-Content -Path $OutputFile -Value $perplexityResult

Add-Content -Path $OutputFile -Value ''
Write-Host "Gespeichert in: $OutputFile"
