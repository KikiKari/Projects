#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c5a7ae72b53a9eee7156ce48f48c8cc0f11b4bd4c3a3ef6572b914d4c773be07", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "powershell"}
# 3d_b9a6d1.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory=$true)]
    [string]$OutputPath
)

# Funktion zum Erstellen eines CSS-Regelobjekts
function New-CssRule {
    param(
        [string]$Selector,
        [hashtable]$Properties
    )
    return @{
        Selector = $Selector
        Properties = $Properties
    }
}

# Funktion zum Konvertieren eines CSS-Regelobjekts in einen String
function ConvertTo-CssString {
    param(
        [array]$Rules
    )
    
    $output = @()
    foreach ($rule in $Rules) {
        $output += "$($rule.Selector){"
        foreach ($prop in $rule.Properties.GetEnumerator()) {
            $output += "  $($prop.Key):$($prop.Value);"
        }
        $output += "}"
        $output += ""
    }
    return ($output -join "`n")
}

# Kommentare als Array
$comments = @(
    "/* abstraction-provenance: {""artifact_sha256"": ""44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a"", ""source_sha256"": ""b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3"", ""target_language"": ""css""} */",
    "/* 3d.html — portiert nach css */",
    "/* Quelle: html, Projects@clawhub:public/3d.html */",
    "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"
)

# Root-Variablen
$rootRules = @(
    New-CssRule ":root" @{
        "--bg" = "#fbfaf7"
        "--panel" = "#fff"
        "--line" = "#e6e3dc"
        "--text" = "#16191d"
        "--muted" = "#5f6773"
        "--ac" = "#f5654a"
        "--buehne" = "#0e1420"
        "--buehne-line" = "#1d2739"
        "color-scheme" = "light"
    }
)

# Media Query für Dark Mode
$darkModeRules = @(
    New-CssRule ":root" @{
        "--bg" = "#0f1115"
        "--panel" = "#171a21"
        "--line" = "#262b36"
        "--text" = "#f2f4f8"
        "--muted" = "#9aa3b2"
        "color-scheme" = "dark"
    }
)

# Universelle Regel
$universalRule = @(
    New-CssRule "*" @{
        "box-sizing" = "border-box"
    }
)

# Body-Regeln
$bodyRules = @(
    New-CssRule "body" @{
        "margin" = "0"
        "background" = "var(--bg)"
        "color" = "var(--text)"
        "font" = "15px/1.55 -apple-system,BlinkMacSystemFont,""Segoe UI"",Roboto,sans-serif"
    }
)

# Wrap-Regeln
$wrapRules = @(
    New-CssRule ".wrap" @{
        "max-width" = "1240px"
        "margin" = "0 auto"
        "padding" = "34px 22px 60px"
    }
)

# Technik-Regeln
$technikRules = @(
    New-CssRule ".technik" @{
        "font-size" = "12px"
        "font-weight" = "700"
        "letter-spacing" = ".1em"
        "text-transform" = "uppercase"
        "color" = "var(--ac)"
        "margin" = "0 0 10px"
    }
)

# Überschrift-Regeln
$h1Rules = @(
    New-CssRule "h1" @{
        "font-size" = "clamp(30px,5vw,52px)"
        "line-height" = "1.05"
        "margin" = "0 0 14px"
        "letter-spacing" = "-.03em"
    }
)

# Lede-Regeln
$ledeRules = @(
    New-CssRule ".lede" @{
        "font-size" = "16.5px"
        "color" = "var(--muted)"
        "max-width" = "62ch"
        "margin" = "0 0 26px"
    }
)

# Raster-Regeln
$rasterRules = @(
    New-CssRule ".raster" @{
        "display" = "grid"
        "grid-template-columns" = "minmax(0,1fr) 288px"
        "gap" = "18px"
        "align-items" = "start"
    }
)

# Media Query für kleine Bildschirme
$smallScreenRules = @(
    New-CssRule ".raster" @{
        "grid-template-columns" = "1fr"
    }
)

