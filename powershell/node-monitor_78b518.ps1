#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "3b54c703dd6624c64a29c12dadb3f3eef96c842b8155e0ed59ec51ce5f466e35", "source_sha256": "78b518f6f68bf0f05a573239d113470b3f5a9440be7cff5f80bc8576462525c3", "target_language": "powershell"}
# node-monitor.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/node-monitor.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

<#
    node-monitor.css — Erzeuger
    Portiert nach PowerShell 7
    Quelle: css, OpenClaw@main:examples/node-monitor.css
    Erzeugt das CSS-Dokument strukturell und schreibt es ueber -Path in eine Datei.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,

    [switch]$PassThru
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Bausteine der CSS-Struktur -------------------------------------------

function New-CssComment {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )
    [pscustomobject]@{
        Kind = 'Comment'
        Text = $Text
    }
}

function New-CssRule {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Selector,

        [Parameter(Mandatory = $true)]
        [System.Collections.Specialized.OrderedDictionary]$Declarations
    )
    [pscustomobject]@{
        Kind         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    }
}

function Format-CssComment {
    param(
        [Parameter(Mandatory = $true)]
        $Comment
    )
    '/* {0} */' -f $Comment.Text
}

function Format-CssRule {
    param(
        [Parameter(Mandatory = $true)]
        $Rule
    )
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append($Rule.Selector).Append(" {`n")
    foreach ($name in $Rule.Declarations.Keys) {
        [void]$sb.Append('  ').Append($name).Append(': ').Append($Rule.Declarations[$name]).Append(";`n")
    }
    [void]$sb.Append('}')
    $sb.ToString()
}

function Format-CssDocument {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Nodes
    )
    $blocks = foreach ($node in $Nodes) {
        switch ($node.Kind) {
            'Comment' { Format-CssComment -Comment $node }
            'Rule'    { Format-CssRule    -Rule    $node }
            default   { throw "Unbekannter Knoten: $($node.Kind)" }
        }
    }
    ($blocks -join "`n`n") + "`n"
}

# --- Dokument aufbauen -----------------------------------------------------

$document = @(
    New-CssComment 'abstraction-provenance: {"artifact_sha256": "37bc702d7c4046193f78406172db9f9b81e5951260071773ee3519d55f802128", "source_sha256": "ed59efd19fa280b88488d50ce98f4213a84c5f833eacd98c7cb448f570c805fe", "target_language": "css"}'
    New-CssComment 'node-monitor.html — portiert nach css'
    New-CssComment 'Quelle: html, OpenClaw@main:examples/node-monitor.html'
    New-CssComment 'Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py'

    New-CssRule -Selector ':root' -Declarations ([ordered]@{
        '--bg'      = '#0d1117'
        '--surface' = '#161b22'
        '--border'  = '#30363d'
        '--text'    = '#e6edf3'
        '--green'   = '#3fb950'
        '--red'     = '#f85149'
        '--accent'  = '#58a6ff'
    })

    New-CssRule -Selector '*' -Declarations ([ordered]@{
        'box-sizing' = 'border-box'
        'margin'     = '0'
        'padding'    = '0'
    })

    New-CssRule -Selector 'body' -Declarations ([ordered]@{
        'background'  = 'var(--bg)'
        'color'       = 'var(--text)'
        'font-family' = '-apple-system, sans-serif'
        'padding'     = '1.5rem'
    })

    New-CssRule -Selector 'h1' -Declarations ([ordered]@{
        'color'         = 'var(--accent)'
        'margin-bottom' = '1rem'
        'font-size'     = '1.2rem'
    })

    New-CssRule -Selector 'canvas' -Declarations ([ordered]@{
        'display'       = 'block'
        'border'        = '1px solid var(--border)'
        'border-radius' = '8px'
        'background'    = 'var(--surface)'
    })

    New-CssRule -Selector '#log' -Declarations ([ordered]@{
        'margin-top'    = '1rem'
        'height'        = '140px'
        'overflow-y'    = 'auto'
        'background'    = 'var(--surface)'
        'border'        = '1px solid var(--border)'
        'border-radius' = '8px'
        'padding'       = '.75rem'
        'font-size'     = '.78rem'
        'font-family'   = 'monospace'
        'color'         = '#8b949e'
    })

    New-CssRule -Selector '#log .err' -Declarations ([ordered]@{
        'color' = 'var(--red)'
    })

    New-CssRule -Selector '#log .ok' -Declarations ([ordered]@{
        'color' = 'var(--green)'
    })
)

$css = Format-CssDocument -Nodes $document

# --- Ausgabe ---------------------------------------------------------------

$targetPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$targetDir  = Split-Path -Parent -Path $targetPath
if ($targetDir -and -not (Test-Path -LiteralPath $targetDir -PathType Container)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}

Set-Content -LiteralPath $targetPath -Value $css -Encoding utf8 -NoNewline

if ($PassThru) {
    Get-Item -LiteralPath $targetPath
}
