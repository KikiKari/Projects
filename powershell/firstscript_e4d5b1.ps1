#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "7ee6b20a0a79f54cf3adc3bf308962af00bbba915059bf1529f72cc97b4e7d21", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "powershell"}
# firstscript.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

<#
    firstscript.css — Erzeuger
    Portiert nach PowerShell 7

    Baut das CSS-Dokument aus strukturierten Regeln (Selektor + Deklarationen)
    und schreibt es über den Parameter -Path in eine Datei.
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = 'firstscript.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function New-Declaration {
    param(
        [Parameter(Mandatory)][string]$Property,
        [Parameter(Mandatory)][string]$Value
    )
    [pscustomobject]@{
        Property = $Property
        Value    = $Value
    }
}

function New-Rule {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][object[]]$Declarations
    )
    [pscustomobject]@{
        Selector     = $Selector
        Declarations = $Declarations
    }
}

# Kopfkommentare des Dokuments
$comments = @(
    '/* abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"} */'
    '/* firstscript.html — portiert nach css */'
    '/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html */'
    '/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html */'
    '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */'
)

# Regelwerk des Stylesheets
$rules = @(
    New-Rule 'body' @(
        New-Declaration 'margin' '0'
        New-Declaration 'padding' '0'
        New-Declaration 'font-family' 'sans-serif'
    )
    New-Rule '.header-wrapper' @(
        New-Declaration 'role' 'banner'
    )
    New-Rule '.header' @(
        New-Declaration 'display' 'flex'
        New-Declaration 'justify-content' 'space-between'
        New-Declaration 'align-items' 'center'
        New-Declaration 'padding' '10px'
    )
    New-Rule '.headertitle a' @(
        New-Declaration 'text-decoration' 'none'
        New-Declaration 'color' 'inherit'
    )
    New-Rule '.rel' @(
        New-Declaration 'role' 'navigation'
        New-Declaration 'aria-label' 'related navigation'
    )
    New-Rule '.content-wrapper' @(
        New-Declaration 'display' 'flex'
    )
    New-Rule '.content' @(
        New-Declaration 'display' 'flex'
    )
    New-Rule '.sidebar' @(
        New-Declaration 'width' '250px'
        New-Declaration 'padding' '20px'
    )
    New-Rule '.sidebar h3' @(
        New-Declaration 'margin-top' '1.5em'
    )
    New-Rule '.sidebar ul' @(
        New-Declaration 'list-style-type' 'none'
        New-Declaration 'padding-left' '0'
    )
    New-Rule '.sidebar li' @(
        New-Declaration 'margin-bottom' '5px'
    )
    New-Rule '.sidebar .toctree-l1 a' @(
        New-Declaration 'text-decoration' 'none'
    )
    New-Rule '.sidebar .toctree-l1.current a' @(
        New-Declaration 'font-weight' 'bold'
    )
    New-Rule '.sidebar .caption' @(
        New-Declaration 'role' 'heading'
        New-Declaration 'font-weight' 'bold'
        New-Declaration 'margin-top' '20px'
    )
    New-Rule '.search' @(
        New-Declaration 'margin-top' '10px'
    )
    New-Rule '.search input[type="text"]' @(
        New-Declaration 'width' '100%'
        New-Declaration 'box-sizing' 'border-box'
    )
    New-Rule '.document' @(
        New-Declaration 'flex-grow' '1'
        New-Declaration 'padding' '20px'
    )
    New-Rule '.documentwrapper' @(
        New-Declaration 'display' 'flex'
    )
    New-Rule '.bodywrapper' @(
        New-Declaration 'flex-grow' '1'
    )
    New-Rule '.body' @(
        New-Declaration 'role' 'main'
    )
    New-Rule '.section' @(
        New-Declaration 'margin-bottom' '30px'
    )
    New-Rule '.section h1' @(
        New-Declaration 'border-bottom' '1px solid #ccc'
        New-Declaration 'padding-bottom' '10px'
    )
    New-Rule '.highlight-default' @(
        New-Declaration 'background-color' '#f5f5f5'
        New-Declaration 'padding' '10px'
        New-Declaration 'overflow-x' 'auto'
    )
    New-Rule '.highlight pre' @(
        New-Declaration 'margin' '0'
        New-Declaration 'white-space' 'pre'
    )
    New-Rule '.footer-wrapper' @(
        New-Declaration 'clear' 'both'
    )
    New-Rule '.footer' @(
        New-Declaration 'display' 'flex'
        New-Declaration 'justify-content' 'space-between'
        New-Declaration 'align-items' 'center'
        New-Declaration 'padding' '10px'
        New-Declaration 'border-top' '1px solid #ccc'
    )
    New-Rule '.footer .left' @(
        New-Declaration 'flex' '1'
    )
    New-Rule '.footer .right' @(
        New-Declaration 'flex' '1'
        New-Declaration 'text-align' 'right'
    )
    New-Rule '.clearer' @(
        New-Declaration 'clear' 'both'
    )
)

function ConvertTo-Css {
    param(
        [Parameter(Mandatory)][string[]]$Comments,
        [Parameter(Mandatory)][object[]]$Rules
    )

    $blocks = foreach ($rule in $Rules) {
        $lines = [System.Collections.Generic.List[string]]::new()
        $lines.Add("$($rule.Selector) {")
        foreach ($decl in $rule.Declarations) {
            $lines.Add("  $($decl.Property): $($decl.Value);")
        }
        $lines.Add('}')
        $lines -join "`n"
    }

    $header = $Comments -join "`n"
    $body   = $blocks -join "`n`n"

    return $header + "`n`n" + $body + "`n"
}

$css = ConvertTo-Css -Comments $comments -Rules $rules

Set-Content -LiteralPath $Path -Value $css -Encoding utf8 -NoNewline
Write-Verbose "CSS geschrieben nach '$Path' ($($css.Length) Zeichen)."
