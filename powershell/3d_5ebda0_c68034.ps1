#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "38ec0942a6ab61cc9b0203dbefcd4a0cd75b667a57841bddd668de8754ea5a50", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "powershell"}
# 3d_5ebda0.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_5ebda0.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Generates the 3d_5ebda0.css file from structured data.
.DESCRIPTION
    This script generates a CSS file by defining its structure and content programmatically,
    reflecting all styles and media queries from the original CSS source.
.PARAMETER OutputPath
    The path where the generated CSS file will be saved.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$OutputPath
)

# Define CSS content as a structured object
$cssRules = @(
    # Root variables
    ":root {
  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;
  --ac:#6d5bd0; --buehne:#0e1420; --buehne-line:#1d2739;
  color-scheme: light;
}",
    
    # Media query for dark mode
    "@media (prefers-color-scheme: dark){
  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
         color-scheme: dark; }
}",

    # Universal selector
    "*{box-sizing:border-box}",

    # Body style
    "body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.55 -apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif}",

    # Wrap container
    ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}",

    # Technik class
    ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
         color:var(--ac);margin:0 0 10px}",

    # Heading 1
    "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}",

    # Lede paragraph
    ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}",

    # Raster grid layout
    ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}",

    # Media query for smaller screens
    "@media (max-width:880px){ .raster{grid-template-columns:1fr} }",

    # Buehne stage area
    ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
        min-height:520px;aspect-ratio:16/11}",

    # Canvas inside buehne
    ".buehne canvas{display:block;width:100%;height:100%}",

    # Buttons container
    ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}",

    # Button styles
    "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}",

    # Hover state for buttons
    "button:hover{border-color:var(--ac)}",

    # Pressed button state
    "button[aria-pressed='true']{background:var(--ac);border-color:var(--ac);color:#fff}",

    # Card component
    ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}",

    # Card heading level 2
    ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin:0 0 12px}",

    # Card heading level 3
    ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}",

    # Subheading in card
    ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}",

    # Field definition list item
    ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}",

    # Term in field
    ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
         color:var(--muted);margin:0 0 3px}",

    # Description in field
    ".feld dd{margin:0;font-weight:650}",

    # Pagination controls
    ".blaettern{display:flex;gap:8px;margin-top:16px}",

    # Pagination buttons
    ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}",

    # Legend section
    ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}",

    # Legend items
    ".legende span{display:inline-flex;align-items:center;gap:9px}",

    # Line element in legend
    ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}",

    # Footer text
    ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}",

    # Error message
    ".fehler{padding:40px;text-align:center;color:var(--muted)}",

    # Link styling
    "a{color:var(--ac)}"
)

# Join all rules with line breaks
$cssContent = $cssRules -join "`n`n"

# Add header comments
$headerComment = @"
/* abstraction-provenance: {'artifact_sha256': 'b3690f4550f653ea3353aa8abe80e84390f2317f17e4c79709bb6f130450ae5f', 'source_sha256': '5ebda0c91861b9d8d2ae99f5398be5d1575d3455820afa453f98b6f6cb14312f', 'target_language': 'css'} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@Program-Derivation:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

"@

# Combine header and content
$outputContent = $headerComment + $cssContent

# Write to file
Set-Content -Path $OutputPath -Value $outputContent -Encoding Utf8

Write-Host "CSS file successfully written to $OutputPath"
