#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ee571c951e3a75fcef8024798ee96f82aa2e6dfdb7b3f7278f931246f59424d5", "source_sha256": "470ecd5aad55c517d9e61935d3422a32740607ef531514fee63990c26ee64839", "target_language": "powershell"}
# kontaktbogen.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/kontaktbogen.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

<#
    kontaktbogen.css — Erzeuger
    Quelle: html, Onboarding@main:development/contactsheets/v1/kontaktbogen.html
    Erzeugt das Stylesheet Regel fuer Regel und schreibt es in eine Datei.
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = 'kontaktbogen.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Baut eine einzelne CSS-Regel: Selektor, Deklarationen, schliessende Klammer.
function New-CssRule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Declarations
    )

    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append($Selector).Append(' {').Append("`n")
    foreach ($property in $Declarations.Keys) {
        [void]$sb.Append('  ')
        [void]$sb.Append($property)
        [void]$sb.Append(': ')
        [void]$sb.Append($Declarations[$property])
        [void]$sb.Append(';')
        [void]$sb.Append("`n")
    }
    [void]$sb.Append('}')
    return $sb.ToString()
}

# Baut einen CSS-Kommentarblock aus mehreren Zeilen.
function New-CssComment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$Lines
    )

    return (($Lines | ForEach-Object { "/* $_ */" }) -join "`n")
}

# --- Kopfkommentar ---------------------------------------------------------

$headerLines = @(
    'abstraction-provenance: {"artifact_sha256": "450641e159859fa2b6c4bef0c3cf3d2fc42700f880b018b48996ee2e02d23ab2", "source_sha256": "ca574d779b67b58a38559123215e116d8c6e2ef4c122350bb69958e8a6423187", "target_language": "css"}'
    'kontaktbogen.html — portiert nach css'
    'Quelle: html, Onboarding@main:development/contactsheets/v1/kontaktbogen.html'
    'Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py'
)

# --- Regeln ----------------------------------------------------------------

$blocks = [System.Collections.Generic.List[string]]::new()

$blocks.Add((New-CssRule -Selector ':root' -Declarations ([ordered]@{
    '--bg'       = '#FAF8F4'
    '--ink'      = '#1B1A17'
    '--muted'    = '#6E6A61'
    '--line'     = '#E5E1D8'
    '--accent'   = '#A8542F'
    '--accent-2' = '#2E7D7B'
    '--surface'  = '#fff'
})))

$blocks.Add((New-CssRule -Selector '*' -Declarations ([ordered]@{
    'box-sizing' = 'border-box'
})))

$blocks.Add((New-CssRule -Selector 'body' -Declarations ([ordered]@{
    'margin'      = '0'
    'font-family' = "'Hanken Grotesk', system-ui, sans-serif"
    'background'  = 'var(--bg)'
    'color'       = 'var(--ink)'
    'line-height' = '1.5'
})))

$blocks.Add((New-CssRule -Selector 'header' -Declarations ([ordered]@{
    'padding'       = '2.5rem 2rem 1rem'
    'border-bottom' = '1px solid var(--line)'
    'background'    = 'var(--surface)'
    'position'      = 'sticky'
    'top'           = '0'
    'z-index'       = '10'
})))

$blocks.Add((New-CssRule -Selector 'header h1' -Declarations ([ordered]@{
    'margin'      = '0 0 .5rem'
    'font-family' = "'Newsreader', Georgia, serif"
    'font-weight' = '400'
    'font-size'   = '2.25rem'
})))

$blocks.Add((New-CssRule -Selector 'header p' -Declarations ([ordered]@{
    'margin'     = '.25rem 0'
    'color'      = 'var(--muted)'
    'max-width'  = '80ch'
})))

$blocks.Add((New-CssRule -Selector '.legend' -Declarations ([ordered]@{
    'display'    = 'flex'
    'gap'        = '1rem'
    'flex-wrap'  = 'wrap'
    'margin-top' = '.75rem'
    'font-size'  = '.8125rem'
})))

$blocks.Add((New-CssRule -Selector '.pill' -Declarations ([ordered]@{
    'padding'       = '.15rem .6rem'
    'border-radius' = '999px'
    'border'        = '1px solid var(--line)'
    'background'    = '#fff'
})))

$blocks.Add((New-CssRule -Selector '.pill.pflicht' -Declarations ([ordered]@{
    'border-color' = 'var(--accent)'
    'color'        = 'var(--accent)'
    'font-weight'  = '600'
})))

$blocks.Add((New-CssRule -Selector '.pill.auswahl' -Declarations ([ordered]@{
    'border-color' = 'var(--accent-2)'
    'color'        = 'var(--accent-2)'
    'font-weight'  = '600'
})))

