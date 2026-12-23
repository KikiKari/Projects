#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "50f404dc7eac7b9d24575cf02afe421f742fe0d1eebd500d478e0dab3ddf0155", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "powershell"}
# viewer.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Generates the viewer.css stylesheet programmatically and writes it to a file.

.DESCRIPTION
    Builds the complete CSS rule tree as nested PowerShell objects, then serialises
    it to valid CSS. This avoids embedding the stylesheet as a single opaque string
    and makes the structure inspectable and extensible.

.PARAMETER OutputPath
    Destination file path. If omitted, writes to ./viewer.css in the current directory.

.EXAMPLE
    ./generate-viewer-css.ps1 -OutputPath "dist/viewer.css"
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = "viewer.css"
)

# -----------------------------------------------------------------------------
# Helper: serialize a rule-set (selector -> property dictionary) to CSS text
# -----------------------------------------------------------------------------
function ConvertTo-Css {
    param (
        [Parameter(ValueFromPipeline = $true)]
        [pscustomobject[]]$Rules
    )

    process {
        foreach ($rule in $Rules) {
            $selector = $rule.Selector
            $props    = $rule.Properties
            $media    = $rule.Media
            $keyframes = $rule.Keyframes

            if ($keyframes) {
                # @keyframes rule
                $frames = $keyframes | ForEach-Object {
                    $frameSelector = $_.Selector
                    $frameProps    = $_.Properties
                    $frameBody = $frameProps.GetEnumerator() | ForEach-Object {
                        "    $_($_.Key): $_($_.Value);"
                    } -join "`n"
                    "$frameSelector {\n$frameBody\n  }"
                } -join "`n"
                $css = "@keyframes $($rule.Name) {\n$frames\n}"
                if ($media) { $css = "@media $media {\n  $($css -replace '^', '  ' -replace '\n', '\n  ')\n}" }
                $css
            }
            elseif ($props) {
                # Regular rule-set
                $body = $props.GetEnumerator() | ForEach-Object {
                    "  $_($_.Key): $_($_.Value);"
                } -join "`n"
                $css = "$selector {\n$body\n}"
                if ($media) { $css = "@media $media {\n  $($css -replace '^', '  ' -replace '\n', '\n  ')\n}" }
                $css
            }
        }
    }
}

