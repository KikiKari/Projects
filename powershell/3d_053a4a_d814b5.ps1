#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "effc80fc10170361f6715f4a37b53d23422a0038d7f66243dcb72891cce5fd17", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "powershell"}
# 3d_053a4a.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_053a4a.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#requires -Version 7.0
<#
.SYNOPSIS
    Erzeugt das Stylesheet 3d_053a4a.css.
.DESCRIPTION
    Portierung der CSS-Datei 3d_053a4a.css nach PowerShell 7.
    Das Dokument wird als Baum aus Kommentaren, Regeln und At-Rules aufgebaut
    und anschliessend nach CSS serialisiert.
.PARAMETER Path
    Zieldatei fuer das erzeugte Stylesheet.
.EXAMPLE
    ./3d_053a4a.ps1 -Path ./out/3d_053a4a.css
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = '3d_053a4a.css'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Knoten-Konstruktoren -------------------------------------------------

function New-CssComment {
    param([Parameter(Mandatory)][string]$Text)
    [pscustomobject]@{ Kind = 'Comment'; Text = $Text }
}

function New-CssRule {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Declarations
    )
    [pscustomobject]@{
        Kind         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    }
}

function New-CssAtRule {
    param(
        [Parameter(Mandatory)][string]$Header,
        [Parameter(Mandatory)][object[]]$Children
    )
    [pscustomobject]@{ Kind = 'AtRule'; Header = $Header; Children = $Children }
}

# --- Serialisierung -------------------------------------------------------

function Format-CssNode {
    param(
        [Parameter(Mandatory)]$Node,
        [int]$Depth = 0
    )
    $pad = '  ' * $Depth
    switch ($Node.Kind) {
        'Comment' {
            '{0}/* {1} */' -f $pad, $Node.Text
        }
        'Rule' {
            '{0}{1}{{' -f $pad, $Node.Selector
            foreach ($name in $Node.Declarations.Keys) {
                '{0}  {1}:{2};' -f $pad, $name, $Node.Declarations[$name]
            }
            '{0}}}' -f $pad
        }
        'AtRule' {
            '{0}{1}{{' -f $pad, $Node.Header
            foreach ($child in $Node.Children) {
                Format-CssNode -Node $child -Depth ($Depth + 1)
            }
            '{0}}}' -f $pad
        }
        default {
            throw "Unbekannter Knoten: $($Node.Kind)"
        }
    }
}

# --- Dokumentaufbau -------------------------------------------------------

$stylesheet = [System.Collections.Generic.List[object]]::new()

$stylesheet.Add((New-CssComment 'abstraction-provenance: {"artifact_sha256": "39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712", "source_sha256": "053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8", "target_language": "css"}'))
$stylesheet.Add((New-CssComment '3d.html — portiert nach css'))
$stylesheet.Add((New-CssComment 'Quelle: html, Projects@python-hardener:public/3d.html'))
$stylesheet.Add((New-CssComment 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'))

$stylesheet.Add((New-CssRule ':root' ([ordered]@{
    '--bg'          = '#fbfaf7'
    '--panel'       = '#fff'
    '--line'        = '#e6e3dc'
    '--text'        = '#16191d'
    '--muted'       = '#5f6773'
    '--ac'          = '#b45309'
    '--buehne'      = '#0e1420'
    '--buehne-line' = '#1d2739'
    'color-scheme'  = 'light'
})))

$stylesheet.Add((New-CssAtRule '@media (prefers-color-scheme: dark)' @(
    (New-CssRule ':root' ([ordered]@{
        '--bg'         = '#0f1115'
        '--panel'      = '#171a21'
        '--line'       = '#262b36'
        '--text'       = '#f2f4f8'
        '--muted'      = '#9aa3b2'
        'color-scheme' = 'dark'
    }))
)))

$stylesheet.Add((New-CssRule '*' ([ordered]@{
    'box-sizing' = 'border-box'
})))