$blocks.Add((New-CssRule -Selector 'main' -Declarations ([ordered]@{
    'padding'    = '2rem'
    'max-width'  = '1400px'
    'margin'     = '0 auto'
})))

$blocks.Add((New-CssRule -Selector 'section' -Declarations ([ordered]@{
    'margin' = '2.5rem 0'
})))

$blocks.Add((New-CssRule -Selector 'section h2' -Declarations ([ordered]@{
    'font-family' = "'Newsreader', serif"
    'font-weight' = '400'
    'font-size'   = '1.5rem'
    'margin'      = '0 0 .25rem'
    'display'     = 'flex'
    'align-items' = 'center'
    'gap'         = '.75rem'
})))

$blocks.Add((New-CssRule -Selector 'section .sub' -Declarations ([ordered]@{
    'color'     = 'var(--muted)'
    'font-size' = '.875rem'
    'margin'    = '0 0 1.25rem'
})))

$blocks.Add((New-CssRule -Selector '.grid' -Declarations ([ordered]@{
    'display'               = 'grid'
    'grid-template-columns' = 'repeat(auto-fill, minmax(240px, 1fr))'
    'gap'                   = '1rem'
})))

$blocks.Add((New-CssRule -Selector '.card' -Declarations ([ordered]@{
    'background'    = 'var(--surface)'
    'border'        = '1px solid var(--line)'
    'border-radius' = '10px'
    'overflow'      = 'hidden'
    'display'       = 'flex'
    'flex-direction' = 'column'
})))

$blocks.Add((New-CssRule -Selector '.card .imgwrap' -Declarations ([ordered]@{
    'aspect-ratio'     = '1'
    'background'       = '#f1eee7'
    'display'          = 'flex'
    'align-items'      = 'center'
    'justify-content'  = 'center'
    'overflow'         = 'hidden'
})))

$blocks.Add((New-CssRule -Selector '.card img' -Declarations ([ordered]@{
    'width'       = '100%'
    'height'      = '100%'
    'object-fit'  = 'contain'
    'background'  = '#fff'
})))

$blocks.Add((New-CssRule -Selector '.card .meta' -Declarations ([ordered]@{
    'padding'   = '.6rem .75rem .75rem'
    'font-size' = '.78125rem'
})))

$blocks.Add((New-CssRule -Selector '.card .name' -Declarations ([ordered]@{
    'font-family'   = "'JetBrains Mono', monospace"
    'font-size'     = '.6875rem'
    'color'         = 'var(--muted)'
    'word-break'    = 'break-all'
    'line-height'   = '1.3'
    'margin-bottom' = '.35rem'
})))

$blocks.Add((New-CssRule -Selector '.card .dims' -Declarations ([ordered]@{
    'color'         = 'var(--muted)'
    'font-size'     = '.6875rem'
    'margin-bottom' = '.35rem'
})))

$blocks.Add((New-CssRule -Selector '.card .prompt' -Declarations ([ordered]@{
    'color'       = 'var(--ink)'
    'font-size'   = '.75rem'
    'line-height' = '1.35'
    'font-style'  = 'italic'
    'border-top'  = '1px solid var(--line)'
    'padding-top' = '.4rem'
    'margin-top'  = '.35rem'
    'max-height'  = '5.5em'
    'overflow'    = 'hidden'
})))

$blocks.Add((New-CssRule -Selector '.tag' -Declarations ([ordered]@{
    'display'       = 'inline-block'
    'padding'       = '.1rem .45rem'
    'border-radius' = '999px'
    'font-size'     = '.6875rem'
    'background'    = '#F1EEE7'
    'color'         = 'var(--muted)'
    'margin-right'  = '.25rem'
})))

$blocks.Add((New-CssRule -Selector '.tag.p' -Declarations ([ordered]@{
    'background' = '#F1E5DD'
    'color'      = 'var(--accent)'
})))

$blocks.Add((New-CssRule -Selector '.tag.a' -Declarations ([ordered]@{
    'background' = '#DEEDEC'
    'color'      = 'var(--accent-2)'
})))

# --- Dokument zusammensetzen ----------------------------------------------

$document = (New-CssComment -Lines $headerLines) + "`n`n" + ($blocks -join "`n`n") + "`n"

# --- Ausgabe ---------------------------------------------------------------

$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$parent = Split-Path -Parent $target
if ($parent -and -not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

Set-Content -LiteralPath $target -Value $document -Encoding utf8NoBOM -NoNewline
Write-Verbose "Stylesheet geschrieben nach: $target"
