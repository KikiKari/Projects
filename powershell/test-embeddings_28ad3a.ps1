#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "1af2dd12240c2ff4b92e77e275eae28adcabb8b294b0c4e8cf16c8253db9f3d3", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "powershell"}
# test-embeddings.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

if (-not $env:PERPLEXITY_API_KEY) {
    throw "PERPLEXITY_API_KEY is required"
}

$out = if ($env:TMPDIR) { "$env:TMPDIR/perplexity-embeddings-test.json" } else { "/tmp/perplexity-embeddings-test.json" }

$payload = @{
    input = @(
        "Scientists explore the universe driven by curiosity."
        "Curiosity compels us to seek explanations, not just observations."
        "Historical discoveries began with curious questions."
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response."
        "Philosophy examines the nature of curiosity."
    )
    model = "pplx-embed-v1-4b"
} | ConvertTo-Json

$response = Invoke-WebRequest -Uri "https://api.perplexity.ai/v1/embeddings" `
    -Method POST `
    -Headers @{
        "Authorization" = "Bearer $env:PERPLEXITY_API_KEY"
        "Content-Type" = "application/json"
    } `
    -Body $payload `
    -OutFile $out `
    -PassThru

Write-Output "embeddings_http=$($response.StatusCode)"

$result = Get-Content $out | ConvertFrom-Json
$output = @{
    keys = $result.PSObject.Properties.Name
    model = if ($result.model) { $result.model } else { $null }
    item_count = if ($result.data) { $result.data.Count } else { 0 }
    first_dim = if ($result.data -and $result.data[0].embedding) { $result.data[0].embedding.Count } else { 0 }
    error = if ($result.error) { $result.error } else { $null }
}
$output | ConvertTo-Json
