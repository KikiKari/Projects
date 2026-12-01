#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d8ac0cb7aada0394bb329eb735ee82e207b885930180335fce74f2a6008d68be", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "powershell"}
# test-search.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

if (-not $env:PERPLEXITY_API_KEY) {
    Write-Error "PERPLEXITY_API_KEY is required"
    exit 1
}

$query = if ($args.Count -gt 0) { $args[0] } else { "Perplexity API Platform" }
$max_results = if ($env:PERPLEXITY_MAX_RESULTS) { $env:PERPLEXITY_MAX_RESULTS } else { "3" }
$max_tokens_per_page = if ($env:PERPLEXITY_MAX_TOKENS_PER_PAGE) { $env:PERPLEXITY_MAX_TOKENS_PER_PAGE } else { "256" }

$tmpdir = if ($env:TMPDIR) { $env:TMPDIR } else { if ($env:TEMP) { $env:TEMP } else { "/tmp" } }
$out = Join-Path $tmpdir "perplexity-search-test.json"

$body = @{
    query = $query
    max_results = [int]$max_results
    max_tokens_per_page = [int]$max_tokens_per_page
} | ConvertTo-Json

try {
    $response = Invoke-WebRequest -Uri 'https://api.perplexity.ai/search' `
        -Method POST `
        -Headers @{ Authorization = "Bearer $($env:PERPLEXITY_API_KEY)" } `
        -ContentType 'application/json' `
        -Body $body `
        -OutFile $out `
        -PassThru
    
    $code = $response.StatusCode
} catch {
    if ($_.Exception.Response) {
        $code = $_.Exception.Response.StatusCode.value__
    } else {
        $code = "000"
    }
    
    # Write error response to file if available
    if ($_.Exception.Response) {
        $stream = $_.Exception.Response.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $reader.ReadToEnd() | Out-File -FilePath $out -Encoding UTF8
    }
}

Write-Output "search_http=$code"

# Process the JSON output
$result = Get-Content $out -Raw | ConvertFrom-Json

$output = @{
    keys = ($result | Get-Member -MemberType NoteProperty).Name
    result_count = (@($result.results) + @($result.data) | Where-Object { $_ -ne $null }).Count
    first = $null
}

if ($result.results -and $result.results.Count -gt 0) {
    $output.first = $result.results[0]
} elseif ($result.data -and $result.data.Count -gt 0) {
    $output.first = $result.data[0]
}

$output | ConvertTo-Json
