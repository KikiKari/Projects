#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "e5ef69dfa89f66ea69684e7a35b662c412b0ed770651e6a124ad5df3e5d95731", "source_sha256": "4d47a2dee2a884731c53d4e0d23b075e81b4441f29a9fd98ea5349c607a44d0d", "target_language": "powershell"}
# styles.css — portiert nach powershell
# Quelle: css, Projects@TikTok-Live-Companion:site/src/styles.css
# auch in: Projects@TikTok-Live-Companion-Android:site/src/styles.css
# auch in: Projects@TikTok-Live-Companion-iOS:site/src/styles.css
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/src/styles.css
# auch in: 1 weiteren Fundstellen
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Erzeugt das Stylesheet "styles.css" und schreibt es in die angegebene Datei.

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = 'styles.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function New-CssRule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Declarations,
        [int]$Indent = 0,
        [switch]$Compact
    )

    $pad = ' ' * (2 * $Indent)

    if ($Compact) {
        $pairs = foreach ($key in $Declarations.Keys) {
            '{0}: {1};' -f $key, $Declarations[$key]
        }
        return $pad + $Selector + ' { ' + ($pairs -join ' ') + ' }'
    }

    $inner = ' ' * (2 * ($Indent + 1))
    $lines = foreach ($key in $Declarations.Keys) {
        $inner + $key + ': ' + $Declarations[$key] + ';'
    }
    return $pad + $Selector + " {`n" + ($lines -join "`n") + "`n" + $pad + '}'
}

function New-CssAtRule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Header,
        [Parameter(Mandatory)][string[]]$Children,
        [int]$Indent = 0
    )

    $pad = ' ' * (2 * $Indent)
    return $pad + $Header + " {`n" + ($Children -join "`n") + "`n" + $pad + '}'
}

$blocks = [System.Collections.Generic.List[string]]::new()

# --- Wurzelvariablen und Grundlagen -----------------------------------------
$blocks.Add((New-CssRule -Selector ':root' -Declarations ([ordered]@{
    'font-family'      = 'Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
    'color'            = '#16233d'
    'background'       = '#fffdf9'
    'font-synthesis'   = 'none'
    'text-rendering'   = 'optimizeLegibility'
    '--ink'            = '#16233d'
    '--muted'          = '#60708b'
    '--paper'          = '#fffdf9'
    '--panel'          = '#ffffff'
    '--wash'           = '#eefaff'
    '--line'           = '#d9e2ec'
    '--coral'          = '#f15a58'
    '--coral-dark'     = '#c84245'
    '--cyan'           = '#10b6d4'
    '--cyan-dark'      = '#087e99'
    '--navy'           = '#14223c'
    '--shadow'         = '0 22px 55px rgba(23, 54, 83, .14)'
})))

$blocks.Add((New-CssRule -Compact -Selector '*' -Declarations ([ordered]@{
    'box-sizing' = 'border-box'
})))

$blocks.Add((New-CssRule -Compact -Selector 'html' -Declarations ([ordered]@{
    'scroll-behavior' = 'smooth'
    'max-width'       = '100%'
    'overflow-x'      = 'hidden'
})))

$blocks.Add((New-CssRule -Compact -Selector 'body' -Declarations ([ordered]@{
    'margin'      = '0'
    'min-width'   = '320px'
    'min-height'  = '100vh'
    'max-width'   = '100%'
    'overflow-x'  = 'hidden'
    'background'  = 'var(--paper)'
})))

$blocks.Add((New-CssRule -Compact -Selector 'a' -Declarations ([ordered]@{
    'color' = 'inherit'
})))

$blocks.Add((New-CssRule -Compact -Selector 'button, input' -Declarations ([ordered]@{
    'font' = 'inherit'
})))

$blocks.Add((New-CssRule -Compact -Selector 'button, a' -Declarations ([ordered]@{
    '-webkit-tap-highlight-color' = 'transparent'
})))

$blocks.Add
