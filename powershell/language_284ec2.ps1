#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b4cb29b7c4723a75c111f1c6d4006e16e76cf9b8b638b0f54052d5897d592010", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "powershell"}
# language.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/language.css
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function New-CssComment {
    param([Parameter(Mandatory)][string]$Text)

    [pscustomobject]@{
        Type = 'Comment'
        Text = $Text
    }
}

function New-CssRule {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Declarations
    )

    [pscustomobject]@{
        Type = 'Rule'
        Selector = $Selector
        Declarations = $Declarations
    }
}

function New-CssMedia {
    param(
        [Parameter(Mandatory)][string]$Condition,
        [Parameter(Mandatory)][object[]]$Children
    )

    [pscustomobject]@{
        Type = 'Media'
        Condition = $Condition
        Children = $Children
    }
}

function Write-CssNodes {
    param(
        [Parameter(Mandatory)][object[]]$Nodes,
        [Parameter(Mandatory)][System.Text.StringBuilder]$Builder,
        [int]$Depth = 0
    )

    $indent = '    ' * $Depth

    foreach ($node in $Nodes) {
        switch ($node.Type) {
            'Comment' {
                [void]$Builder.AppendLine("$indent/* $($node.Text) */")
                [void]$Builder.AppendLine()
            }
            'Rule' {
                [void]$Builder.AppendLine("$indent$($node.Selector) {")
                foreach ($declaration in $node.Declarations.GetEnumerator()) {
                    [void]$Builder.AppendLine("$($indent)    $($declaration.Key): $($declaration.Value);")
                }
                [void]$Builder.AppendLine("$indent}")
                [void]$Builder.AppendLine()
            }
            'Media' {
                [void]$Builder.AppendLine("$indent@media $($node.Condition) {")
                Write-CssNodes -Nodes $node.Children -Builder $Builder -Depth ($Depth + 1)
                [void]$Builder.AppendLine("$indent}")
                [void]$Builder.AppendLine()
            }
            default {
                throw "Unbekannter CSS-Knotentyp: $($node.Type)"
            }
        }
    }
}

$nodes = [System.Collections.Generic.List[object]]::new()

$nodes.Add((New-CssComment 'abstraction-provenance: {"artifact_sha256": "b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634", "source_sha256": "0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6", "target_language": "css"}'))
$nodes.Add((New-CssComment 'language.html — portiert nach css'))
$nodes.Add((New-CssComment 'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html'))
$nodes.Add((New-CssComment 'auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html'))
$nodes.Add((New-CssComment 'Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py'))
$nodes.Add((New-CssComment 'Base styles from HTML document'))

$nodes.Add((New-CssRule 'html' ([ordered]@{
    'scroll-padding-top' = '60px'
})))
$nodes.Add((New-CssRule 'body' ([ordered]@{
    'font-family' = 'Arial, sans-serif'
    'margin' = '0'
    'padding' = '0'
    'background-color' = '#fff'
    'color' = '#333'
})))

$nodes.Add((New-CssComment 'Navigation styles'))
$nodes.Add((New-CssRule '.navbar' ([ordered]@{
    'position' = 'fixed'
    'top' = '0'
    'width' = '100%'
    'background-color' = '#333'
    'z-index' = '1000'
    'display' = 'flex'
    'flex-wrap' = 'wrap'
    'align-items' = 'center'
    'justify-content' = 'space-between'
})))
$nodes.Add((New-CssRule '.navbar-item' ([ordered]@{
    'padding' = '0.5rem 1rem'
})))
$nodes.Add((New-CssRule '.navbar-logo' ([ordered]@{
    'display' = 'flex'
    'align-items' = 'center'
})))
$nodes.Add((New-CssRule '.navbar-logo img' ([ordered]@{
    'height' = '38px'
    'width' = '52.83px'
})))
$nodes.Add((New-CssRule '.navbar-logo-tm' ([ordered]@{
    'font-size' = '0.8rem'
    'margin-left' = '0.5rem'
    'color' = '#fff'
})))
$nodes.Add((New-CssRule '.navbar-menu' ([ordered]@{
    'display' = 'flex'
    'flex-grow' = '1'
    'justify-content' = 'space-between'
})))
$nodes.Add((New-CssRule '.navbar-start, .navbar-end' ([ordered]@{
    'display' = 'flex'
    'align-items' = 'center'
})))
$nodes.Add((New-CssRule '.navbar-dropdown' ([ordered]@{
    'background-color' = '#333'
    'border-radius' = '4px'
    'display' = 'none'
    'min-width' = '160px'
    'position' = 'absolute'
    'z-index' = '1'
})))
$nodes.Add((New-CssRule '.navbar-dropdown.is-right' ([ordered]@{
    'right' = '0'
})))
$nodes.Add((New-CssRule '.navbar-dropdown.is-rounded' ([ordered]@{
    'border-radius' = '4px'
})))
$nodes.Add((New-CssRule '.navbar-link:hover + .navbar-dropdown, .navbar-dropdown:hover' ([ordered]@{
    'display' = 'block'
})))
$nodes.Add((New-CssRule '.navbar-divider' ([ordered]@{
    'background-color' = '#666'
    'border' = 'none'
    'height' = '1px'
    'margin' = '0.5rem 0'
})))
$nodes.Add((New-CssRule '.navbar-item.has-dropdown' ([ordered]@{
    'position' = 'relative'
})))
$nodes.Add((New-CssRule '.navbar-item.has-dropdown:hover .navbar-dropdown' ([ordered]@{
    'display' = 'block'
})))
$nodes.Add((New-CssRule '.field.has-addons' ([ordered]@{
    'display' = 'flex'
})))
$nodes.Add((New-CssRule '.control' ([ordered]@{
    'position' = 'relative'
})))
$nodes.Add((New-CssRule '.input' ([ordered]@{
    'padding' = '0.5rem'
    'border' = '1px solid #ccc'
    'border-radius' = '4px'
})))
$nodes.Add((New-CssRule '.button' ([ordered]@{
    'padding' = '0.5rem 1rem'
    'background-color' = '#007bff'
    'color' = 'white'
    'border' = 'none'
    'border-radius' = '4px'
    'cursor' = 'pointer'
})))
$nodes.Add((New-CssRule '.button:hover' ([ordered]@{
    'background-color' = '#0056b3'
})))

