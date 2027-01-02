#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "08324dbff8d0314d77dd808c362c5a62e8c53d11b82ce972ce1f2e4341ad82d9", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "powershell"}
# viewer_5570a0.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

param(
    [string]$OutputPath = "viewer_5570a0.css"
)

# Generate the CSS content programmatically
function Get-ViewerCSS {
    $css = @()
    $css += "/* abstraction-provenance: {`"artifact_sha256`": `"c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320`", `"source_sha256`": `"5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14`", `"target_language`": `"css`"} */"
    $css += "/* viewer.html — portiert nach css */"
    $css += "/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */"
    $css += "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */"
    $css += ""
    $css += ":root{"
    $css += "  --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;"
    $css += "  --tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;"
    $css += "  color-scheme: dark;"
    $css += "}"
    $css += "@media (prefers-color-scheme: light){"
    $css += "  :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }"
    $css += "}"
    $css += "*{box-sizing:border-box}"
    $css += "body{margin:0;background:var(--bg);color:var(--text);"
    $css += "     font:15px/1.5 -apple-system,BlinkMacSystemFont,`"Segoe UI`",Roboto,sans-serif}"
    $css += ".wrap{max-width:1180px;margin:0 auto;padding:16px}"
    $css += "header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:12px}"
    $css += "h1{font-size:17px;margin:0;font-weight:650}"
    $css += ".badge{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;font-weight:700;"
    $css += "       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}"
    $css += ".badge.live{background:var(--tt);color:#fff}"
    $css += ".badge .dot{width:6px;height:6px;border-radius:50%;background:currentColor}"
    $css += ".badge.live .dot{animation:pulse 1.6s infinite}"
    $css += "@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}"
    $css += "input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);"
    $css += "                    background:var(--card);color:var(--text);padding:9px 12px}"
    $css += "input{min-width:220px}"
    $css += "button{cursor:pointer;font-weight:600}"
    $css += "button.primary{background:var(--tt);border-color:var(--tt);color:#fff}"
    $css += ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:10px}"
    $css += ".grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(280px,1fr);gap:14px}"
    $css += "@media (max-width:900px){ .grid{grid-template-columns:1fr} }"
    $css += ".card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}"
    $css += ".player{position:relative;width:100%;aspect-ratio:9/16;max-height:80vh;background:#000;"
    $css += "        border-radius:12px;overflow:hidden;border:1px solid var(--line)}"
    $css += ".player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}"
    $css += ".ph{position:absolute;inset:0;display:flex;flex-direction:column;gap:10px;"
    $css += "    align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:26px}"
    $css += "h2{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);"
    $css += "   margin:0 0 8px;font-weight:650}"
    $css += ".meta{color:var(--muted);font-size:13px}"
    $css += ".strong{color:var(--text);font-weight:600}"
    $css += ".stream{display:flex;gap:10px;padding:6px 0;border-bottom:1px solid var(--line);font-size:13px}"
    $css += ".stream:last-child{border-bottom:0}"
    $css += ".stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}"
    $css += ".stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}"
    $css += ".stream.now{color:var(--tt);font-weight:650}"
    $css += ".hint{font-size:12.5px;color:var(--muted);line-height:1.45;margin-top:10px}"
    $css += "a{color:var(--tt)} a:hover{text-decoration:underline}"
    $css += "code{background:rgba(127,127,127,.15);padding:1px 5px;border-radius:4px;font-size:12.5px;"
    $css += "     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}"

    return $css -join "`n"
}

# Generate the CSS
$cssContent = Get-ViewerCSS

# Ensure the output directory exists
$directory = Split-Path $OutputPath -Parent
if ($directory -and -not (Test-Path $directory)) {
    New-Item -ItemType Directory -Path $directory | Out-Null
}

# Write the CSS to the specified file
$cssContent | Set-Content -Path $OutputPath -Encoding UTF8 -NoNewline
