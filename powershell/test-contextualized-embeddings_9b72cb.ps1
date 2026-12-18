#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "4b11dccfabb9cbae76dcdba68141c9f0953b4cdaa4fe2ed776145213ad7579b0", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "powershell"}
# test-contextualized-embeddings.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

if ([string]::IsNullOrEmpty($env:PERPLEXITY_API_KEY)) {
    Write-Error 'PERPLEXITY_API_KEY is required'
    exit 1
}

$tmpDir = if ($env:TMPDIR) { $env:TMPDIR } else { '/tmp' }
$out = Join-Path $tmpDir 'perplexity-contextualized-embeddings-test.json'

$payloadObject = [ordered]@{
    input = (,@(
        'OpenClaw can route web search through Perplexity.',
        'The Perplexity MCP server exposes search and reasoning tools.',
        'Contextualized embeddings improve document chunk retrieval.'
    ))
    model = 'pplx-embed-context-v1-4b'
}
$payload = $payloadObject | ConvertTo-Json -Compress -Depth 10

$headers = @{
    Authorization = "Bearer $($env:PERPLEXITY_API_KEY)"
}

$response = Invoke-WebRequest `
    -Uri 'https://api.perplexity.ai/v1/contextualizedembeddings' `
    -Method Post `
    -Headers $headers `
    -ContentType 'application/json' `
    -Body $payload `
    -SkipHttpErrorCheck

$code = [int]$response.StatusCode

if ($response.Content -is [byte[]]) {
    [System.IO.File]::WriteAllBytes($out, $response.Content)
} else {
    [System.IO.File]::WriteAllText($out, [string]$response.Content)
}

Write-Output "contextualized_embeddings_http=$code"

$json = Get-Content -Raw -LiteralPath $out | ConvertFrom-Json -AsHashtable

if ($json -is [System.Collections.IDictionary]) {
    $keys = @($json.Keys | Sort-Object -CaseSensitive)
} elseif ($json -is [System.Collections.IEnumerable] -and $json -isnot [string]) {
    $count = @($json).Count
    $keys = if ($count -gt 0) { @(0..($count - 1)) } else { @() }
} else {
    $keys = @()
}

$model = $null
if ($json -is [System.Collections.IDictionary] -and $json.ContainsKey('model')) {
    $model = $json['model']
}

$data = @()
if ($json -is [System.Collections.IDictionary] -and $json.ContainsKey('data') -and $null -ne $json['data']) {
    $data = @($json['data'])
}
$documentCount = $data.Count

$firstChunkCount = 0
if ($documentCount -gt 0) {
    $first = $data[0]
    if ($first -is [System.Collections.IDictionary] -and $first.ContainsKey('data') -and $null -ne $first['data']) {
        $firstChunkCount = @($first['data']).Count
    }
}

$errorValue = $null
if ($json -is [System.Collections.IDictionary] -and $json.ContainsKey('error')) {
    $errorValue = $json['error']
}

$result = [ordered]@{
    keys = $keys
    model = $model
    document_count = $documentCount
    first_chunk_count = $firstChunkCount
    error = $errorValue
}

$result | ConvertTo-Json -Depth 10
