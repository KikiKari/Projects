#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "e9368c096f3f226ab35f05910fd5f7e1ebc837ddbba7ee2787b63e4f3d882527", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "powershell"}
# artifact_template.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/artifact_template.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$OutputPath
)

function New-CssRule {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Selector,

        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]$Declarations
    )

    [pscustomobject]@{
        Kind         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    }
}

function New-CssKeyframes {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [object[]]$Steps
    )

    [pscustomobject]@{
        Kind  = 'Keyframes'
        Name  = $Name
        Steps = $Steps
    }
}

$rules = [System.Collections.Generic.List[object]]::new()

$rules.Add((New-CssRule -Selector ':root' -Declarations ([ordered]@{
    '--bg'          = '#ffffff'
    '--soft'        = '#f6f7f9'
    '--line'        = '#e3e6ea'
    '--text'        = '#16191d'
    '--muted'       = '#6b7280'
    '--accent'      = '#2481cc'
    '--accent-soft' = '#e8f2fb'
    '--discord'     = '#5865f2'
    '--discord-soft'= '#eceefe'
    '--ok'          = '#15803d'
    '--ok-soft'     = '#e7f6ec'
    '--err'         = '#b91c1c'
    '--err-soft'    = '#fdeceb'
    '--warn'        = '#b45309'
    '--warn-soft'   = '#fdf3e3'
    'color-scheme'  = 'light'
})))

$rules.Add((New-CssRule -Selector '*' -Declarations ([ordered]@{
    'box-sizing' = 'border-box'
})))

$rules.Add((New-CssRule -Selector 'body' -Declarations ([ordered]@{
    'margin'      = '0'
    'background'  = 'var(--bg)'
    'color'       = 'var(--text)'
    'font'        = '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
})))

$rules.Add((New-CssRule -Selector '.wrap' -Declarations ([ordered]@{
    'max-width' = '940px'
    'margin'    = '0 auto'
    'padding'   = '4px 2px 40px'
})))

$rules.Add((New-CssRule -Selector 'h1' -Declarations ([ordered]@{
    'font-size' = '20px'
    'margin'    = '0 0 4px'
})))

$rules.Add((New-CssRule -Selector 'h2' -Declarations ([ordered]@{
    'font-size'      = '14px'
    'margin'         = '26px 0 10px'
    'text-transform' = 'uppercase'
    'letter-spacing' = '.05em'
    'color'          = 'var(--muted)'
    'font-weight'    = '650'
})))

$rules.Add((New-CssRule -Selector '.sub' -Declarations ([ordered]@{
    'color'      = 'var(--muted)'
    'font-size'  = '13px'
    'margin'     = '0 0 12px'
})))

$rules.Add((New-CssRule -Selector '.bar' -Declarations ([ordered]@{
    'display'        = 'flex'
    'gap'            = '8px'
    'flex-wrap'      = 'wrap'
    'align-items'    = 'center'
    'margin'         = '12px 0 6px'
})))

$rules.Add((New-CssRule -Selector 'select,input' -Declarations ([ordered]@{
    'font'            = 'inherit'
    'border'          = '1px solid var(--line)'
    'border-radius'   = '8px'
    'padding'         = '7px 10px'
    'background'      = 'var(--bg)'
    'color'           = 'var(--text)'
})))

$rules.Add((New-CssRule -Selector 'button' -Declarations ([ordered]@{
    'font'            = 'inherit'
    'font-weight'     = '600'
    'border'          = '1px solid var(--line)'
    'background'      = 'var(--bg)'
    'color'           = 'var(--text)'
    'border-radius'   = '8px'
    'padding'         = '7px 13px'
    'cursor'          = 'pointer'
})))

$rules.Add((New-CssRule -Selector 'button.primary' -Declarations ([ordered]@{
    'background'   = 'var(--accent)'
    'border-color' = 'var(--accent)'
    'color'        = '#fff'
})))

$rules.Add((New-CssRule -Selector 'button:disabled' -Declarations ([ordered]@{
    'opacity' = '.55'
    'cursor'  = 'default'
})))

$rules.Add((New-CssRule -Selector '.live' -Declarations ([ordered]@{
    'display'      = 'inline-flex'
    'align-items'  = 'center'
    'gap'          = '7px'
    'font-size'    = '12.5px'
    'color'        = 'var(--muted)'
    'font-weight'  = '600'
})))

$rules.Add((New-CssRule -Selector '.dot' -Declarations ([ordered]@{
    'width'            = '9px'
    'height'           = '9px'
    'border-radius'    = '50%'
    'background'       = 'var(--ok)'
    'animation'        = 'pulse 1.8s infinite'
})))

$rules.Add((New-CssRule -Selector '.dot.paused' -Declarations ([ordered]@{
    'background' = 'var(--muted)'
    'animation'  = 'none'
})))

$rules.Add((New-CssRule -Selector '.dot.err' -Declarations ([ordered]@{
    'background' = 'var(--err)'
    'animation'  = 'none'
})))

