#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f30d418e0806c4e43ad65d3ea05e65ebefadcd80446f1fda09e74f283c7637a1", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "powershell"}
# 3d_8fe323.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_8fe323.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Generates the 3d_8fe323.css file dynamically using PowerShell.
.DESCRIPTION
    This script creates a CSS file with embedded metadata and styling rules
    originally from an HTML abstraction project. It supports writing to a specified
    output path passed as a parameter.
.PARAMETER OutputPath
    The file path where the generated CSS will be saved.
.EXAMPLE
    .\generate-css.ps1 -OutputPath "output.css"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$OutputPath
)

# Define CSS content parts
$metadataComment = @'
/* abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@abstractions:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

'@

$rootLight = ":root{`n  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;`n  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;`n  color-scheme: light;`n}`n"

$mediaDark = '@media (prefers-color-scheme: dark){`n  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;`n         color-scheme: dark; }`n}`n'

$universalReset = "*{box-sizing:border-box}`n"

$bodyStyle = "body{margin:0;background:var(--bg);color:var(--text);`n     font:15px/1.55 -apple-system,BlinkMacSystemFont,`"Segoe UI`",Roboto,sans-serif}`n"

$wrapClass = ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}`n"

$technikClass = '.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;`n         color:var(--ac);margin:0 0 10px}`n'

$h1Style = 'h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}`n'

$ledeClass = '.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}`n'

$rasterGrid = '.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}`n'

$rasterMediaQuery = '@media (max-width:880px){ .raster{grid-template-columns:1fr} }`n'

$buehneDiv = '.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;`n        min-height:520px;aspect-ratio:16/11}`n'

$buehneCanvas = '.buehne canvas{display:block;width:100%;height:100%}`n'

$knoepfeBar = '.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}`n'

$buttonStyle = 'button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;`n       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}`n'

$buttonHover = 'button:hover{border-color:var(--ac)}`n'

$buttonPressed = 'button[aria-pressed=`"true`"]{background:var(--ac);border-color:var(--ac);color:#fff}`n'

$karteBox = '.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}`n'

$karteH2 = '.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;`n          color:var(--muted);margin:0 0 12px}`n'

$karteH3 = '.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}`n'

$karteSub = '.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}`n'

$feldDl = '.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}`n'

$feldDt = '.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;`n         color:var(--muted);margin:0 0 3px}`n'

$feldDd = '.feld dd{margin:0;font-weight:650}`n'

$blaetternNav = '.blaettern{display:flex;gap:8px;margin-top:16px}`n'

$blaetternButtons = '.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}`n'

$legendeBox = '.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}`n'

$legendeSpan = '.legende span{display:inline-flex;align-items:center;gap:9px}`n'

$strichElement = '.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}`n'

$fussNote = '.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}`n'

$fehlerBox = '.fehler{padding:40px;text-align:center;color:var(--muted)}`n'

$linkStyle = 'a{color:var(--ac)}`n'

# Combine all CSS parts into one string
$fullCSSContent = "$metadataComment$rootLight$mediaDark$universalReset$bodyStyle$wrapClass$technikClass$h1Style$ledeClass$rasterGrid$rasterMediaQuery$buehneDiv$buehneCanvas$knoepfeBar$buttonStyle$buttonHover$buttonPressed$karteBox$karteH2$karteH3$karteSub$feldDl$feldDt$feldDd$blaetternNav$blaetternButtons$legendeBox$legendeSpan$strichElement$fussNote$fehlerBox$linkStyle"

# Write the final CSS content to the specified output path
Set-Content -Path $OutputPath -Value $fullCSSContent -Encoding Utf8

Write-Host "CSS file successfully written to: $OutputPath"
