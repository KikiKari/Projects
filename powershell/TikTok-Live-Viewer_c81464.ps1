#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "6c3e7c1cef7747ed580ec1a1a5eca8f1c87f1e891c4ebcdb7dd4207d2a223a3d", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "powershell"}
# TikTok-Live-Viewer.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path
)

function New-CssComment {
    param([Parameter(Mandatory = $true)][string]$Text)

    [pscustomobject]@{
        Kind = 'Comment'
        Text = $Text
    }
}

function New-CssRule {
    param(
        [Parameter(Mandatory = $true)][string]$Selector,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Declarations
    )

    [pscustomobject]@{
        Kind         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    }
}

function New-CssAtRule {
    param(
        [Parameter(Mandatory = $true)][string]$Header,
        [Parameter(Mandatory = $true)][object[]]$Children
    )

    [pscustomobject]@{
        Kind     = 'AtRule'
        Header   = $Header
        Children = $Children
    }
}

function Add-CssNodes {
    param(
        [Parameter(Mandatory = $true)][System.Text.StringBuilder]$Builder,
        [Parameter(Mandatory = $true)][object[]]$Nodes,
        [Parameter(Mandatory = $true)][int]$Level
    )

    $indent = ' ' * ($Level * 2)

    foreach ($node in $Nodes) {
        switch ($node.Kind) {
            'Comment' {
                [void]$Builder.Append($indent)
                [void]$Builder.Append('/* ')
                [void]$Builder.Append($node.Text)
                [void]$Builder.AppendLine(' */')
            }
            'Rule' {
                [void]$Builder.Append($indent)
                [void]$Builder.Append($node.Selector)
                [void]$Builder.AppendLine(' {')

                foreach ($declaration in $node.Declarations.GetEnumerator()) {
                    [void]$Builder.Append($indent)
                    [void]$Builder.Append('  ')
                    [void]$Builder.Append($declaration.Key)
                    [void]$Builder.Append(': ')
                    [void]$Builder.Append($declaration.Value)
                    [void]$Builder.AppendLine(';')
                }

                [void]$Builder.Append($indent)
                [void]$Builder.AppendLine('}')
                [void]$Builder.AppendLine()
            }
            'AtRule' {
                [void]$Builder.Append($indent)
                [void]$Builder.Append($node.Header)
                [void]$Builder.AppendLine(' {')

                Add-CssNodes -Builder $Builder -Nodes $node.Children -Level ($Level + 1)

                [void]$Builder.Append($indent)
                [void]$Builder.AppendLine('}')
                [void]$Builder.AppendLine()
            }
            default {
                throw "Unbekannter CSS-Knotentyp: $($node.Kind)"
            }
        }
    }
}

