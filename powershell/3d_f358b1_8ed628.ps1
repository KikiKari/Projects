#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "cfb759de74a4bef7b049e224d5b9059d42bf6f0f61a5031c3ffa787df54cf765", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "powershell"}
# 3d_f358b1.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

<#
    Erzeugt das CSS-Dokument 3d_f358b1.css (Portierung von 3d.html nach CSS)
    und schreibt es über den Parameter -Path in eine Datei.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Bausteine des CSS-Modells -------------------------------------------

function New-CssDeclaration {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Value
    )
    [pscustomobject]@{ Name = $Name; Value = $Value }
}

function New-CssRule {
    param(
        [Parameter(Mandatory)][string]$Selector,
        [Parameter(Mandatory)][object[]]$Declarations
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
    [pscustomobject]@{
        Kind     = 'AtRule'
        Header   = $Header
        Children = $Children
    }
}

function New-CssComment {
    param([Parameter(Mandatory)][string]$Text)
    [pscustomobject]@{ Kind = 'Comment'; Text = $Text }
}

# --- Rendern der Knoten in CSS-Text --------------------------------------

function Format-CssNode {
    param(
        [Parameter(Mandatory)]$Node,
        [int]$Depth = 0
    )
    $pad = '  ' * $Depth
    switch ($Node.Kind) {
        'Comment' {
            return "$pad/* $($Node.Text) */"
        }
        'Rule' {
            $lines = [System.Collections.Generic.List[string]]::new()
            $lines.Add("$pad$($Node.Selector){")
            foreach ($decl in $Node.Declarations) {
                $lines.Add("$pad  $($decl.Name):$($decl.Value);")
            }
            $lines.Add("$pad}")
            return ($lines -join "`n")
        }
        'AtRule' {
            $lines = [System.Collections.Generic.List[string]]::new()
            $lines.Add("$pad$($Node.Header){")
            foreach ($child in $Node.Children) {
                $lines.Add((Format-CssNode -Node $child -Depth ($Depth + 1)))
            }
            $lines.Add("$pad}")
            return ($lines -join "`n")
        }
        default {
            throw "Unbekannter CSS-Knoten: $($Node.Kind)"
        }
    }
}

# --- Dokument aufbauen ----------------------------------------------------

$document = [System.Collections.Generic.List[object]]::new()

# Kopfkommentare / Herkunftsnachweis
$document.Add((New-CssComment 'abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}'))
$document.Add((New-CssComment '3d.html — portiert nach css'))
$document.Add((New-CssComment 'Quelle: html, Projects@Telegram-Monitor:public/3d.html'))
$document.Add((New-CssComment 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'))

# :root — Farbvariablen (hell)
$document.Add((New-CssRule ':root' @(
    (New-CssDeclaration '--bg' '#fbfaf7')
    (New-CssDeclaration '--panel' '#fff')
    (New-CssDeclaration '--line' '#e6e3dc')
    (New-CssDeclaration '--text' '#16191d')
    (New-CssDeclaration '--muted' '#5f6773')
    (New-CssDeclaration '--ac' '#2481cc')
    (New-CssDeclaration '--buehne' '#0e1420')
    (New-CssDeclaration '--buehne-line' '#1d2739')
    (New-CssDeclaration 'color-scheme' 'light')
)))

# Dunkles Farbschema
$document.Add((New-CssAtRule '@media (prefers-color-scheme: dark)' @(
    (New-CssRule ':root' @(
        (New-CssDeclaration '--bg' '#0f1115')
        (New-CssDeclaration '--panel' '#171a21')
        (New-CssDeclaration '--line' '#262b36')
        (New-CssDeclaration '--text' '#f2f4f8')
        (New-CssDeclaration '--muted' '#9aa3b2')
        (New-CssDeclaration 'color-scheme' 'dark')
    ))
)))

# Universelles Boxmodell
$document.Add((New-CssRule '*' @(
    (New-CssDeclaration 'box-sizing' 'border-box')
)))

# Grundtypografie
$document.Add((New-CssRule 'body' @(
    (New-CssDeclaration 'margin' '0')
    (New-CssDeclaration 'background' 'var(--bg)')
    (New-CssDeclaration 'color' 'var(--text)')
    (New-CssDeclaration 'font' '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif')
)))

# Seitenrahmen
$document.Add((New-CssRule '.wrap' @(
    (New-CssDeclaration 'max-width' '1240px')
    (New-CssDeclaration 'margin' '0 auto')
    (New-CssDeclaration 'padding' '34px 22px 60px')
)))

# Rubrikzeile
$document.Add((New-CssRule '.technik' @(
    (New-CssDeclaration 'font-size' '12px')
    (New-CssDeclaration 'font-weight' '700')
    (New-CssDeclaration 'letter-spacing' '.1em')
    (New-CssDeclaration 'text-transform' 'uppercase')
    (New-CssDeclaration 'color' 'var(--ac)')
    (New-CssDeclaration 'margin' '0 0 10px')
)))

# Überschrift
$document.Add((New-CssRule 'h1' @(
    (New-CssDeclaration 'font-size' 'clamp(30px,5vw,52px)')
    (New-CssDeclaration 'line-height' '1.05')
    (New-CssDeclaration 'margin' '0 0 14px')
    (New-CssDeclaration 'letter-spacing' '-.03em')
)))

# Einleitungstext
$document.Add((New-CssRule '.lede' @(
    (New-CssDeclaration 'font-size' '16.5px')
    (New-CssDeclaration 'color' 'var(--muted)')
    (New-CssDeclaration 'max-width' '62ch')
    (New-CssDeclaration 'margin' '0 0 26px')
)))

# Zweispaltiges Raster
$document.Add((New-CssRule '.raster' @(
    (New-CssDeclaration 'display' 'grid')
    (New-CssDeclaration 'grid-template-columns' 'minmax(0,1fr) 288px')
    (New-CssDeclaration 'gap' '18px')
    (New-CssDeclaration 'align-items' 'start')
)))

# Raster auf schmalen Geräten einspaltig
$document.Add((New-CssAtRule '@media (max-width:880px)' @(
    (New-CssRule '.raster' @(
        (New-CssDeclaration 'grid-template-columns' '1fr')
    ))
)))

# Bühne (3D-Fläche)
$document.Add((New-CssRule '.buehne' @(
    (New-CssDeclaration 'position' 'relative')
    (New-CssDeclaration 'background' 'var(--buehne)')
    (New-CssDeclaration 'border-radius' '14px')
    (New-CssDeclaration 'overflow' 'hidden')
    (New-CssDeclaration 'min-height' '520px')
    (New-CssDeclaration 'aspect-ratio' '16/11')
)))

$document.Add((New-CssRule '.buehne canvas' @(
    (New-CssDeclaration 'display' 'block')
    (New-CssDeclaration 'width' '100%')
    (New-CssDeclaration 'height' '100%')
)))

# Schaltflächenleiste über der Bühne
$document.Add((New-CssRule '.knoepfe' @(
    (New-CssDeclaration 'position' 'absolute')
    (New-CssDeclaration 'top' '14px')
    (New-CssDeclaration 'right' '14px')
    (New-CssDeclaration 'display' 'flex')
    (New-CssDeclaration 'gap' '8px')
    (New-CssDeclaration 'z-index' '2')
)))

# Schaltflächen
$document.Add((New-CssRule 'button' @(
    (New-CssDeclaration 'font' 'inherit')
    (New-CssDeclaration 'font-size' '14px')
    (New-CssDeclaration 'font-weight' '650')
    (New-CssDeclaration 'padding' '9px 14px')
    (New-CssDeclaration 'border-radius' '9px')
    (New-CssDeclaration 'border' '1px solid var(--line)')
    (New-CssDeclaration 'background' 'var(--panel)')
    (New-CssDeclaration 'color' 'var(--text)')
    (New-CssDeclaration 'cursor' 'pointer')
)))

$document.Add((New-CssRule 'button:hover' @(
    (New-CssDeclaration 'border-color' 'var(--ac)')
)))

$document.Add((New-CssRule 'button[aria-pressed="true"]' @(
    (New-CssDeclaration 'background' 'var(--ac)')
    (New-CssDeclaration 'border-color' 'var(--ac)')
    (New-CssDeclaration 'color' '#fff')
)))

# Detailkarte
$document.Add((New-CssRule '.karte' @(
    (New-CssDeclaration 'background' 'var(--panel)')
    (New-CssDeclaration 'border' '1px solid var(--line)')
    (New-CssDeclaration 'border-radius' '14px')
    (New-CssDeclaration 'padding' '20px')
)))

$document.Add((New-CssRule '.karte h2' @(
    (New-CssDeclaration 'font-size' '11px')
    (New-CssDeclaration 'font-weight' '700')
    (New-CssDeclaration 'letter-spacing' '.09em')
    (New-CssDeclaration 'text-transform' 'uppercase')
    (New-CssDeclaration 'color' 'var(--muted)')
    (New-CssDeclaration 'margin' '0 0 12px')
)))

$document.Add((New-CssRule '.karte h3' @(
    (New-CssDeclaration 'font-size' '23px')
    (New-CssDeclaration 'margin' '0 0 4px')
    (New-CssDeclaration 'letter-spacing' '-.02em')
)))

$document.Add((New-CssRule '.karte .sub' @(
    (New-CssDeclaration 'color' 'var(--muted)')
    (New-CssDeclaration 'margin' '0 0 18px')
    (New-CssDeclaration 'font-size' '14.5px')
)))

# Datenfeld (Definitionsliste)
$document.Add((New-CssRule '.feld' @(
    (New-CssDeclaration 'border-top' '1px solid var(--line)')
    (New-CssDeclaration 'padding' '12px 0 0')
    (New-CssDeclaration 'margin' '0 0 12px')
)))

$document.Add((New-CssRule '.feld dt' @(
    (New-CssDeclaration 'font-size' '11px')
    (New-CssDeclaration 'font-weight' '700')
    (New-CssDeclaration 'letter-spacing' '.08em')
    (New-CssDeclaration 'text-transform' 'uppercase')
    (New-CssDeclaration 'color' 'var(--muted)')
    (New-CssDeclaration 'margin' '0 0 3px')
)))

$document.Add((New-CssRule '.feld dd' @(
    (New-CssDeclaration 'margin' '0')
    (New-CssDeclaration 'font-weight' '650')
)))

# Blätternavigation
$document.Add((New-CssRule '.blaettern' @(
    (New-CssDeclaration 'display' 'flex')
    (New-CssDeclaration 'gap' '8px')
    (New-CssDeclaration 'margin-top' '16px')
)))

$document.Add((New-CssRule '.blaettern button' @(
    (New-CssDeclaration 'flex' '1')
    (New-CssDeclaration 'text-align' 'center')
    (New-CssDeclaration 'line-height' '1.25')
    (New-CssDeclaration 'padding' '11px 8px')
)))

# Legende
$document.Add((New-CssRule '.legende' @(
    (New-CssDeclaration 'display' 'flex')
    (New-CssDeclaration 'gap' '22px')
    (New-CssDeclaration 'flex-wrap' 'wrap')
    (New-CssDeclaration 'margin' '16px 0 0')
    (New-CssDeclaration 'font-size' '13.5px')
    (New-CssDeclaration 'color' 'var(--muted)')
)))

$document.Add((New-CssRule '.legende span' @(
    (New-CssDeclaration 'display' 'inline-flex')
    (New-CssDeclaration 'align-items' 'center')
    (New-CssDeclaration 'gap' '9px')
)))

$document.Add((New-CssRule '.strich' @(
    (New-CssDeclaration 'width' '30px')
    (New-CssDeclaration 'height' '0')
    (New-CssDeclaration 'border-top-width' '3px')
    (New-CssDeclaration 'border-top-style' 'solid')
    (New-CssDeclaration 'display' 'inline-block')
)))

# Fußnote
$document.Add((New-CssRule '.fuss' @(
    (New-CssDeclaration 'margin' '14px 0 0')
    (New-CssDeclaration 'font-size' '13px')
    (New-CssDeclaration 'color' 'var(--muted)')
    (New-CssDeclaration 'max-width' '80ch')
)))

# Fehlerzustand
$document.Add((New-CssRule '.fehler' @(
    (New-CssDeclaration 'padding' '40px')
    (New-CssDeclaration 'text-align' 'center')
    (New-CssDeclaration 'color' 'var(--muted)')
)))

# Verweise
$document.Add((New-CssRule 'a' @(
    (New-CssDeclaration 'color' 'var(--ac)')
)))

# --- Serialisieren und schreiben -----------------------------------------

$css = ($document | ForEach-Object { Format-CssNode -Node $_ }) -join "`n`n"
$css += "`n"

$fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$parent = Split-Path -Parent $fullPath
if ($parent -and -not (Test-Path -LiteralPath $parent)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

Set-Content -LiteralPath $fullPath -Value $css -Encoding utf8NoBOM -NoNewline
