#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "2dde1d67b66e6214b3aee92f6c44d6685ea685017f0eabff847e4c77f4eb9025", "source_sha256": "cbb5bc6a6daaf8b0fa22ba63f44d741131d32c58a9faab7d6cda9954587b0052", "target_language": "powershell"}
# index_58ad28.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/index_58ad28.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$OutputPath
)

function New-CssRule {
    param(
        [string]$Selector,
        [System.Collections.IDictionary]$Declarations
    )

    [pscustomobject]@{
        Kind         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    }
}

function New-CssGroup {
    param(
        [string]$AtRule,
        [System.Collections.Generic.List[object]]$Children
    )

    [pscustomobject]@{
        Kind     = 'Group'
        AtRule   = $AtRule
        Children = $Children
    }
}

function New-CssComment {
    param([string]$Text)

    [pscustomobject]@{
        Kind = 'Comment'
        Text = $Text
    }
}

function Add-CssNode {
    param(
        [System.Collections.Generic.List[object]]$Nodes,
        [object]$Node
    )

    [void]$Nodes.Add($Node)
}

function Write-CssNodes {
    param(
        [System.Collections.Generic.List[object]]$Nodes,
        [System.Collections.Generic.List[string]]$Lines,
        [int]$Indent = 0
    )

    $prefix = ' ' * $Indent

    for ($i = 0; $i -lt $Nodes.Count; $i++) {
        if ($i -gt 0) {
            [void]$Lines.Add('')
        }

        $node = $Nodes[$i]

        switch ($node.Kind) {
            'Comment' {
                foreach ($commentLine in ($node.Text -split "`n")) {
                    [void]$Lines.Add("$prefix$commentLine")
                }
            }
            'Rule' {
                $selectorLines = $node.Selector -split "`n"
                foreach ($selectorLine in $selectorLines) {
                    [void]$Lines.Add("$prefix$selectorLine")
                }

                [void]$Lines.Add("$prefix{")
                foreach ($declaration in $node.Declarations.GetEnumerator()) {
                    [void]$Lines.Add("$prefix  $($declaration.Key): $($declaration.Value);")
                }
                [void]$Lines.Add("$prefix}")
            }
            'Group' {
                [void]$Lines.Add("$prefix$($node.AtRule) {")
                Write-CssNodes -Nodes $node.Children -Lines $Lines -Indent ($Indent + 2)
                [void]$Lines.Add("$prefix}")
            }
        }
    }
}

$document = [System.Collections.Generic.List[object]]::new()

