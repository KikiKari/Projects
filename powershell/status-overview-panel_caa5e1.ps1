#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "8a7e34e33ee7aeeeae38c3f884af52735bba18b601620b0af7119e35bec46612", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "powershell"}
# status-overview-panel.css — portiert nach powershell
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

#
# Erzeugt das Stylesheet "status-overview-panel.css".
# Die Regeln werden als Datenstruktur aufgebaut und anschliessend in der
# einzeiligen CSS-Notation des Originals serialisiert.

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = 'status-overview-panel.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Baut eine einzelne CSS-Regel aus Selektor und geordneten Deklarationen.
function New-CssRule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Declarations
    )

    $items = foreach ($name in $Declarations.Keys) {
        [pscustomobject]@{
            Property = [string]$name
            Value    = [string]$Declarations[$name]
        }
    }

    [pscustomobject]@{
        Selector     = $Selector
        Declarations = @($items)
    }
}

# Serialisiert eine Regel zu "selektor { eigenschaft:wert; ... }".
function Format-CssRule {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Rule)

    $body = ($Rule.Declarations | ForEach-Object { '{0}:{1};' -f $_.Property, $_.Value }) -join ' '
    '{0} {{ {1} }}' -f $Rule.Selector, $body
}

# Serialisiert die Regelgruppen; zwischen den Gruppen steht jeweils eine Leerzeile.
function ConvertTo-CssText {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Groups)

    $builder = [System.Text.StringBuilder]::new()

    for ($index = 0; $index -lt $Groups.Count; $index++) {
        if ($index -gt 0) {
            [void]$builder.Append("`n")
        }
        foreach ($rule in $Groups[$index]) {
            [void]$builder.Append((Format-CssRule -Rule $rule))
            [void]$builder.Append("`n")
        }
    }

    $builder.ToString()
}

$groups = @(
    @(
        New-CssRule -Selector '.overview-row' -Declarations ([ordered]@{
            display                 = 'grid'
            'grid-template-columns' = '24px minmax(0,1fr) 11px 22px auto'
            gap                     = '7px'
            'align-items'           = 'center'
            margin                  = '6px 0'
        })
        New-CssRule -Selector '.overview-row input' -Declarations ([ordered]@{
            'min-width' = '0'
            width       = '100%'
        })
        New-CssRule -Selector '.overview-state' -Declarations ([ordered]@{
            width         = '11px'
            height        = '11px'
            'border-radius' = '50%'
            background    = '#888'
        })
        New-CssRule -Selector '.overview-state.online' -Declarations ([ordered]@{
            background   = 'var(--good)'
            'box-shadow' = '0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)'
        })
        New-CssRule -Selector '.overview-state.offline' -Declarations ([ordered]@{
            background   = 'var(--bad)'
            'box-shadow' = '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)'
        })
        New-CssRule -Selector '.overview-state.checking' -Declarations ([ordered]@{
            background = 'var(--warn)'
        })
        New-CssRule -Selector '.overview-state.error' -Declarations ([ordered]@{
            background = '#e6c200'
        })
        New-CssRule -Selector '.overview-count' -Declarations ([ordered]@{
            'font-size'            = '11px'
            'text-align'           = 'center'
            'font-variant-numeric' = 'tabular-nums'
        })
        New-CssRule -Selector '.overview-actions' -Declarations ([ordered]@{
            display                 = 'grid'
            'grid-template-columns' = '44px repeat(2,minmax(0,1fr))'
            gap                     = '6px'
            'align-items'           = 'stretch'
        })
        New-CssRule -Selector '.overview-actions button' -Declarations ([ordered]@{
            'min-width'   = '0'
            padding       = '8px 2px'
            'font-size'   = '11px'
            'white-space' = 'nowrap'
        })
    )
    @(
        New-CssRule -Selector '#overview-rows' -Declarations ([ordered]@{
            display         = 'flex'
            'flex-direction' = 'column'
        })
        New-CssRule -Selector '.monitor-settings > label:not(.option-row)' -Declarations ([ordered]@{
            display = 'block'
            margin  = '12px 0'
        })
        New-CssRule -Selector '.monitor-settings .option-row input' -Declarations ([ordered]@{
            appearance  = 'auto'
            width       = '13px'
            height      = '13px'
            'min-width' = '13px'
            background  = 'none'
        })
        New-CssRule -Selector '.overview-link' -Declarations ([ordered]@{
            padding         = '8px 0'
            'border-bottom' = '1px solid #bbb'
            'overflow-wrap' = 'anywhere'
        })
        New-CssRule -Selector '.overview-link p' -Declarations ([ordered]@{
            margin = '4px 0'
        })
    )
    @(
        New-CssRule -Selector '.overview-row .overview-retry' -Declarations ([ordered]@{
            width               = '24px'
            'min-width'         = '24px'
            height              = '26px'
            'min-height'        = '26px'
            padding             = '0'
            'background-image'  = 'var(--icon-reset)'
            'background-size'   = '20px'
            'background-position' = 'center'
            'background-repeat' = 'no-repeat'
        })
    )
    @(
        New-CssRule -Selector '.top-setting input' -Declarations ([ordered]@{
            appearance          = 'auto'
            '-webkit-appearance' = 'checkbox'
            width               = '13px'
            height              = '13px'
            'min-width'         = '13px'
            background          = 'none'
        })
    )
    @(
        New-CssRule -Selector '.overview-visually-hidden' -Declarations ([ordered]@{
            position      = 'absolute'
            width         = '1px'
            height        = '1px'
            padding       = '0'
            margin        = '-1px'
            overflow      = 'hidden'
            clip          = 'rect(0,0,0,0)'
            'white-space' = 'nowrap'
            border        = '0'
        })
        New-CssRule -Selector '.overview-row[hidden]' -Declarations ([ordered]@{
            display = 'none'
        })
    )
)

$css = ConvertTo-CssText -Groups $groups

$resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$directory = [System.IO.Path]::GetDirectoryName($resolvedPath)
if ($directory -and -not [System.IO.Directory]::Exists($directory)) {
    [void][System.IO.Directory]::CreateDirectory($directory)
}

[System.IO.File]::WriteAllText($resolvedPath, $css, [System.Text.UTF8Encoding]::new($false))
Write-Verbose "Stylesheet geschrieben: $resolvedPath"