$nodes.Add((New-CssComment 'Modal styles'))
$nodes.Add((New-CssRule '.modal' ([ordered]@{
    'display' = 'none'
    'position' = 'fixed'
    'z-index' = '1001'
    'left' = '0'
    'top' = '0'
    'width' = '100%'
    'height' = '100%'
    'overflow' = 'auto'
    'background-color' = 'rgba(0,0,0,0.4)'
})))
$nodes.Add((New-CssRule '.modal-background' ([ordered]@{
    'position' = 'fixed'
    'top' = '0'
    'left' = '0'
    'width' = '100%'
    'height' = '100%'
    'background-color' = 'rgba(0,0,0,0.4)'
})))
$nodes.Add((New-CssRule '.modal-content' ([ordered]@{
    'background-color' = '#fefefe'
    'margin' = '15% auto'
    'padding' = '20px'
    'border' = '1px solid #888'
    'width' = '80%'
    'max-width' = '600px'
    'border-radius' = '4px'
})))
$nodes.Add((New-CssRule '.modal-close' ([ordered]@{
    'color' = '#aaa'
    'float' = 'right'
    'font-size' = '28px'
    'font-weight' = 'bold'
    'cursor' = 'pointer'
})))
$nodes.Add((New-CssRule '.modal-close:hover, .modal-close:focus' ([ordered]@{
    'color' = 'black'
})))

$nodes.Add((New-CssComment 'Layout styles'))
$nodes.Add((New-CssRule '.tile' ([ordered]@{
    'display' = 'flex'
    'flex-wrap' = 'wrap'
})))
$nodes.Add((New-CssRule '.tile.is-ancestor' ([ordered]@{
    'margin' = '0 -0.75rem'
})))
$nodes.Add((New-CssRule '.tile.is-parent' ([ordered]@{
    'padding' = '0.75rem'
})))
$nodes.Add((New-CssRule '.tile.is-2' ([ordered]@{
    'flex' = 'none'
    'width' = '16.66667%'
})))
$nodes.Add((New-CssRule '.tile.is-hidden' ([ordered]@{
    'display' = 'none'
})))
$nodes.Add((New-CssRule '.section' ([ordered]@{
    'padding' = '3rem 0'
})))
$nodes.Add((New-CssRule '.container' ([ordered]@{
    'max-width' = '1200px'
    'margin' = '0 auto'
    'padding' = '0 1rem'
})))
$nodes.Add((New-CssRule '.columns' ([ordered]@{
    'display' = 'flex'
    'flex-wrap' = 'wrap'
})))
$nodes.Add((New-CssRule '.one-col' ([ordered]@{
    'width' = '100%'
})))

$nodes.Add((New-CssComment 'Content styles'))
$nodes.Add((New-CssRule '.page-header' ([ordered]@{
    'text-align' = 'center'
    'padding' = '2rem 0'
})))
$nodes.Add((New-CssRule '.page-title' ([ordered]@{
    'font-size' = '2.5rem'
    'font-weight' = 'bold'
    'margin-bottom' = '1rem'
})))
$nodes.Add((New-CssRule '.page-subtitle' ([ordered]@{
    'font-size' = '1.2rem'
    'color' = '#666'
})))
$nodes.Add((New-CssRule '.camelia' ([ordered]@{
    'display' = 'block'
    'margin' = '2rem auto'
    'max-width' = '300px'
    'height' = 'auto'
})))
$nodes.Add((New-CssRule '.raku-h2' ([ordered]@{
    'font-size' = '2rem'
    'margin' = '2rem 0 1rem 0'
    'color' = '#333'
})))
$nodes.Add((New-CssRule '.raku-anchor' ([ordered]@{
    'text-decoration' = 'none'
    'color' = '#007bff'
    'margin-left' = '0.5rem'
})))
$nodes.Add((New-CssRule '.raku-anchor:hover' ([ordered]@{
    'text-decoration' = 'underline'
})))

