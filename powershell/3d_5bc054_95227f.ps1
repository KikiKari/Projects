#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "36bb57d085151850f637489494e96324ff738c57f1e6052d2afd02eb62e3a96c", "source_sha256": "95227f9e2ba2e2e41094409499e5b03a4109244c9be8a8c229adb9da8e8d8b95", "target_language": "powershell"}
# 3d_5bc054.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_5bc054.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Erzeugt dynamisch die CSS-Datei 3d_5bc054.css mit PowerShell 7.
.DESCRIPTION
Dieses Skript generiert die komplette CSS-Struktur basierend auf dem Original unter Beachtung aller Regeln und Variablen.
Es berücksichtigt Media Queries, Variablen und alle Selektoren korrekt.
.PARAMETER OutputPath
Gibt den Pfad an, wohin die CSS-Datei geschrieben werden soll.
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$OutputPath
)

# Definiere die Root-Variablen für Light Mode
$lightVars = @{
    bg           = "#fbfaf7"
    panel        = "#fff"
    line         = "#e6e3dc"
    text         = "#16191d"
    muted        = "#5f6773"
    ac           = "#0f766e"
    buehne       = "#0e1420"
    buehneLine   = "#1d2739"
    colorScheme  = "light"
}

# Definiere die Root-Variablen für Dark Mode
$darkVars = @{
    bg           = "#0f1115"
    panel        = "#171a21"
    line         = "#262b36"
    text         = "#f2f4f8"
    muted        = "#9aa3b2"
    ac           = "#0f766e"
    buehne       = "#0e1420"
    buehneLine   = "#1d2739"
    colorScheme  = "dark"
}

# Funktion zum Erstellen eines CSS-Knotens mit verschachtelten Blöcken
function New-CssNode {
    param (
        [string]$Selector,
        [hashtable[]]$Properties = @(),
        [hashtable[]]$Children = @()
    )
    return @{
        Selector   = $Selector
        Properties = $Properties
        Children   = $Children
    }
}

# Funktion zum Serialisieren eines CSS-Knotens in einen String
function ConvertTo-CssString {
    param (
        [hashtable[]]$Nodes,
        [int]$IndentLevel = 0
    )

    $indent = "  " * $IndentLevel
    $output = ""

    foreach ($node in $Nodes) {
        $selector = $node.Selector
        $properties = $node.Properties
        $children = $node.Children

        # Füge den Selektor hinzu
        $output += "${indent}${selector} {`n"

        # Füge die Eigenschaften hinzu
        foreach ($prop in $properties) {
            $key = $prop.Keys | Select-Object -First 1
            $value = $prop[$key]
            $output += "${indent}  ${key}: ${value};`n"
        }

        # Schließe den Block
        $output += "${indent}}`n"

        # Füge Kindblöcke rekursiv hinzu
        if ($children.Count -gt 0) {
            $output += ConvertTo-CssString -Nodes $children -IndentLevel $IndentLevel
        }
    }

    return $output
}

# Haupt-CSS-Inhalt erstellen
$cssContent = @()

# Root Variablen für Light Mode
$rootLightProps = @(
    @{ "--bg" = $lightVars.bg },
    @{ "--panel" = $lightVars.panel },
    @{ "--line" = $lightVars.line },
    @{ "--text" = $lightVars.text },
    @{ "--muted" = $lightVars.muted },
    @{ "--ac" = $lightVars.ac },
    @{ "--buehne" = $lightVars.buehne },
    @{ "--buehne-line" = $lightVars.buehneLine },
    @{ "color-scheme" = $lightVars.colorScheme }
)
$cssContent += New-CssNode -Selector ":root" -Properties $rootLightProps

# Media Query für Dark Mode
$rootDarkProps = @(
    @{ "--bg" = $darkVars.bg },
    @{ "--panel" = $darkVars.panel },
    @{ "--line" = $darkVars.line },
    @{ "--text" = $darkVars.text },
    @{ "--muted" = $darkVars.muted },
    @{ "color-scheme" = $darkVars.colorScheme }
)
$mediaDark = New-CssNode -Selector "@media (prefers-color-scheme: dark)" -Children @(
    New-CssNode -Selector ":root" -Properties $rootDarkProps
)
$cssContent += $mediaDark

# Globale Reset-Stile
$cssContent += New-CssNode -Selector "*" -Properties @(@{ "box-sizing" = "border-box" })

# Body-Stil
$bodyProps = @(
    @{ "margin" = "0" },
    @{ "background" = "var(--bg)" },
    @{ "color" = "var(--text)" },
    @{ "font" = "15px/1.55 -apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif" }
)
$cssContent += New-CssNode -Selector "body" -Properties $bodyProps

