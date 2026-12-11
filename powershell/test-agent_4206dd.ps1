#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f97edf23d3533eb97f67f4af3d2cddee0a4a05c2c3016523889d08f363785150", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "powershell"}
# test-agent.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

param(
    [string]$Prompt = 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.'
)

# set -euo pipefail: Fehler beenden das Skript
$ErrorActionPreference = 'Stop'
# curl -s: keine Fortschrittsausgabe
$ProgressPreference = 'SilentlyContinue'

# :? Abbruch, wenn PERPLEXITY_API_KEY nicht gesetzt oder leer ist
if (-not $env:PERPLEXITY_API_KEY) {
    throw 'PERPLEXITY_API_KEY is required'
}

# "${TMPDIR:-/tmp}/perplexity-agent-test.json"
$out = Join-Path ([System.IO.Path]::GetTempPath()) 'perplexity-agent-test.json'

# jq -nc --arg input "$prompt" '{preset:"fast-search",input:$input}'
$payload = [ordered]@{ preset = 'fast-search'; input = $Prompt } | ConvertTo-Json -Compress -Depth 5

# curl: Body nach $out schreiben, HTTP-Status uebernehmen
$code = 0
try {
    $response = Invoke-WebRequest -Uri 'https://api.perplexity.ai/v1/agent' `
        -Method Post `
        -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $($env:PERPLEXITY_API_KEY)" } `
        -Body $payload `
        -OutFile $out `
        -SkipHttpErrorCheck
    $code = [int]$response.StatusCode
} finally {
    if ($null -eq $response) { Remove-Item -LiteralPath $out -ErrorAction SilentlyContinue }
}

Write-Output "agent_http=$code"

# jq: '{keys: keys, id:(.id // null), status:(.status // null),
#        output_count:((.output // []) | length), error:(.error // null)}'
function Get-FieldOrNull {
    # jq-Semantik von "// null": fehlt, null oder false => null
    param($Data, [string]$Name)
    if ($Data -is [System.Collections.IDictionary] -and $Data.Contains($Name)) {
        $value = $Data[$Name]
        if ($null -ne $value -and -not ($value -is [bool] -and -not $value)) {
            return $value
        }
    }
    return $null
}

function Get-OutputCount {
    # jq-Semantik von "(.output // []) | length"
    param($Data)
    $value = Get-FieldOrNull $Data 'output'
    if ($null -eq $value) { return 0 }
    if ($value -is [object[]]) { return $value.Count }
    if ($value -is [string]) { return $value.Length }
    if ($value -is [System.Collections.IDictionary]) { return @($value.Keys).Count }
    if ($value -is [sbyte] -or $value -is [byte] -or $value -is [int16] -or $value -is [uint16] -or
        $value -is [int] -or $value -is [uint32] -or $value -is [long] -or $value -is [uint64] -or
        $value -is [double] -or $value -is [single] -or $value -is [decimal]) {
        return [Math]::Abs([double]$value)
    }
    return @($value).Count
}

$data = Get-Content -LiteralPath $out -Raw | ConvertFrom-Json -AsHashtable

[ordered]@{
    keys         = [string[]](@($data.Keys) | Sort-Object)
    id           = (Get-FieldOrNull $data 'id')
    status       = (Get-FieldOrNull $data 'status')
    output_count = (Get-OutputCount $data)
    error        = (Get-FieldOrNull $data 'error')
} | ConvertTo-Json -Depth 10 | Write-Output
