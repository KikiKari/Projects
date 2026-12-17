#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "49544ddcfb1ddd29fe6a4f9a06b25196869797ef1a636d6ef73f211f5cde900c", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "powershell"}
# index.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

<#
    index.css — Erzeuger (portiert von CSS nach PowerShell 7)

    Baut das Stylesheet aus einer nachvollziehbaren Knotenstruktur auf
    (Kommentare, Regeln, Media-Query) und schreibt es in eine Datei.
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0, HelpMessage = 'Zieldatei fuer das erzeugte Stylesheet')]
    [string]$Path = 'index.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Knoten-Fabriken -------------------------------------------------------

function New-CommentNode {
    param([Parameter(Mandatory)][string]$Text)
    [pscustomobject]@{ Type = 'Comment'; Text = $Text }
}

function New-RuleNode {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Declarations
    )
    [pscustomobject]@{ Type = 'Rule'; Selector = $Selector; Declarations = $Declarations }
}

function New-MediaNode {
    param(
        [Parameter(Mandatory)][string]$Query,
        [Parameter(Mandatory)][object[]]$Children
    )
    [pscustomobject]@{ Type = 'Media'; Query = $Query; Children = $Children }
}

# --- Rendern ---------------------------------------------------------------

function Get-NodeLines {
    param(
        [Parameter(Mandatory)][object]$Node,
        [int]$Indent = 0
    )

    $pad = ' ' * $Indent

    switch ($Node.Type) {
        'Comment' {
            return @("$pad/* $($Node.Text) */")
        }
        'Rule' {
            $lines = @("$pad$($Node.Selector) {")
            foreach ($key in $Node.Declarations.Keys) {
                $lines += "$pad  $($key): $($Node.Declarations[$key]);"
            }
            $lines += "$pad}"
            return $lines
        }
        'Media' {
            $inner = @()
            for ($i = 0; $i -lt $Node.Children.Count; $i++) {
                if ($i -gt 0) { $inner += '' }
                $inner += Get-NodeLines -Node $Node.Children[$i] -Indent ($Indent + 2)
            }
            $lines = @("$pad$($Node.Query) {")
            $lines += $inner
            $lines += "$pad}"
            return $lines
        }
        default {
            throw "Unbekannter Knotentyp: $($Node.Type)"
        }
    }
}

# --- Dokumentstruktur ------------------------------------------------------

$hoverSelector = @(
    '.document h1:hover .headerlink,'
    '.document h2:hover .headerlink,'
    '.document h3:hover .headerlink'
) -join "`n"

