#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "460afa4e5608105f9398699cdd6d0e09a6d884a9ad0ed264f23ad15f3ee69a3b", "source_sha256": "fc2a08fec30e381e2f112d375f3c1136b4730cdaa58967167750a5dc9b65532d", "target_language": "powershell"}
# peak-limiter_4ced2c.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/peak-limiter_4ced2c.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = 'peak-limiter_4ced2c.css'
)

# Kopfkommentare des Dokuments
$headerComments = @(
    '/* abstraction-provenance: {"artifact_sha256": "c86160b4782bbdd4341a998965a2c305098b3c29f36c24b5c96324073afc4800", "source_sha256": "4ced2ca9b27b1be45a4172c7993a0693b54431a3a2703c30cb796b668ff34bc0", "target_language": "css"} */'
    '/* peak-limiter.html — portiert nach css */'
    '/* Quelle: html, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/tests/peak-limiter.html */'
    '/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */'
)

# Regelsatz: Selektor plus geordnete Deklarationen
$rules = @(
    [ordered]@{
        Selector     = 'body'
        Declarations = [ordered]@{
            'font'      = '16px system-ui'
            'max-width' = '1000px'
            'margin'    = '40px auto'
            'padding'   = '20px'
        }
    }
    [ordered]@{
        Selector     = 'pre'
        Declarations = [ordered]@{
            'white-space' = 'pre-wrap'
        }
    }
    [ordered]@{
        Selector     = 'button'
        Declarations = [ordered]@{
            'padding' = '12px'
        }
    }
)

# Dokument zusammensetzen
$sb = [System.Text.StringBuilder]::new()

foreach ($comment in $headerComments) {
    [void]$sb.AppendLine($comment)
}

foreach ($rule in $rules) {
    [void]$sb.AppendLine()
    [void]$sb.AppendLine("$($rule.Selector) {")
    foreach ($property in $rule.Declarations.Keys) {
        [void]$sb.AppendLine("  ${property}: $($rule.Declarations[$property]);")
    }
    [void]$sb.AppendLine('}')
}

$css = $sb.ToString()

# Zielpfad aufloesen und Verzeichnis bei Bedarf anlegen
$fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$directory = [System.IO.Path]::GetDirectoryName($fullPath)
if ($directory -and -not (Test-Path -LiteralPath $directory)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}

Set-Content -LiteralPath $fullPath -Value $css -Encoding utf8 -NoNewline
