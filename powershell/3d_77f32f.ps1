#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "68ce8cc6a94d84f1f7fc8dbce261f25fb6aee4cbe9684a9cc278cc2769569fbf", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "powershell"}
# 3d.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Generates the 3d.css file with content structured via PowerShell.
.DESCRIPTION
    This script programmatically creates the CSS rules using PowerShell's object model,
    reflecting the structure and logic of the original CSS file. It outputs the result to a specified file.
.PARAMETER OutputPath
    The path where the generated CSS file will be saved.
.EXAMPLE
    .\generate-css.ps1 -OutputPath "./3d.css"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$OutputPath
)

# Define CSS content as objects to reflect structure
$cssRules = @()

# Root variables for light mode
$cssRules += ":root {"
$cssRules += "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;"
$cssRules += "  --ac:#6d5bd0; --buehne:#0e1420; --buehne-line:#1d2739;"
$cssRules += "  color-scheme: light;"
$cssRules += "}"

# Media query for dark mode
$cssRules += "@media (prefers-color-scheme: dark) {"
$cssRules += "  :root { --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;"
$cssRules += "         color-scheme: dark; }"
$cssRules += "}"

# Universal selector
$cssRules += "* { box-sizing:border-box }"

# Body styles
$cssRules += "body { margin:0; background:var(--bg); color:var(--text);"
$cssRules += "     font:15px/1.55 -apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif }"

# Wrap class
$cssRules += ".wrap { max-width:1240px; margin:0 auto; padding:34px 22px 60px }"

# Technik class
$cssRules += ".technik { font-size:12px; font-weight:700; letter-spacing:.1em; text-transform:uppercase;"
$cssRules += "         color:var(--ac); margin:0 0 10px }"

# Heading 1
$cssRules += "h1 { font-size:clamp(30px,5vw,52px); line-height:1.05; margin:0 0 14px; letter-spacing:-.03em }"

# Lede class
$cssRules += ".lede { font-size:16.5px; color:var(--muted); max-width:62ch; margin:0 0 26px }"

# Raster grid layout
$cssRules += ".raster { display:grid; grid-template-columns:minmax(0,1fr) 288px; gap:18px; align-items:start }"

# Media query for smaller screens
$cssRules += "@media (max-width:880px) { .raster { grid-template-columns:1fr } }"

# Buehne class
$cssRules += ".buehne { position:relative; background:var(--buehne); border-radius:14px; overflow:hidden;"
$cssRules += "        min-height:520px; aspect-ratio:16/11 }"

# Canvas inside buehne
$cssRules += ".buehne canvas { display:block; width:100%; height:100% }"

# Knoepfe class
$cssRules += ".knoepfe { position:absolute; top:14px; right:14px; display:flex; gap:8px; z-index:2 }"

# Button styles
$cssRules += "button { font:inherit; font-size:14px; font-weight:600; padding:9px 14px; border-radius:9px;"
$cssRules += "       border:1px solid var(--line); background:var(--panel); color:var(--text); cursor:pointer }"

$cssRules += "button:hover { border-color:var(--ac) }"

$cssRules += "button[aria-pressed='true'] { background:var(--ac); border-color:var(--ac); color:#fff }"

# Karte class
$cssRules += ".karte { background:var(--panel); border:1px solid var(--line); border-radius:14px; padding:20px }"

# Karte headings
$cssRules += ".karte h2 { font-size:11px; font-weight:700; letter-spacing:.09em; text-transform:uppercase;"
$cssRules += "          color:var(--muted); margin:0 0 12px }"

$cssRules += ".karte h3 { font-size:23px; margin:0 0 4px; letter-spacing:-.02em }"

# Sub heading in karte
$cssRules += ".karte .sub { color:var(--muted); margin:0 0 18px; font-size:14.5px }"

# Feld definition list
$cssRules += ".feld { border-top:1px solid var(--line); padding:12px 0 0; margin:0 0 12px }"

$cssRules += ".feld dt { font-size:11px; font-weight:700; letter-spacing:.08em; text-transform:uppercase;"
$cssRules += "         color:var(--muted); margin:0 0 3px }"

$cssRules += ".feld dd { margin:0; font-weight:600 }"

# Blaettern navigation
$cssRules += ".blaettern { display:flex; gap:8px; margin-top:16px }"

$cssRules += ".blaettern button { flex:1; text-align:center; line-height:1.25; padding:11px 8px }"

# Legende section
$cssRules += ".legende { display:flex; gap:22px; flex-wrap:wrap; margin:16px 0 0; font-size:13.5px; color:var(--muted) }"

$cssRules += ".legende span { display:inline-flex; align-items:center; gap:9px }"

# Strich element
$cssRules += ".strich { width:30px; height:0; border-top-width:3px; border-top-style:solid; display:inline-block }"

# Footer (Fuss)
$cssRules += ".fuss { margin:14px 0 0; font-size:13px; color:var(--muted); max-width:80ch }"

# Fehler message
$cssRules += ".fehler { padding:40px; text-align:center; color:var(--muted) }"

# Link styles
$cssRules += "a { color:var(--ac) }"

# Join all lines with newlines and write to file
$cssContent = $cssRules -join "`n"
Set-Content -Path $OutputPath -Value $cssContent -Encoding Utf8

Write-Host "CSS file successfully written to $OutputPath"
