#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "1dedd044b693e098360edd1b5a98683e6459cd269d137d452e2c3fbb9675f7c1", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "powershell"}
# OnboardingandProjects_canvablock.html — portiert nach powershell
# Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Erzeugt das Dokument "Onboarding and Projects" (dc-Komponente) als HTML.

.DESCRIPTION
    Das Skript baut die HTML-Struktur des Originals programmatisch auf:
    - Head mit Titel, Meta-Angaben und dem dc-Runtime-Script.
    - Body mit <x-dc>-Block: <helmet> (Font-Links, Design-Tokens als CSS,
      image-slot-Custom-Element), LandingPage-Markup (Header, Hero, Features,
      Steps, CTA, Footer, Design-System-Referenz) und der Logik-Klasse
      als <script type="text/x-dc">.
    JavaScript- und CSS-Inhalte sind Daten des Dokuments und werden als
    Here-Strings geführt; die HTML-Struktur wird über Element-Funktionen
    zusammengesetzt.

.PARAMETER OutputPath
    Zieldatei. Standard: OnboardingandProjects_canvablock.html im aktuellen
    Verzeichnis.

.EXAMPLE
    ./OnboardingandProjects_canvablock.ps1 -OutputPath ./landing.html
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = (Join-Path (Get-Location) 'OnboardingandProjects_canvablock.html')
)

Set-StrictMode -Version latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# HTML-Baukasten
# ---------------------------------------------------------------------------

function Get-HtmlText {
    <# Text-Knoten: wird wörtlich übernommen (Quelle ist bereits HTML). #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Value)
    return $Value
}

function New-HtmlElement {
    <# Serialisiert ein Element mit Attributen und Kindknoten (wörtlich). #>
    param(
        [Parameter(Mandatory)][string]$Tag,
        [System.Collections.IDictionary]$Attributes,
        [AllowEmptyString()][AllowNull()][object[]]$Children
    )
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append('<')
    [void]$sb.Append($Tag)
    if ($null -ne $Attributes) {
        foreach ($key in @($Attributes.Keys)) {
            [void]$sb.Append(' ')
            [void]$sb.Append([string]$key)
            [void]$sb.Append('="')
            [void]$sb.Append([string]$Attributes[$key])
            [void]$sb.Append('"')
        }
    }
    [void]$sb.Append('>')
    if ($null -ne $Children) {
        foreach ($child in $Children) {
            if ($null -ne $child) { [void]$sb.Append([string]$child) }
        }
    }
    [void]$sb.Append('</')
    [void]$sb.Append($Tag)
    [void]$sb.Append('>')
    return $sb.ToString()
}

function New-HtmlVoidElement {
    <# Serialisiert ein Leerelement (meta, link, ...). #>
    param(
        [Parameter(Mandatory)][string]$Tag,
        [System.Collections.IDictionary]$Attributes
    )
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append('<')
    [void]$sb.Append($Tag)
    if ($null -ne $Attributes) {
        foreach ($key in @($Attributes.Keys)) {
            [void]$sb.Append(' ')
            [void]$sb.Append([string]$key)
            [void]$sb.Append('="')
            [void]$sb.Append([string]$Attributes[$key])
            [void]$sb.Append('"')
        }
    }
    [void]$sb.Append('>')
    return $sb.ToString()
}

function New-HtmlComment {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Value)
    return '<!-- ' + $Value + ' -->'
}

# Kurznamen für kompakte Baumausdrücke.
function el([string]$t, [System.Collections.IDictionary]$a, [object[]]$c) { New-HtmlElement -Tag $t -Attributes $a -Children $c }
function txt([string]$s) { Get-HtmlText -Value $s }
function voidEl([string]$t, [System.Collections.IDictionary]$a) { New-HtmlVoidElement -Tag $t -Attributes $a }
function cm([string]$s) { New-HtmlComment -Value $s }

# ---------------------------------------------------------------------------
# Dokumentdaten: Script- und Style-Inhalte (unveränderte Quelldaten)
# ---------------------------------------------------------------------------

# dc-Runtime (Head): parst <x-dc>, lädt React, kompiliert Templates, verwaltet
#
