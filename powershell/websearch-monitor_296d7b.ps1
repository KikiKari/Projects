#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f9c876dd326fbb8aba671fc31b92dbf85d220d99ffca736a0fb8e20ce18fe790", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "powershell"}
# websearch-monitor.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.ps1 [TOPIC]

param(
    [Parameter(Position = 0)]
    [string]$Topic = "Linux kernel security updates"
)

# Security-News prüfen
Write-Output "Prüfe: $Topic"

# Versuche zuerst Tavily CLI
if (Get-Command tvly -ErrorAction SilentlyContinue) {
    $output = & tvly search $Topic --topic news --time-range week --max-results 5 --include-answer advanced 2>$null
    $text = ($output | Out-String).Trim()
    if ($text) {
        try {
            $json = $text | ConvertFrom-Json
            $answer = $json.answer
            if ($null -eq $answer -or $answer -eq $false -or $answer -eq '') {
                Write-Output "Keine Zusammenfassung verfügbar"
            }
            else {
                Write-Output $answer
            }
        }
        catch {
            # jq würde bei ungültigem JSON einen Fehler nach stderr schreiben und nichts ausgeben
            [Console]::Error.WriteLine($_.Exception.Message)
        }
    }
}
else {
    # Fallback zu einfacher Web-Suche
    $query = $Topic -replace ' ', '+'
    $url = "http://localhost:8888/search?q=$query&format=json"
    try {
        $response = Invoke-RestMethod -Uri $url -ErrorAction Stop
        $results = @($response.results) | Select-Object -First 3
        foreach ($result in $results) {
            Write-Output "$($result.title)`n$($result.url)"
        }
    }
    catch {
        Write-Output "SearXNG nicht verfügbar"
    }
}