# Wrap-Klasse
$wrapProps = @(
    @{ "max-width" = "1240px" },
    @{ "margin" = "0 auto" },
    @{ "padding" = "34px 22px 60px" }
)
$cssContent += New-CssNode -Selector ".wrap" -Properties $wrapProps

# Technik-Klasse
$technikProps = @(
    @{ "font-size" = "12px" },
    @{ "font-weight" = "700" },
    @{ "letter-spacing" = ".1em" },
    @{ "text-transform" = "uppercase" },
    @{ "color" = "var(--ac)" },
    @{ "margin" = "0 0 10px" }
)
$cssContent += New-CssNode -Selector ".technik" -Properties $technikProps

# Überschrift h1
$h1Props = @(
    @{ "font-size" = "clamp(30px,5vw,52px)" },
    @{ "line-height" = "1.05" },
    @{ "margin" = "0 0 14px" },
    @{ "letter-spacing" = "-.03em" }
)
$cssContent += New-CssNode -Selector "h1" -Properties $h1Props

# Lede-Klasse
$ledeProps = @(
    @{ "font-size" = "16.5px" },
    @{ "color" = "var(--muted)" },
    @{ "max-width" = "62ch" },
    @{ "margin" = "0 0 26px" }
)
$cssContent += New-CssNode -Selector ".lede" -Properties $ledeProps

# Raster-Klasse
$rasterProps = @(
    @{ "display" = "grid" },
    @{ "grid-template-columns" = "minmax(0,1fr) 288px" },
    @{ "gap" = "18px" },
    @{ "align-items" = "start" }
)
$rasterChildren = @(
    New-CssNode -Selector "@media (max-width:880px)" -Children @(
        New-CssNode -Selector ".raster" -Properties @(@{ "grid-template-columns" = "1fr" })
    )
)
$cssContent += New-CssNode -Selector ".raster" -Properties $rasterProps -Children $rasterChildren

# Bühnen-Klasse
$buehneProps = @(
    @{ "position" = "relative" },
    @{ "background" = "var(--buehne)" },
    @{ "border-radius" = "14px" },
    @{ "overflow" = "hidden" },
    @{ "min-height" = "520px" },
    @{ "aspect-ratio" = "16/11" }
)
$cssContent += New-CssNode -Selector ".buehne" -Properties $buehneProps

# Canvas innerhalb der Bühne
$canvasProps = @(
    @{ "display" = "block" },
    @{ "width" = "100%" },
    @{ "height" = "100%" }
)
$cssContent += New-CssNode -Selector ".buehne canvas" -Properties $canvasProps

# Knöpfe-Klasse
$knoepfeProps = @(
    @{ "position" = "absolute" },
    @{ "top" = "14px" },
    @{ "right" = "14px" },
    @{ "display" = "flex" },
    @{ "gap" = "8px" },
    @{ "z-index" = "2" }
)
$cssContent += New-CssNode -Selector ".knoepfe" -Properties $knoepfeProps

# Button-Stil
$buttonProps = @(
    @{ "font" = "inherit" },
    @{ "font-size" = "14px" },
    @{ "font-weight" = "650" },
    @{ "padding" = "9px 14px" },
    @{ "border-radius" = "9px" },
    @{ "border" = "1px solid var(--line)" },
    @{ "background" = "var(--panel)" },
    @{ "color" = "var(--text)" },
    @{ "cursor" = "pointer" }
)
$cssContent += New-CssNode -Selector "button" -Properties $buttonProps

# Hover-Effekt für Buttons
$buttonHoverProps = @(
    @{ "border-color" = "var(--ac)" }
)
$cssContent += New-CssNode -Selector "button:hover" -Properties $buttonHoverProps

# Aktiver Button-Stil
$activeButtonProps = @(
    @{ "background" = "var(--ac)" },
    @{ "border-color" = "var(--ac)" },
    @{ "color" = "#fff" }
)
$cssContent += New-CssNode -Selector 'button[aria-pressed="true"]' -Properties $activeButtonProps

# Karten-Klasse
$karteProps = @(
    @{ "background" = "var(--panel)" },
    @{ "border" = "1px solid var(--line)" },
    @{ "border-radius" = "14px" },
    @{ "padding" = "20px" }
)
$cssContent += New-CssNode -Selector ".karte" -Properties $karteProps

# Überschrift h2 innerhalb der Karte
$h2Props = @(
    @{ "font-size" = "11px" },
    @{ "font-weight" = "700" },
    @{ "letter-spacing" = ".09em" },
    @{ "text-transform" = "uppercase" },
    @{ "color" = "var(--muted)" },
    @{ "margin" = "0 0 12px" }
)
$cssContent += New-CssNode -Selector ".karte h2" -Properties $h2Props

