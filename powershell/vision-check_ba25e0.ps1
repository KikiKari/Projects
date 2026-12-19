#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "5883f7e69ae700716e5c9b9706d399344c4f90bd0d4ff1332721c0510b4b8909", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "powershell"}
# vision-check.html — portiert nach powershell
# Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
# auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
  Erzeugt das HTML-Dokument „Vision-Check" (Biodiversity Detection System).

.DESCRIPTION
  Das Skript baut die Struktur des Dokuments (DOCTYPE, head mit Metadaten,
  Stylesheet und Skript-Ressourcen, body mit Header, Panels und Footer)
  elementweise auf und schreibt das Ergebnis in die ueber -OutputPath
  angegebene Datei.

.PARAMETER OutputPath
  Zieldatei fuer das erzeugte HTML-Dokument.
  Standard: „vision-check.html" im aktuellen Verzeichnis.

.EXAMPLE
  ./vision-check.ps1 -OutputPath ./dist/vision-check.html
#>
param(
    [Parameter(Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = 'vision-check.html'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ══════════════════════════════════════════════════════════════════════
# HILFSFUNKTIONEN: HTML-ERZEUGUNG
# ═════════════════════════════════════════════════════════════════════

<#
.SYNOPSIS
  Formatiert einen Attribut-Hashtable als HTML-Attributliste.
#>
function Format-HtmlAttributes {
    param([Parameter()][hashtable]$Attributes = @{})

    if ($Attributes.Count -eq 0) { return '' }
    $parts = @()
    foreach ($key in $Attributes.Keys) {
        $value = $Attributes[$key]
        if ($value -is [switch] -or $value -is [bool]) {
            if ($value) { $parts += [string]$key }   # Boolesches Attribut
        }
        else {
            $parts += ('{0}="{1}"' -f $key, $value)
        }
    }
    if ($parts.Count -eq 0) { return '' }
    return ' ' + ($parts -join ' ')
}

<#
.SYNOPSIS
  Erzeugt ein HTML-Element ohne Inhalt (z. B. meta, link, input, br).
#>
function New-VoidHtmlElement {
    param(
        [Parameter(Mandatory)][string]$TagName,
        [Parameter()][hashtable]$Attributes = @{}
    )
    return '<{0}{1}>' -f $TagName, (Format-HtmlAttributes $Attributes)
}

<#
.SYNOPSIS
  Erzeugt ein HTML-Element mit Inhalt.
#>
function New-HtmlElement {
    param(
        [Parameter(Mandatory)][string]$TagName,
        [Parameter()][hashtable]$Attributes = @{},
        [Parameter()]$Content = ''
    )
    $inner = if ($Content -is [array]) { $Content -join "`n" } else { [string]$Content }
    return '<{0}{1}>{2}</{3}>' -f $TagName, (Format-HtmlAttributes $Attributes), $inner, $TagName
}

<#
.SYNOPSIS
  Erzeugt einen HTML-Kommentar.
#>
function New-HtmlComment {
    param([Parameter(Mandatory)][string]$Text)
    return '<!-- {0} -->' -f $Text
}

<#
.SYNOPSIS
  Erzeugt ein inline-SVG aus Elementbeschreibungen (Tag + Attribute).
#>
function New-Svg {
    param(
        [Parameter(Mandatory)][string]$ViewBox,
        [Parameter(Mandatory)][string]$Width,
        [Parameter(Mandatory)][string]$Height,
        [Parameter()][hashtable]$SvgAttributes = @{},
        [Parameter(Mandatory)][object[]]$Children
    )
    $attrs = @{
        viewBox = $ViewBox
        width  = $Width
        height = $Height
        fill   = 'none'
    }
    foreach ($key in $SvgAttributes.Keys) { $attrs[$key] = $SvgAttributes[$key] }
    $inner = ($Children | ForEach-Object {
        New-VoidHtmlElement -TagName $_[0] -Attributes $_[1]
    }) -join ''
    return New-HtmlElement -TagName 'svg' -Attributes $attrs -Content $inner
}

# ══════════════════════════════════════════════════════════════════════
# STYLESHEET (Inhalt des <style>-Elements)
# ═════════════════════════