# Bühnen-Regeln
$buehneRules = @(
    New-CssRule ".buehne" @{
        "position" = "relative"
        "background" = "var(--buehne)"
        "border-radius" = "14px"
        "overflow" = "hidden"
        "min-height" = "520px"
        "aspect-ratio" = "16/11"
    }
)

# Canvas-Regeln
$canvasRules = @(
    New-CssRule ".buehne canvas" @{
        "display" = "block"
        "width" = "100%"
        "height" = "100%"
    }
)

# Knopf-Container-Regeln
$knoepfeRules = @(
    New-CssRule ".knoepfe" @{
        "position" = "absolute"
        "top" = "14px"
        "right" = "14px"
        "display" = "flex"
        "gap" = "8px"
        "z-index" = "2"
    }
)

# Button-Regeln
$buttonRules = @(
    New-CssRule "button" @{
        "font" = "inherit"
        "font-size" = "14px"
        "font-weight" = "650"
        "padding" = "9px 14px"
        "border-radius" = "9px"
        "border" = "1px solid var(--line)"
        "background" = "var(--panel)"
        "color" = "var(--text)"
        "cursor" = "pointer"
    }
)

# Hover-Regeln für Buttons
$buttonHoverRules = @(
    New-CssRule "button:hover" @{
        "border-color" = "var(--ac)"
    }
)