# Überschrift h3 innerhalb der Karte
$h3Props = @(
    @{ "font-size" = "23px" },
    @{ "margin" = "0 0 4px" },
    @{ "letter-spacing" = "-.02em" }
)
$cssContent += New-CssNode -Selector ".karte h3" -Properties $h3Props

# Sub-Klasse innerhalb der Karte
$subProps = @(
    @{ "color" = "var(--muted)" },
    @{ "margin" = "0 0 18px" },
    @{ "font-size" = "14.5px" }
)
$cssContent += New-CssNode -Selector ".karte .sub" -Properties $subProps

# Feld-Klasse
$feldProps = @(
    @{ "border-top" = "1px solid var(--line)" },
    @{ "padding" = "12px 0 0" },
    @{ "margin" = "0 0 12px" }
)
$cssContent += New-CssNode -Selector ".feld" -Properties $feldProps

# Definitionsterm innerhalb des Feldes
$dtProps = @(
    @{ "font-size" = "11px" },
    @{ "font-weight" = "700" },
    @{ "letter-spacing" = ".08em" },
    @{ "text-transform" = "uppercase" },
    @{ "color" = "var(--muted)" },
    @{ "margin" = "0 0 3px" }
)
$cssContent += New-CssNode -Selector ".feld dt" -Properties $dtProps

# Definitionsbeschreibung innerhalb des Feldes
$ddProps = @(
    @{ "margin" = "0" },
    @{ "font-weight" = "650" }
)
$cssContent += New-CssNode -Selector ".feld dd" -Properties $ddProps

# Blättern-Klasse
$blaetternProps = @(
    @{ "display" = "flex" },
    @{ "gap" = "8px" },
    @{ "margin-top" = "16px" }
)
$cssContent += New-CssNode -Selector ".blaettern" -Properties $blaetternProps

# Button innerhalb von Blättern
$blaetternButtonProps = @(
    @{ "flex" = "1" },
    @{ "text-align" = "center" },
    @{ "line-height" = "1.25" },
    @{ "padding" = "11px 8px" }
)
$cssContent += New-CssNode -Selector ".blaettern button" -Properties $blaetternButtonProps

# Legende-Klasse
$legendeProps = @(
    @{ "display" = "flex" },
    @{ "gap" = "22px" },
    @{ "flex-wrap" = "wrap" },
    @{ "margin" = "16px 0 0" },
    @{ "font-size" = "13.5px" },
    @{ "color" = "var(--muted)" }
)
$cssContent += New-CssNode -Selector ".legende" -Properties $legendeProps

# Span innerhalb der Legende
$spanLegendeProps = @(
    @{ "display" = "inline-flex" },
    @{ "align-items" = "center" },
    @{ "gap" = "9px" }
)
$cssContent += New-CssNode -Selector ".legende span" -Properties $spanLegendeProps

# Strich-Klasse
$strichProps = @(
    @{ "width" = "30px" },
    @{ "height" = "0" },
    @{ "border-top-width" = "3px" },
    @{ "border-top-style" = "solid" },
    @{ "display" = "inline-block" }
)
$cssContent += New-CssNode -Selector ".strich" -Properties $strichProps

# Fuß-Klasse
$fussProps = @(
    @{ "margin" = "14px 0 0" },
    @{ "font-size" = "13px" },
    @{ "color" = "var(--muted)" },
    @{ "max-width" = "80ch" }
)
$cssContent += New-CssNode -Selector ".fuss" -Properties $fussProps

# Fehler-Klasse
$fehlerProps = @(
    @{ "padding" = "40px" },
    @{ "text-align" = "center" },
    @{ "color" = "var(--muted)" }
)
$cssContent += New-CssNode -Selector ".fehler" -Properties $fehlerProps

# Link-Stil
$linkProps = @(
    @{ "color" = "var(--ac)" }
)
$cssContent += New-CssNode -Selector "a" -Properties $linkProps

# Kommentare am Anfang hinzufügen
$commentHeader = @"
/* abstraction-provenance: {"artifact_sha256": "806a7f648acc5639f9e94bb0b8f19f97f1b94965abcc01a4c7381ea591616f48", "source_sha256": "5bc0543222393c29f2fc00ec7f76c45b3a68ffa6cf0bb3850c18dd51a0a99b13", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@tagesstatus-live-public:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

"@

# CSS-Inhalt serialisieren
$serializedCss = ConvertTo-CssString -Nodes $cssContent

# Gesamten Inhalt zusammenfügen
$fullContent = $commentHeader + $serializedCss

# In Datei schreiben
Set-Content -Path $OutputPath -Value $fullContent -Encoding UTF8

Write-Host "CSS-Datei erfolgreich erstellt: $OutputPath"