Add-CssNode $document (New-CssComment @'
/* abstraction-provenance: {"artifact_sha256": "537643848792cfff80c1482b508d158466cc91ff9b4bb017d27cc984f4a6b58f", "source_sha256": "58ad2830d3e11b79c54044cfe5a82e7e3fd2a9b1ca1f65c546ff6e92e821c6f3", "target_language": "css"} */
/* index.html — portiert nach css */
/* Quelle: html, Projects@Telegram-Monitor:public/index.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */
'@.TrimEnd())

Add-CssNode $document (New-CssRule ':root' ([ordered]@{
    '--bg'         = '#ffffff'
    '--soft'       = '#f6f7f9'
    '--line'       = '#e3e6ea'
    '--text'       = '#16191d'
    '--muted'      = '#5f6773'
    '--tg'         = '#2481cc'
    '--tg-soft'    = '#e8f2fb'
    '--tt'         = '#fe2c55'
    '--ok'         = '#15803d'
    '--ok-soft'    = '#e7f6ec'
    '--warn'       = '#b45309'
    '--warn-soft'  = '#fdf3e3'
    'color-scheme' = 'light'
}))

$darkRules = [System.Collections.Generic.List[object]]::new()
Add-CssNode $darkRules (New-CssRule ':root' ([ordered]@{
    '--bg'         = '#0f1115'
    '--soft'       = '#171a21'
    '--line'       = '#262b36'
    '--text'       = '#f2f4f8'
    '--muted'      = '#9aa3b2'
    '--tg-soft'    = '#132a3d'
    '--ok-soft'    = '#12261a'
    '--warn-soft'  = '#2c2110'
    'color-scheme' = 'dark'
}))
Add-CssNode $document (New-CssGroup '@media (prefers-color-scheme: dark)' $darkRules)

Add-CssNode $document (New-CssRule '*' ([ordered]@{
    'box-sizing' = 'border-box'
}))

Add-CssNode $document (New-CssRule 'body' ([ordered]@{
    'margin'     = '0'
    'background' = 'var(--bg)'
    'color'      = 'var(--text)'
    'font'       = '16px/1.6 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
}))

Add-CssNode $document (New-CssRule '.wrap' ([ordered]@{
    'max-width' = '820px'
    'margin'    = '0 auto'
    'padding'   = '0 20px 72px'
}))

Add-CssNode $document (New-CssRule 'header' ([ordered]@{
    'padding'       = '64px 0 40px'
    'border-bottom' = '1px solid var(--line)'
    'margin-bottom' = '8px'
}))

Add-CssNode $document (New-CssRule 'h1' ([ordered]@{
    'font-size'      = '34px'
    'line-height'    = '1.2'
    'margin'         = '0 0 12px'
    'letter-spacing' = '-0.02em'
}))

Add-CssNode $document (New-CssRule '.lede' ([ordered]@{
    'font-size'   = '18px'
    'color'       = 'var(--muted)'
    'margin'      = '0 0 22px'
    'max-width'   = '60ch'
}))

Add-CssNode $document (New-CssRule 'h2' ([ordered]@{
    'font-size'      = '13px'
    'margin'         = '44px 0 14px'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.06em'
    'color'          = 'var(--muted)'
    'font-weight'    = '650'
}))

Add-CssNode $document (New-CssRule 'h3' ([ordered]@{
    'font-size' = '17px'
    'margin'    = '26px 0 6px'
}))

Add-CssNode $document (New-CssRule 'p' ([ordered]@{
    'margin'    = '0 0 14px'
    'max-width' = '68ch'
}))

Add-CssNode $document (New-CssRule '.badges' ([ordered]@{
    'display'      = 'flex'
    'gap'          = '7px'
    'flex-wrap'    = 'wrap'
    'margin-bottom' = '22px'
}))

Add-CssNode $document (New-CssRule '.badge' ([ordered]@{
    'font-size'     = '12px'
    'font-weight'   = '650'
    'padding'       = '4px 11px'
    'border-radius' = '99px'
    'background'    = 'var(--soft)'
    'color'         = 'var(--muted)'
    'border'        = '1px solid var(--line)'
}))

Add-CssNode $document (New-CssRule '.badge.on' ([ordered]@{
    'background'  = 'var(--ok-soft)'
    'color'       = 'var(--ok)'
    'border-color' = 'transparent'
}))

Add-CssNode $document (New-CssRule '.cta' ([ordered]@{
    'display'   = 'flex'
    'gap'       = '10px'
    'flex-wrap' = 'wrap'
}))

Add-CssNode $document (New-CssRule '.btn' ([ordered]@{
    'display'         = 'inline-block'
    'font-weight'     = '650'
    'font-size'       = '15px'
    'padding'         = '11px 20px'
    'border-radius'   = '9px'
    'text-decoration' = 'none'
    'border'          = '1px solid var(--line)'
    'background'      = 'var(--bg)'
    'color'           = 'var(--text)'
}))

Add-CssNode $document (New-CssRule '.btn.primary' ([ordered]@{
    'background'   = 'var(--tg)'
    'border-color' = 'var(--tg)'
    'color'        = '#fff'
}))

Add-CssNode $document (New-CssRule '.btn:hover' ([ordered]@{
    'border-color' = 'var(--tg)'
}))

Add-CssNode $document (New-CssRule '.grid' ([ordered]@{
    'display'               = 'grid'
    'grid-template-columns' = 'repeat(auto-fit, minmax(230px, 1fr))'
    'gap'                   = '14px'
}))

Add-CssNode $document (New-CssRule '.card' ([ordered]@{
    'border'        = '1px solid var(--line)'
    'border-radius' = '12px'
    'padding'       = '16px 18px'
    'background'    = 'var(--bg)'
}))

Add-CssNode $document (New-CssRule '.card h3' ([ordered]@{
    'margin-top' = '0'
    'font-size'  = '15.5px'
}))

Add-CssNode $document (New-CssRule '.card p' ([ordered]@{
    'font-size' = '14px'
    'color'     = 'var(--muted)'
    'margin'    = '0'
}))

Add-CssNode $document (New-CssRule 'ol.steps' ([ordered]@{
    'list-style'  = 'none'
    'counter-reset' = 's'
    'padding'     = '0'
    'margin'      = '0'
}))

Add-CssNode $document (New-CssRule 'ol.steps li' ([ordered]@{
    'counter-increment' = 's'
    'position'          = 'relative'
    'padding'           = '0 0 20px 40px'
    'border-left'       = '2px solid var(--line)'
    'margin-left'       = '11px'
}))

Add-CssNode $document (New-CssRule 'ol.steps li:last-child' ([ordered]@{
    'border-left-color' = 'transparent'
    'padding-bottom'    = '0'
}))

Add-CssNode $document (New-CssRule 'ol.steps li::before' ([ordered]@{
    'content'          = 'counter(s)'
    'position'         = 'absolute'
    'left'             = '-13px'
    'top'              = '0'
    'width'            = '24px'
    'height'           = '24px'
    'border-radius'    = '50%'
    'background'       = 'var(--tg)'
    'color'            = '#fff'
    'display'          = 'flex'
    'align-items'      = 'center'
    'justify-content'  = 'center'
    'font-size'        = '12px'
    'font-weight'      = '700'
}))

Add-CssNode $document (New-CssRule 'ol.steps b' ([ordered]@{
    'display'       = 'block'
    'margin-bottom' = '3px'
}))

Add-CssNode $document (New-CssRule 'ol.steps p' ([ordered]@{
    'font-size' = '14px'
    'color'     = 'var(--muted)'
    'margin'    = '0 0 8px'
}))

Add-CssNode $document (New-CssRule 'code' ([ordered]@{
    'background'    = 'var(--soft)'
    'padding'       = '2px 7px'
    'border-radius' = '5px'
    'font-size'     = '13.5px'
    'font-family'   = 'ui-monospace, SFMono-Regular, Menlo, monospace'
    'word-break'    = 'break-word'
}))

Add-CssNode $document (New-CssRule 'pre' ([ordered]@{
    'background'    = 'var(--soft)'
    'border'        = '1px solid var(--line)'
    'border-radius' = '10px'
    'padding'       = '13px 15px'
    'overflow-x'    = 'auto'
    'margin'        = '0 0 14px'
}))

Add-CssNode $document (New-CssRule 'pre code' ([ordered]@{
    'background'  = 'none'
    'padding'     = '0'
    'font-size'   = '13.5px'
    'line-height' = '1.7'
}))

Add-CssNode $document (New-CssRule 'table' ([ordered]@{
    'width'           = '100%'
    'border-collapse' = 'collapse'
    'font-size'       = '14.5px'
    'margin'          = '0 0 16px'
}))

Add-CssNode $document (New-CssRule "th,`ntd" ([ordered]@{
    'text-align'     = 'left'
    'padding'        = '9px 11px'
    'border-bottom'  = '1px solid var(--line)'
    'vertical-align' = 'top'
}))

Add-CssNode $document (New-CssRule 'th' ([ordered]@{
    'color'          = 'var(--muted)'
    'font-size'      = '12px'
    'text-transform' = 'uppercase'
    'letter-spacing' = '0.04em'
    'font-weight'    = '650'
}))

Add-CssNode $document (New-CssRule '.note' ([ordered]@{
    'border-left'   = '3px solid var(--warn)'
    'background'    = 'var(--warn-soft)'
    'border-radius' = '0 9px 9px 0'
    'padding'       = '13px 16px'
    'margin'        = '0 0 16px'
    'font-size'     = '14.5px'
}))

Add-CssNode $document (New-CssRule '.note b' ([ordered]@{
    'display'       = 'block'
    'margin-bottom' = '3px'
}))

Add-CssNode $document (New-CssRule 'a' ([ordered]@{
    'color' = 'var(--tg)'
}))

Add-CssNode $document (New-CssRule 'footer' ([ordered]@{
    'margin-top'   = '52px'
    'padding-top'  = '22px'
    'border-top'   = '1px solid var(--line)'
    'font-size'    = '13.5px'
    'color'        = 'var(--muted)'
}))

$lines = [System.Collections.Generic.List[string]]::new()
Write-CssNodes -Nodes $document -Lines $lines
$content = ($lines -join "`n") + "`n"

[System.IO.File]::WriteAllText(
    $OutputPath,
    $content,
    [System.Text.UTF8Encoding]::new($false)
)