# Aktiver Button-Regeln
$activeButtonRules = @(
    New-CssRule "button[aria-pressed=`"true`"]" @{
        "background" = "var(--ac)"
        "border-color" = "var(--ac)"
        "color" = "#fff"
    }
)

# Karten-Regeln
$karteRules = @(
    New-CssRule ".karte" @{
        "background" = "var(--panel)"
        "border" = "1px solid var(--line)"
        "border-radius" = "14px"
        "padding" = "20px"
    }
)

# Kartenüberschriften
$karteH2Rules = @(
    New-CssRule ".karte h2" @{
        "font-size" = "11px"
        "font-weight" = "700"
        "letter-spacing" = ".09em"
        "text-transform" = "uppercase"
        "color" = "var(--muted)"
        "margin" = "0 0 12px"
    }
)

$karteH3Rules = @(
    New-CssRule ".karte h3" @{
        "font-size" = "23px"
        "margin" = "0 0 4px"
        "letter-spacing" = "-.02em"
    }
)

$karteSubRules = @(
    New-CssRule ".karte .sub" @{
        "color" = "var(--muted)"
        "margin" = "0 0 18px"
        "font-size" = "14.5px"
    }
)

# Feld-Regeln
$feldRules = @(
    New-CssRule ".feld" @{
        "border-top" = "1px solid var(--line)"
        "padding" = "12px 0 0"
        "margin" = "0 0 12px"
    }
)

$feldDtRules = @(
    New-CssRule ".feld dt" @{
        "font-size" = "11px"
        "font-weight" = "700"
        "letter-spacing" = ".08em"
        "text-transform" = "uppercase"
        "color" = "var(--muted)"
        "margin" = "0 0 3px"
    }
)

$feldDdRules = @(
    New-CssRule ".feld dd" @{
        "margin" = "0"
        "font-weight" = "650"
    }
)

# Blättern-Regeln
$blaetternRules = @(
    New-CssRule ".blaettern" @{
        "display" = "flex"
        "gap" = "8px"
        "margin-top" = "16px"
    }
)

$blaetternButtonRules = @(
    New-CssRule ".blaettern button" @{
        "flex" = "1"
        "text-align" = "center"
        "line-height" = "1.25"
        "padding" = "11px 8px"
    }
)

# Legenden-Regeln
$legendeRules = @(
    New-CssRule ".legende" @{
        "display" = "flex"
        "gap" = "22px"
        "flex-wrap" = "wrap"
        "margin" = "16px 0 0"
        "font-size" = "13.5px"
        "color" = "var(--muted)"
    }
)

$legendeSpanRules = @(
    New-CssRule ".legende span" @{
        "display" = "inline-flex"
        "align-items" = "center"
        "gap" = "9px"
    }
)

$strichRules = @(
    New-CssRule ".strich" @{
        "width" = "30px"
        "height" = "0"
        "border-top-width" = "3px"
        "border-top-style" = "solid"
        "display" = "inline-block"
    }
)

# Fuß-Regeln
$fussRules = @(
    New-CssRule ".fuss" @{
        "margin" = "14px 0 0"
        "font-size" = "13px"
        "color" = "var(--muted)"
        "max-width" = "80ch"
    }
)

# Fehler-Regeln
$fehlerRules = @(
    New-CssRule ".fehler" @{
        "padding" = "40px"
        "text-align" = "center"
        "color" = "var(--muted)"
    }
)

# Link-Regeln
$linkRules = @(
    New-CssRule "a" @{
        "color" = "var(--ac)"
    }
)

# Zusammenstellen aller Regeln
$allRules = @(
    $rootRules
    $universalRule
    $bodyRules
    $wrapRules
    $technikRules
    $h1Rules
    $ledeRules
    $rasterRules
    $buehneRules
    $canvasRules
    $knoepfeRules
    $buttonRules
    $buttonHoverRules
    $activeButtonRules
    $karteRules
    $karteH2Rules
    $karteH3Rules
    $karteSubRules
    $feldRules
    $feldDtRules
    $feldDdRules
    $blaetternRules
    $blaetternButtonRules
    $legendeRules
    $legendeSpanRules
    $strichRules
    $fussRules
    $fehlerRules
    $linkRules
)

# CSS-Inhalt erstellen
$cssContent = ($comments -join "`n") + "`n`n" +
              (ConvertTo-CssString $rootRules) + "`n" +
              "@media (prefers-color-scheme: dark){" + "`n" +
              (ConvertTo-CssString $darkModeRules).Replace("`n", "`n  ") + "`n" +
              "}`n`n" +
              (ConvertTo-CssString $universalRule) + "`n" +
              (ConvertTo-CssString $bodyRules) + "`n" +
              (ConvertTo-CssString $wrapRules) + "`n" +
              (ConvertTo-CssString $technikRules) + "`n" +
              (ConvertTo-CssString $h1Rules) + "`n" +
              (ConvertTo-CssString $ledeRules) + "`n" +
              (ConvertTo-CssString $rasterRules) + "`n" +
              "@media (max-width:880px){ " + "`n" +
              (ConvertTo-CssString $smallScreenRules).Replace("`n", "`n  ") + "`n" +
              "}`n`n" +
              (ConvertTo-CssString $buehneRules) + "`n" +
              (ConvertTo-CssString $canvasRules) + "`n" +
              (ConvertTo-CssString $knoepfeRules) + "`n" +
              (ConvertTo-CssString $buttonRules) + "`n" +
              (ConvertTo-CssString $buttonHoverRules) + "`n" +
              (ConvertTo-CssString $activeButtonRules) + "`n" +
              (ConvertTo-CssString $karteRules) + "`n" +
              (ConvertTo-CssString $karteH2Rules) + "`n" +
              (ConvertTo-CssString $karteH3Rules) + "`n" +
              (ConvertTo-CssString $karteSubRules) + "`n" +
              (ConvertTo-CssString $feldRules) + "`n" +
              (ConvertTo-CssString $feldDtRules) + "`n" +
              (ConvertTo-CssString $feldDdRules) + "`n" +
              (ConvertTo-CssString $blaetternRules) + "`n" +
              (ConvertTo-CssString $blaetternButtonRules) + "`n" +
              (ConvertTo-CssString $legendeRules) + "`n" +
              (ConvertTo-CssString $legendeSpanRules) + "`n" +
              (ConvertTo-CssString $strichRules) + "`n" +
              (ConvertTo-CssString $fussRules) + "`n" +
              (ConvertTo-CssString $fehlerRules) + "`n" +
              (ConvertTo-CssString $linkRules)

# In Datei schreiben
Set-Content -Path $OutputPath -Value $cssContent.Trim()

Write-Host "CSS file successfully written to $OutputPath"