# -----------------------------------------------------------------------------
# Build the stylesheet as structured data
# -----------------------------------------------------------------------------
$stylesheet = @(
    # :root variables (dark default)
    [pscustomobject]@{
        Selector   = ':root'
        Properties = @{
            '--bg'           = '#0f1115'
            '--card'         = '#171a21'
            '--line'         = '#262b36'
            '--text'         = '#f2f4f8'
            '--muted'        = '#9aa3b2'
            '--tt'           = '#fe2c55'
            '--ok'           = '#22c55e'
            '--warn'         = '#f59e0b'
            'color-scheme'   = 'dark'
        }
    }

    # Light mode override
    [pscustomobject]@{
        Media      = '(prefers-color-scheme: light)'
        Selector   = ':root'
        Properties = @{
            '--bg'   = '#f6f7f9'
            '--card' = '#fff'
            '--line' = '#e3e6ea'
            '--text' = '#16191d'
            '--muted'= '#6b7280'
        }
    }

    # Universal box-sizing
    [pscustomobject]@{
        Selector   = '*'
        Properties = @{
            'box-sizing' = 'border-box'
        }
    }

    # Body
    [pscustomobject]@{
        Selector   = 'body'
        Properties = @{
            'margin'       = '0'
            'background'   = 'var(--bg)'
            'color'        = 'var(--text)'
            'font'         = '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
        }
    }

    # .wrap
    [pscustomobject]@{
        Selector   = '.wrap'
        Properties = @{
            'max-width' = '1180px'
            'margin'    = '0 auto'
            'padding'   = '16px'
        }
    }

    # header
    [pscustomobject]@{
        Selector   = 'header'
        Properties = @{
            'display'      = 'flex'
            'gap'          = '12px'
            'align-items'  = 'center'
            'flex-wrap'    = 'wrap'
            'margin-bottom'= '12px'
        }
    }

    # h1
    [pscustomobject]@{
        Selector   = 'h1'
        Properties = @{
            'font-size'   = '17px'
            'margin'      = '0'
            'font-weight' = '650'
        }
    }

    # .badge
    [pscustomobject]@{
        Selector   = '.badge'
        Properties = @{
            'display'       = 'inline-flex'
            'align-items'   = 'center'
            'gap'           = '6px'
            'font-size'     = '11.5px'
            'font-weight'   = '700'
            'padding'       = '3px 10px'
            'border-radius' = '99px'
            'background'    = '#2a2f3a'
            'color'         = 'var(--muted)'
        }
    }

    # .badge.live
    [pscustomobject]@{
        Selector   = '.badge.live'
        Properties = @{
            'background' = 'var(--tt)'
            'color'      = '#fff'
        }
    }

    # .badge .dot
    [pscustomobject]@{
        Selector   = '.badge .dot'
        Properties = @{
            'width'        = '6px'
            'height'       = '6px'
            'border-radius'= '50%'
            'background'   = 'currentColor'
        }
    }

    # .badge.live .dot
    [pscustomobject]@{
        Selector   = '.badge.live .dot'
        Properties = @{
            'animation' = 'pulse 1.6s infinite'
        }
    }

    # @keyframes pulse
    [pscustomobject]@{
        Name      = 'pulse'
        Keyframes = @(
            [pscustomobject]@{ Selector = '0%, 100%'; Properties = @{ 'opacity' = '1' } }
            [pscustomobject]@{ Selector = '50%';      Properties = @{ 'opacity' = '.25' } }
        )
    }

    # input, select, button (shared)
    [pscustomobject]@{
        Selector   = 'input, select, button'
        Properties = @{
            'font'          = 'inherit'
            'border-radius' = '8px'
            'border'        = '1px solid var(--line)'
            'background'    = 'var(--card)'
            'color'         = 'var(--text)'
            'padding'       = '9px 12px'
        }
    }

    # input
    [pscustomobject]@{
        Selector   = 'input'
        Properties = @{
            'min-width' = '220px'
        }
    }

    # button
    [pscustomobject]@{
        Selector   = 'button'
        Properties = @{
            'cursor'      = 'pointer'
            'font-weight' = '600'
        }
    }

    # button.primary
    [pscustomobject]@{
        Selector   = 'button.primary'
        Properties = @{
            'background'   = 'var(--tt)'
            'border-color' = 'var(--tt)'
            'color'        = '#fff'
        }
    }

    # .row
    [pscustomobject]@{
        Selector   = '.row'
        Properties = @{
            'display'       = 'flex'
            'gap'           = '8px'
            'flex-wrap'     = 'wrap'
            'align-items'   = 'center'
            'margin-bottom' = '10px'
        }
    }

    # .grid
    [pscustomobject]@{
        Selector   = '.grid'
        Properties = @{
            'display'              = 'grid'
            'grid-template-columns'= 'minmax(0, 2fr) minmax(280px, 1fr)'
            'gap'                  = '14px'
        }
    }

    # .grid responsive
    [pscustomobject]@{
        Media      = '(max-width: 900px)'
        Selector   = '.grid'
        Properties = @{
            'grid-template-columns' = '1fr'
        }
    }

    # .card
    [pscustomobject]@{
        Selector   = '.card'
        Properties = @{
            'background'     = 'var(--card)'
            'border'         = '1px solid var(--line)'
            'border-radius'  = '12px'
            'padding'        = '14px'
        }
    }

    # .player
    [pscustomobject]@{
        Selector   = '.player'
        Properties = @{
            'position'     = 'relative'
            'width'        = '100%'
            'aspect-ratio' = '9/16'
            'max-height'   = '80vh'
            'background'   = '#000'
            'border-radius'= '12px'
            'overflow'     = 'hidden'
            'border'       = '1px solid var(--line)'
        }
    }

    # .player iframe
    [pscustomobject]@{
        Selector   = '.player iframe'
        Properties = @{
            'position' = 'absolute'
            'inset'    = '0'
            'width'    = '100%'
            'height'   = '100%'
            'border'   = '0'
        }
    }

    # .ph
    [pscustomobject]@{
        Selector   = '.ph'
        Properties = @{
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
        }
    }

    # h2
    [pscustomobject]@{
        Selector   = 'h2'
        Properties = @{
            'font-size'      = '11.5px'
            'text-transform' = 'uppercase'
            'letter-spacing' = '.05em'
            'color'          = 'var(--muted)'
            'margin'         = '0 0 8px'
            'font-weight'    = '650'
        }
    }

    # .meta
    [pscustomobject]@{
        Selector   = '.meta'
        Properties = @{
            'color'     = 'var(--muted)'
            'font-size' = '13px'
        }
    }

    # .strong
    [pscustomobject]@{
        Selector   = '.strong'
        Properties = @{
            'color'       = 'var(--text)'
            'font-weight' = '600'
        }
    }

    # .stream
    [pscustomobject]@{
        Selector   = '.stream'
        Properties = @{
            'display'      = 'flex'
            'gap'          = '10px'
            'padding'      = '6px 0'
            'border-bottom'= '1px solid var(--line)'
            'font-size'    = '13px'
        }
    }

    # .stream:last-child
    [pscustomobject]@{
        Selector   = '.stream:last-child'
        Properties = @{
            'border-bottom' = '0'
        }
    }

    # .stream .when
    [pscustomobject]@{
        Selector   = '.stream .when'
        Properties = @{
            'color'               = 'var(--muted)'
            'white-space'         = 'nowrap'
            'font-variant-numeric'= 'tabular-nums'
        }
    }

    # .stream .t
    [pscustomobject]@{
        Selector   = '.stream .t'
        Properties = @{
            'flex'           = '1'
            'min-width'      = '0'
            'overflow'       = 'hidden'
            'text-overflow'  = 'ellipsis'
            'white-space'    = 'nowrap'
        }
    }

    # .stream.now
    [pscustomobject]@{
        Selector   = '.stream.now'
        Properties = @{
            'color'       = 'var(--tt)'
            'font-weight' = '650'
        }
    }

    # .hint
    [pscustomobject]@{
        Selector   = '.hint'
        Properties = @{
            'font-size' = '12.5px'
            'color'     = 'var(--muted)'
            'line-height'= '1.45'
            'margin-top' = '10px'
        }
    }

    # a
    [pscustomobject]@{
        Selector   = 'a'
        Properties = @{
            'color' = 'var(--tt)'
        }
    }

    # a:hover
    [pscustomobject]@{
        Selector   = 'a:hover'
        Properties = @{
            'text-decoration' = 'underline'
        }
    }

    # code
    [pscustomobject]@{
        Selector   = 'code'
        Properties = @{
            'background'     = 'rgba(127, 127, 127, .15)'
            'padding'        = '1px 5px'
            'border-radius'  = '4px'
            'font-size'      = '12.5px'
            'font-family'    = 'ui-monospace, SFMono-Regular, Menlo, monospace'
        }
    }
)

# -----------------------------------------------------------------------------
# Serialise and write
# -----------------------------------------------------------------------------
$cssOutput = $stylesheet | ConvertTo-Css | Out-String
# Ensure trailing newline
$cssOutput = $cssOutput.TrimEnd("`r`n") + "`n"

# Write with UTF-8 (no BOM)
[System.IO.File]::WriteAllText($OutputPath, $cssOutput, [System.Text.UTF8Encoding]::new($false))

Write-Host "Generated $OutputPath" -ForegroundColor Green