$document = @(
    (New-CssComment 'abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}')
    (New-CssComment 'TikTok-Live-Viewer.html — portiert nach css')
    (New-CssComment 'Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html')
    (New-CssComment 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py')

    (New-CssRule ':root' ([ordered]@{
        '--bg'          = '#0f1115'
        '--card'        = '#171a21'
        '--line'        = '#262b36'
        '--text'        = '#f2f4f8'
        '--muted'       = '#9aa3b2'
        '--tt'          = '#fe2c55'
        '--ok'          = '#22c55e'
        '--warn'        = '#f59e0b'
        'color-scheme'  = 'dark'
    }))

    (New-CssAtRule -Header '@media (prefers-color-scheme: light)' -Children @(
        (New-CssRule ':root' ([ordered]@{
            '--bg'    = '#f6f7f9'
            '--card'  = '#fff'
            '--line'  = '#e3e6ea'
            '--text'  = '#16191d'
            '--muted' = '#6b7280'
        }))
    ))

    (New-CssRule '*' ([ordered]@{
        'box-sizing' = 'border-box'
    }))

    (New-CssRule 'body' ([ordered]@{
        'margin'     = '0'
        'background' = 'var(--bg)'
        'color'      = 'var(--text)'
        'font'       = '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
    }))

    (New-CssRule '.wrap' ([ordered]@{
        'max-width' = '1180px'
        'margin'    = '0 auto'
        'padding'   = '16px'
    }))

    (New-CssRule 'header' ([ordered]@{
        'display'       = 'flex'
        'gap'           = '12px'
        'align-items'   = 'center'
        'flex-wrap'     = 'wrap'
        'margin-bottom' = '12px'
    }))

    (New-CssRule 'h1' ([ordered]@{
        'font-size'   = '17px'
        'margin'      = '0'
        'font-weight' = '650'
    }))

    (New-CssRule '.badge' ([ordered]@{
        'display'       = 'inline-flex'
        'align-items'   = 'center'
        'gap'           = '6px'
        'font-size'     = '11.5px'
        'font-weight'   = '700'
        'padding'       = '3px 10px'
        'border-radius' = '99px'
        'background'    = '#2a2f3a'
        'color'         = 'var(--muted)'
    }))

    (New-CssRule '.badge.live' ([ordered]@{
        'background' = 'var(--tt)'
        'color'      = '#fff'
    }))

    (New-CssRule '.badge .dot' ([ordered]@{
        'width'         = '6px'
        'height'        = '6px'
        'border-radius' = '50%'
        'background'    = 'currentColor'
    }))

    (New-CssRule '.badge.live .dot' ([ordered]@{
        'animation' = 'pulse 1.6s infinite'
    }))

    (New-CssAtRule -Header '@keyframes pulse' -Children @(
        (New-CssRule '0%, 100%' ([ordered]@{
            'opacity' = '1'
        }))
        (New-CssRule '50%' ([ordered]@{
            'opacity' = '.25'
        }))
    ))

    (New-CssRule 'input, select, button' ([ordered]@{
        'font'         = 'inherit'
        'border-radius' = '8px'
        'border'       = '1px solid var(--line)'
        'background'   = 'var(--card)'
        'color'        = 'var(--text)'
        'padding'      = '9px 12px'
    }))

    (New-CssRule 'input' ([ordered]@{
        'min-width' = '220px'
    }))

    (New-CssRule 'button' ([ordered]@{
        'cursor'      = 'pointer'
        'font-weight' = '600'
    }))

    (New-CssRule 'button.primary' ([ordered]@{
        'background'  = 'var(--tt)'
        'border-color' = 'var(--tt)'
        'color'       = '#fff'
    }))

    (New-CssRule '.row' ([ordered]@{
        'display'       = 'flex'
        'gap'           = '8px'
        'flex-wrap'     = 'wrap'
        'align-items'   = 'center'
        'margin-bottom' = '10px'
    }))

    (New-CssRule '.grid' ([ordered]@{
        'display'               = 'grid'
        'grid-template-columns' = 'minmax(0, 2fr) minmax(280px, 1fr)'
        'gap'                   = '14px'
    }))

    (New-CssAtRule -Header '@media (max-width: 900px)' -Children @(
        (New-CssRule '.grid' ([ordered]@{
            'grid-template-columns' = '1fr'
        }))
    ))

    (New-CssRule '.card' ([ordered]@{
        'background'    = 'var(--card)'
        'border'        = '1px solid var(--line)'
        'border-radius' = '12px'
        'padding'       = '14px'
    }))

    (New-CssRule '.player' ([ordered]@{
        'position'      = 'relative'
        'width'         = '100%'
        'aspect-ratio'  = '9/16'
        'max-height'    = '80vh'
        'background'    = '#000'
        'border-radius' = '12px'
        'overflow'      = 'hidden'
        'border'        = '1px solid var(--line)'
    }))

    (New-CssRule '.player iframe' ([ordered]@{
        'position' = 'absolute'
        'inset'    = '0'
        'width'    = '100%'
        'height'   = '100%'
        'border'   = '0'
    }))

    (New-CssRule '.ph' ([ordered]@{
        'position'        = 'absolute'
        'inset'           = '0'
        'display'         = 'flex'
        'flex-direction'  = 'column'
        'gap'             = '10px'
        'align-items'     = 'center'
        'justify-content' = 'center'
        'color'           = 'var(--muted)'
        'text-align'      = 'center'
        'padding'         = '26px'
    }))

    (New-CssRule 'h2' ([ordered]@{
        'font-size'      = '11.5px'
        'text-transform' = 'uppercase'
        'letter-spacing' = '.05em'
        'color'          = 'var(--muted)'
        'margin'         = '0 0 8px'
        'font-weight'    = '650'
    }))

    (New-CssRule '.meta' ([ordered]@{
        'color'     = 'var(--muted)'
        'font-size' = '13px'
    }))

    (New-CssRule '.strong' ([ordered]@{
        'color'       = 'var(--text)'
        'font-weight' = '600'
    }))

    (New-CssRule '.stream' ([ordered]@{
        'display'       = 'flex'
        'gap'           = '10px'
        'padding'       = '6px 0'
        'border-bottom' = '1px solid var(--line)'
        'font-size'     = '13px'
    }))

    (New-CssRule '.stream:last-child' ([ordered]@{
        'border-bottom' = '0'
    }))

    (New-CssRule '.stream .when' ([ordered]@{
        'color'               = 'var(--muted)'
        'white-space'         = 'nowrap'
        'font-variant-numeric' = 'tabular-nums'
    }))

    (New-CssRule '.stream .t' ([ordered]@{
        'flex'          = '1'
        'min-width'     = '0'
        'overflow'      = 'hidden'
        'text-overflow' = 'ellipsis'
        'white-space'   = 'nowrap'
    }))

    (New-CssRule '.stream.now' ([ordered]@{
        'color'       = 'var(--tt)'
        'font-weight' = '650'
    }))

    (New-CssRule '.hint' ([ordered]@{
        'font-size'   = '12.5px'
        'color'       = 'var(--muted)'
        'line-height' = '1.45'
        'margin-top'  = '10px'
    }))

    (New-CssRule 'a' ([ordered]@{
        'color' = 'var(--tt)'
    }))

    (New-CssRule 'a:hover' ([ordered]@{
        'text-decoration' = 'underline'
    }))

    (New-CssRule 'code' ([ordered]@{
        'background'    = 'rgba(127, 127, 127, .15)'
        'padding'       = '1px 5px'
        'border-radius' = '4px'
        'font-size'     = '12.5px'
        'font-family'   = 'ui-monospace, SFMono-Regular, Menlo, monospace'
    }))
)

$builder = [System.Text.StringBuilder]::new()
Add-CssNodes -Builder $builder -Nodes $document -Level 0

$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($Path, $builder.ToString(), $encoding)