$rules.Add((New-CssKeyframes -Name 'pulse' -Steps @(
    [pscustomobject]@{
        Selector     = '0%,100%'
        Declarations = [ordered]@{ 'opacity' = '1' }
    }
    [pscustomobject]@{
        Selector     = '50%'
        Declarations = [ordered]@{ 'opacity' = '.3' }
    }
)))

$rules.Add((New-CssRule -Selector '.chips' -Declarations ([ordered]@{
    'display'    = 'flex'
    'gap'        = '6px'
    'flex-wrap'  = 'wrap'
    'margin'     = '8px 0 4px'
})))

$rules.Add((New-CssRule -Selector '.chip' -Declarations ([ordered]@{
    'font-size'     = '11.5px'
    'padding'       = '3px 9px'
    'border-radius' = '99px'
    'background'    = 'var(--ok-soft)'
    'color'         = 'var(--ok)'
    'font-weight'   = '650'
})))

$rules.Add((New-CssRule -Selector '.chip.off' -Declarations ([ordered]@{
    'background' = 'var(--soft)'
    'color'      = 'var(--muted)'
})))

$rules.Add((New-CssRule -Selector '.chip.mode' -Declarations ([ordered]@{
    'background' = 'var(--accent-soft)'
    'color'      = 'var(--accent)'
})))

$rules.Add((New-CssRule -Selector '.chip.warn' -Declarations ([ordered]@{
    'background' = 'var(--warn-soft)'
    'color'      = 'var(--warn)'
})))

$rules.Add((New-CssRule -Selector '.card' -Declarations ([ordered]@{
    'border'        = '1px solid var(--line)'
    'border-radius' = '12px'
    'padding'       = '14px 16px'
    'margin-bottom' = '10px'
})))

$rules.Add((New-CssRule -Selector '.head' -Declarations ([ordered]@{
    'display'     = 'flex'
    'gap'         = '11px'
    'align-items' = 'flex-start'
})))

$rules.Add((New-CssRule -Selector '.avatar' -Declarations ([ordered]@{
    'width'         = '38px'
    'height'        = '38px'
    'border-radius' = '50%'
    'object-fit'    = 'cover'
    'background'    = 'var(--soft)'
    'flex'          = 'none'
})))

$rules.Add((New-CssRule -Selector '.title' -Declarations ([ordered]@{
    'font-weight' = '650'
    'font-size'   = '15px'
    'display'     = 'flex'
    'gap'         = '7px'
    'align-items' = 'center'
    'flex-wrap'   = 'wrap'
})))

$rules.Add((New-CssRule -Selector '.meta' -Declarations ([ordered]@{
    'color'      = 'var(--muted)'
    'font-size'  = '12.5px'
    'margin-top' = '2px'
})))

$rules.Add((New-CssRule -Selector '.desc' -Declarations ([ordered]@{
    'font-size'   = '13.5px'
    'margin-top'  = '7px'
    'white-space' = 'pre-wrap'
})))

$rules.Add((New-CssRule -Selector '.tag' -Declarations ([ordered]@{
    'font-size'     = '11px'
    'padding'       = '2px 7px'
    'border-radius' = '5px'
    'background'    = 'var(--soft)'
    'color'         = 'var(--muted)'
    'font-weight'   = '650'
})))

$rules.Add((New-CssRule -Selector '.tag.tg' -Declarations ([ordered]@{
    'background' = 'var(--accent-soft)'
    'color'      = 'var(--accent)'
})))

$rules.Add((New-CssRule -Selector '.tag.dc' -Declarations ([ordered]@{
    'background' = 'var(--discord-soft)'
    'color'      = 'var(--discord)'
})))

$rules.Add((New-CssRule -Selector '.tag.ok' -Declarations ([ordered]@{
    'background' = 'var(--ok-soft)'
    'color'      = 'var(--ok)'
})))

$rules.Add((New-CssRule -Selector '.tag.no' -Declarations ([ordered]@{
    'background' = 'var(--err-soft)'
    'color'      = 'var(--err)'
})))

$rules.Add((New-CssRule -Selector '.score' -Declarations ([ordered]@{
    'font-variant-numeric' = 'tabular-nums'
    'font-size'            = '11.5px'
    'color'                = 'var(--muted)'
    'border'               = '1px solid var(--line)'
    'border-radius'        = '5px'
    'padding'              = '1px 6px'
})))

$rules.Add((New-CssRule -Selector '.stream' -Declarations ([ordered]@{
    'max-height'    = '430px'
    'overflow'      = 'auto'
    'border'        = '1px solid var(--line)'
    'border-radius' = '10px'
    'padding'       = '4px 12px'
    'margin-top'    = '11px'
    'background'    = 'var(--soft)'
})))

$rules.Add((New-CssRule -Selector '.post' -Declarations ([ordered]@{
    'border-left'   = '3px solid var(--accent-soft)'
    'padding'       = '6px 0 6px 11px'
    'margin'        = '9px 0'
    'background'    = 'var(--bg)'
    'border-radius' = '0 6px 6px 0'
    'padding-right' = '8px'
})))