$nodes = @(
    New-CommentNode 'abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}'
    New-CommentNode 'index.html — portiert nach css'
    New-CommentNode 'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html'
    New-CommentNode 'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html'
    New-CommentNode 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'

    # Allgemeine Stilrichtlinien
    New-CommentNode 'Allgemeine Stilrichtlinien'
    New-RuleNode 'body' ([ordered]@{
        'font-family'      = 'Arial, sans-serif'
        'margin'           = '0'
        'padding'          = '0'
        'background-color' = '#f8f8f8'
        'color'            = '#333'
    })

    # Header-Bereich
    New-CommentNode 'Header-Bereich'
    New-RuleNode '.header-wrapper' ([ordered]@{
        'background-color' = '#333'
        'color'            = 'white'
        'padding'          = '10px 20px'
        'box-shadow'       = '0 2px 4px rgba(0,0,0,0.1)'
    })
    New-RuleNode '.header' ([ordered]@{
        'display'         = 'flex'
        'justify-content' = 'space-between'
        'align-items'     = 'center'
        'max-width'       = '1200px'
        'margin'          = '0 auto'
    })
    New-RuleNode '.headertitle a' ([ordered]@{
        'color'           = 'white'
        'text-decoration' = 'none'
        'font-size'       = '1.5em'
        'font-weight'     = 'bold'
    })
    New-RuleNode '.rel a' ([ordered]@{
        'color'           = 'white'
        'text-decoration' = 'none'
        'padding'         = '5px 10px'
        'border'          = '1px solid #555'
        'border-radius'   = '3px'
        'transition'      = 'background-color 0.3s'
    })
    New-RuleNode '.rel a:hover' ([ordered]@{
        'background-color' = '#555'
    })

    # Hauptinhalt
    New-CommentNode 'Hauptinhalt'
    New-RuleNode '.content-wrapper' ([ordered]@{
        'max-width' = '1200px'
        'margin'    = '20px auto'
        'padding'   = '0 20px'
        'display'   = 'flex'
        'gap'       = '20px'
    })

    # Sidebar
    New-CommentNode 'Sidebar'
    New-RuleNode '.sidebar' ([ordered]@{
        'width'            = '250px'
        'background-color' = '#fff'
        'padding'          = '15px'
        'border-radius'    = '5px'
        'box-shadow'       = '0 1px 3px rgba(0,0,0,0.1)'
        'height'           = 'fit-content'
    })
    New-RuleNode '.sidebar h3' ([ordered]@{
        'margin-top'     = '0'
        'color'          = '#333'
        'border-bottom'  = '1px solid #eee'
        'padding-bottom' = '5px'
    })
    New-RuleNode '.sidebar ul' ([ordered]@{
        'list-style-type' = 'none'
        'padding-left'    = '0'
    })
    New-RuleNode '.sidebar li' ([ordered]@{
        'margin' = '5px 0'
    })
    New-RuleNode '.sidebar a' ([ordered]@{
        'text-decoration' = 'none'
        'color'           = '#0066cc'
    })
    New-RuleNode '.sidebar a:hover' ([ordered]@{
        'text-decoration' = 'underline'
    })
    New-RuleNode '.sidebar .caption' ([ordered]@{
        'font-weight' = 'bold'
        'margin-top'  = '20px'
    })

    # Dokumentenbereich
    New-CommentNode 'Dokumentenbereich'
    New-RuleNode '.document' ([ordered]@{
        'flex'             = '1'
        'background-color' = '#fff'
        'padding'          = '20px'
        'border-radius'    = '5px'
        'box-shadow'       = '0 1px 3px rgba(0,0,0,0.1)'
    })
    New-RuleNode '.document h1, .document h2, .document h3' ([ordered]@{
        'color' = '#333'
    })
    New-RuleNode '.document p' ([ordered]@{
        'line-height' = '1.6'
    })
    New-RuleNode '.document ul' ([ordered]@{
        'line-height' = '1.6'
    })
    New-RuleNode '.document a' ([ordered]@{
        'color'           = '#0066cc'
        'text-decoration' = 'none'
    })
    New-RuleNode '.document a:hover' ([ordered]@{
        'text-decoration' = 'underline'
    })
    New-RuleNode '.document .headerlink' ([ordered]@{
        'visibility' = 'hidden'
        'font-size'  = '0.8em'
        'margin-left' = '5px'
    })
    New-RuleNode $hoverSelector ([ordered]@{
        'visibility' = 'visible'
    })

    # Suchbereich in der Sidebar
    New-CommentNode 'Suchbereich in der Sidebar'
    New-RuleNode '.sidebar .search' ([ordered]@{
        'margin-top' = '20px'
    })
    New-RuleNode '.sidebar .search input[type="text"]' ([ordered]@{
        'width'         = '100%'
        'padding'       = '8px'
        'margin-top'    = '5px'
        'box-sizing'    = 'border-box'
        'border'        = '1px solid #ccc'
        'border-radius' = '3px'
    })
    New-RuleNode '.sidebar .search input[type="submit"]' ([ordered]@{
        'width'            = '100%'
        'padding'          = '8px'
        'margin-top'       = '10px'
        'background-color' = '#0066cc'
        'color'            = 'white'
        'border'           = 'none'
        'border-radius'    = '3px'
        'cursor'           = 'pointer'
    })
    New-RuleNode '.sidebar .search input[type="submit"]:hover' ([ordered]@{
        'background-color' = '#0052a3'
    })

    # Footer-Bereich
    New-CommentNode 'Footer-Bereich'
    New-RuleNode '.footer-wrapper' ([ordered]@{
        'background-color' = '#333'
        'color'            = 'white'
        'padding'          = '20px 0'
        'margin-top'       = '40px'
    })
    New-RuleNode '.footer' ([ordered]@{
        'max-width'       = '1200px'
        'margin'          = '0 auto'
        'padding'         = '0 20px'
        'display'         = 'flex'
        'justify-content' = 'space-between'
        'align-items'     = 'center'
    })
    New-RuleNode '.footer a' ([ordered]@{
        'color'           = 'white'
        'text-decoration' = 'none'
    })
    New-RuleNode '.footer a:hover' ([ordered]@{
        'text-decoration' = 'underline'
    })

    # Responsive Design
    New-CommentNode 'Responsive Design'
    New-MediaNode '@media (max-width: 768px)' @(
        New-RuleNode '.content-wrapper' ([ordered]@{
            'flex-direction' = 'column'
        })
        New-RuleNode '.sidebar' ([ordered]@{
            'width' = '100%'
        })
        New-RuleNode '.header' ([ordered]@{
            'flex-direction' = 'column'
            'text-align'     = 'center'
        })
        New-RuleNode '.rel' ([ordered]@{
            'margin-top' = '10px'
        })
    )
)

# --- Zusammensetzen und schreiben -----------------------------------------

$lines = [System.Collections.Generic.List[string]]::new()
for ($i = 0; $i -lt $nodes.Count; $i++) {
    if ($i -gt 0) { $lines.Add('') }
    $lines.AddRange([string[]](Get-NodeLines -Node $nodes[$i] -Indent 0))
}

$css = ($lines -join "`n") + "`n"

$fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$parent = Split-Path -Parent $fullPath
if ($parent -and -not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

Set-Content -LiteralPath $fullPath -Value $css -Encoding utf8 -NoNewline
