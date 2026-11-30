#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "04b67cd173ccb0dee9e3921492f5c00ca2ff59a41a6d1534300ee5b93fda7aa8", "source_sha256": "0a544f696fa6adcfd2abc921a34651e3da8c00330caa5cc5c57bf5db23a967c0", "target_language": "powershell"}
# 3d_948857.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/3d_948857.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory=$true)]
    [string]$OutputPath
)

# Define CSS content as a here-string
$cssContent = @'
:root {
  --bg: #fbfaf7;
  --panel: #fff;
  --line: #e6e3dc;
  --text: #16191d;
  --muted: #5f6773;
  --ac: #fe2c55;
  --buehne: #0e1420;
  --buehne-line: #1d2739;
  color-scheme: light;
}

@media (prefers-color-scheme: dark) {
  :root {
    --bg: #0f1115;
    --panel: #171a21;
    --line: #262b36;
    --text: #f2f4f8;
    --muted: #9aa3b2;
    color-scheme: dark;
  }
}

* {
  box-sizing: border-box;
}

body {
  margin: 0;
  background: var(--bg);
  color: var(--text);
  font: 15px/1.55 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
}

.wrap {
  max-width: 1240px;
  margin: 0 auto;
  padding: 34px 22px 60px;
}

.technik {
  font-size: 12px;
  font-weight: 700;
  letter-spacing: 0.1em;
  text-transform: uppercase;
  color: var(--ac);
  margin: 0 0 10px;
}

h1 {
  font-size: clamp(30px, 5vw, 52px);
  line-height: 1.05;
  margin: 0 0 14px;
  letter-spacing: -0.03em;
}

.lede {
  font-size: 16.5px;
  color: var(--muted);
  max-width: 62ch;
  margin: 0 0 26px;
}

.raster {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 288px;
  gap: 18px;
  align-items: start;
}

@media (max-width: 880px) {
  .raster {
    grid-template-columns: 1fr;
  }
}

.buehne {
  position: relative;
  background: var(--buehne);
  border-radius: 14px;
  overflow: hidden;
  min-height: 520px;
  aspect-ratio: 16/11;
}

.buehne canvas {
  display: block;
  width: 100%;
  height: 100%;
}

.knoepfe {
  position: absolute;
  top: 14px;
  right: 14px;
  display: flex;
  gap: 8px;
  z-index: 2;
}

button {
  font: inherit;
  font-size: 14px;
  font-weight: 650;
  padding: 9px 14px;
  border-radius: 9px;
  border: 1px solid var(--line);
  background: var(--panel);
  color: var(--text);
  cursor: pointer;
}

button:hover {
  border-color: var(--ac);
}

button[aria-pressed="true"] {
  background: var(--ac);
  border-color: var(--ac);
  color: #fff;
}

.karte {
  background: var(--panel);
  border: 1px solid var(--line);
  border-radius: 14px;
  padding: 20px;
}

.karte h2 {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.09em;
  text-transform: uppercase;
  color: var(--muted);
  margin: 0 0 12px;
}

.karte h3 {
  font-size: 23px;
  margin: 0 0 4px;
  letter-spacing: -0.02em;
}

.karte .sub {
  color: var(--muted);
  margin: 0 0 18px;
  font-size: 14.5px;
}

.feld {
  border-top: 1px solid var(--line);
  padding: 12px 0 0;
  margin: 0 0 12px;
}

.feld dt {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--muted);
  margin: 0 0 3px;
}

.feld dd {
  margin: 0;
  font-weight: 650;
}

.blaettern {
  display: flex;
  gap: 8px;
  margin-top: 16px;
}

.blaettern button {
  flex: 1;
  text-align: center;
  line-height: 1.25;
  padding: 11px 8px;
}

.legende {
  display: flex;
  gap: 22px;
  flex-wrap: wrap;
  margin: 16px 0 0;
  font-size: 13.5px;
  color: var(--muted);
}

.legende span {
  display: inline-flex;
  align-items: center;
  gap: 9px;
}

.strich {
  width: 30px;
  height: 0;
  border-top-width: 3px;
  border-top-style: solid;
  display: inline-block;
}

.fuss {
  margin: 14px 0 0;
  font-size: 13px;
  color: var(--muted);
  max-width: 80ch;
}

.fehler {
  padding: 40px;
  text-align: center;
  color: var(--muted);
}

a {
  color: var(--ac);
}
'@

# Write the CSS content to the specified output file
Set-Content -Path $OutputPath -Value $cssContent -Encoding UTF8

Write-Host "CSS file has been generated at: $OutputPath"