$rules.Add((New-CssRule -Selector '.post.fresh' -Declarations ([ordered]@{
    'border-left-color' = 'var(--ok)'
    'background'        = '#f3fbf5'
})))

$rules.Add((New-CssRule -Selector '.when' -Declarations ([ordered]@{
    'color'     = 'var(--muted)'
    'font-size' = '12px'
})))

$rules.Add((New-CssRule -Selector '.txt' -Declarations ([ordered]@{
    'font-size'   = '13.5px'
    'white-space' = 'pre-wrap'
    'margin-top'  = '3px'
    'word-break'  = 'break-word'
})))

$rules.Add((New-CssRule -Selector '.reac' -Declarations ([ordered]@{
    'font-size'  = '12px'
    'color'      = 'var(--muted)'
    'margin-top' = '4px'
})))

$rules.Add((New-CssRule -Selector '.new-badge' -Declarations ([ordered]@{
    'background'    = 'var(--ok)'
    'color'         = '#fff'
    'font-size'     = '10.5px'
    'font-weight'   = '700'
    'padding'       = '1px 6px'
    'border-radius' = '4px'
    'margin-left'   = '6px'
})))

$rules.Add((New-CssRule -Selector '.empty' -Declarations ([ordered]@{
    'color'         = 'var(--muted)'
    'border'        = '1px dashed var(--line)'
    'border-radius' = '10px'
    'padding'       = '16px'
    'text-align'    = 'center'
    'font-size'     = '13.5px'
})))

$rules.Add((New-CssRule -Selector '.errbox' -Declarations ([ordered]@{
    'background'    = 'var(--err-soft)'
    'border'        = '1px solid #f5c6c2'
    'color'         = 'var(--err)'
    'padding'       = '9px 12px'
    'border-radius' = '8px'
    'font-size'     = '13px'
    'margin-top'    = '8px'
})))

$rules.Add((New-CssRule -Selector '.note' -Declarations ([ordered]@{
    'background'    = 'var(--soft)'
    'border'        = '1px solid var(--line)'
    'border-radius' = '10px'
    'padding'       = '12px 14px'
    'font-size'     = '13.5px'
    'color'         = 'var(--muted)'
    'margin-top'    = '18px'
})))

$rules.Add((New-CssRule -Selector '.note b' -Declarations ([ordered]@{
    'color' = 'var(--text)'
})))

$rules.Add((New-CssRule -Selector 'code' -Declarations ([ordered]@{
    'background'    = 'var(--soft)'
    'padding'       = '1px 5px'
    'border-radius' = '4px'
    'font-size'     = '12.5px'
    'font-family'   = 'ui-monospace,SFMono-Regular,Menlo,monospace'
})))

$rules.Add((New-CssRule -Selector 'a' -Declarations ([ordered]@{
    'color'           = 'var(--accent)'
    'text-decoration' = 'none'
})))

$rules.Add((New-CssRule -Selector 'a:hover' -Declarations ([ordered]@{
    'text-decoration' = 'underline'
})))

$rules.Add((New-CssRule -Selector 'details' -Declarations ([ordered]@{
    'margin-top'    = '20px'
    'border'        = '1px solid var(--line)'
    'border-radius' = '12px'
    'padding'       = '12px 14px'
})))

$rules.Add((New-CssRule -Selector 'summary' -Declarations ([ordered]@{
    'cursor'      = 'pointer'
    'font-weight' = '650'
    'font-size'   = '14px'
})))

$builder = [System.Text.StringBuilder]::new()

[void]$builder.AppendLine('/* abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"} */')
[void]$builder.AppendLine('/* artifact_template.html — portiert nach css */')
[void]$builder.AppendLine('/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */')
[void]$builder.AppendLine('/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */')
[void]$builder.AppendLine()

foreach ($rule in $rules) {
    if ($rule.Kind -eq 'Keyframes') {
        [void]$builder.AppendLine("@keyframes $($rule.Name){")
        foreach ($step in $rule.Steps) {
            [void]$builder.AppendLine("  $($step.Selector){")
            foreach ($property in $step.Declarations.Keys) {
                [void]$builder.AppendLine("    ${property}:$($step.Declarations[$property]);")
            }
            [void]$builder.AppendLine('  }')
        }
        [void]$builder.AppendLine('}')
    }
    else {
        [void]$builder.AppendLine("$($rule.Selector){")
        foreach ($property in $rule.Declarations.Keys) {
            [void]$builder.AppendLine("  ${property}:$($rule.Declarations[$property]);")
        }
        [void]$builder.AppendLine('}')
    }
}

$fullOutputPath = [System.IO.Path]::GetFullPath($OutputPath)
$parentDirectory = [System.IO.Path]::GetDirectoryName($fullOutputPath)

if (-not [string]::IsNullOrEmpty($parentDirectory)) {
    [System.IO.Directory]::CreateDirectory($parentDirectory) | Out-Null
}

[System.IO.File]::WriteAllText(
    $fullOutputPath,
    $builder.ToString(),
    [System.Text.UTF8Encoding]::new($false)
)