$nodes.Add((New-CssComment 'Footer styles'))
$nodes.Add((New-CssRule '.footer' ([ordered]@{
    'background-color' = '#f8f9fa'
    'padding' = '2rem 0'
    'border-top' = '1px solid #dee2e6'
})))
$nodes.Add((New-CssRule '.level' ([ordered]@{
    'display' = 'flex'
    'justify-content' = 'space-between'
    'align-items' = 'center'
})))
$nodes.Add((New-CssRule '.level-left, .level-right' ([ordered]@{
    'display' = 'flex'
    'align-items' = 'center'
})))
$nodes.Add((New-CssRule '.level-item' ([ordered]@{
    'margin' = '0 1rem'
})))

$nodes.Add((New-CssComment 'Toggle switches'))
$nodes.Add((New-CssRule '.chyronToggle, .centreToggle' ([ordered]@{
    'display' = 'inline-block'
    'position' = 'relative'
    'width' = 'var(--switch-width, 8em)'
    'height' = '2em'
    'background-color' = '#ddd'
    'border-radius' = '1em'
    'cursor' = 'pointer'
})))
$nodes.Add((New-CssRule '.chyronToggle input, .centreToggle input' ([ordered]@{
    'opacity' = '0'
    'width' = '0'
    'height' = '0'
})))
$nodes.Add((New-CssRule '.chyronToggle .text, .centreToggle .text' ([ordered]@{
    'position' = 'absolute'
    'top' = '50%'
    'left' = '50%'
    'transform' = 'translate(-50%, -50%)'
    'font-size' = '0.8rem'
    'font-weight' = 'bold'
    'color' = '#333'
})))
$nodes.Add((New-CssRule '.chyronToggle .on, .chyronToggle .off, .centreToggle .on, .centreToggle .off' ([ordered]@{
    'position' = 'absolute'
    'top' = '50%'
    'transform' = 'translateY(-50%)'
    'font-size' = '0.7rem'
    'color' = '#666'
})))
$nodes.Add((New-CssRule '.chyronToggle .on, .centreToggle .on' ([ordered]@{
    'left' = '0.5em'
})))
$nodes.Add((New-CssRule '.chyronToggle .off, .centreToggle .off' ([ordered]@{
    'right' = '0.5em'
})))

$nodes.Add((New-CssComment 'Search styles'))
$nodes.Add((New-CssRule '.autoComplete_options' ([ordered]@{
    'position' = 'relative'
})))
$nodes.Add((New-CssRule '.ss-selected' ([ordered]@{
    'font-weight' = 'bold'
    'color' = '#007bff'
})))
$nodes.Add((New-CssRule '.options-search-controls' ([ordered]@{
    'display' = 'flex'
    'flex-direction' = 'column'
    'gap' = '1rem'
})))

$nodes.Add((New-CssComment 'Edit button'))
$nodes.Add((New-CssRule '.page-edit' ([ordered]@{
    'position' = 'absolute'
    'top' = '1rem'
    'right' = '1rem'
    'z-index' = '100'
})))
$nodes.Add((New-CssRule '.page-edit-button' ([ordered]@{
    'background-color' = '#007bff'
    'color' = 'white'
    'border' = 'none'
    'border-radius' = '4px'
    'padding' = '0.5rem'
    'cursor' = 'pointer'
    'text-decoration' = 'none'
    'display' = 'inline-block'
})))
$nodes.Add((New-CssRule '.page-edit-button:hover' ([ordered]@{
    'background-color' = '#0056b3'
})))
$nodes.Add((New-CssRule '.icon' ([ordered]@{
    'display' = 'inline-block'
})))

$mobileRules = @(
    (New-CssRule '.navbar-menu' ([ordered]@{
        'flex-direction' = 'column'
    }))
    (New-CssRule '.navbar-start, .navbar-end' ([ordered]@{
        'flex-direction' = 'column'
        'align-items' = 'flex-start'
    }))
    (New-CssRule '.tile.is-2' ([ordered]@{
        'width' = '100%'
    }))
)
$nodes.Add((New-CssComment 'Responsive adjustments'))
$nodes.Add((New-CssMedia 'screen and (max-width: 768px)' $mobileRules))

$builder = [System.Text.StringBuilder]::new()
Write-CssNodes -Nodes $nodes.ToArray() -Builder $builder

$fullPath = [System.IO.Path]::GetFullPath($Path)
$directory = [System.IO.Path]::GetDirectoryName($fullPath)
if (-not [System.IO.Directory]::Exists($directory)) {
    [void][System.IO.Directory]::CreateDirectory($directory)
}

[System.IO.File]::WriteAllText(
    $fullPath,
    $builder.ToString(),
    [System.Text.UTF8Encoding]::new($false)
)
