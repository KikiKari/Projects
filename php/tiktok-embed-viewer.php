<?php
// abstraction-provenance: {"artifact_sha256": "1fc8b250a04437d96fba2d06d493a37f8495748760138807dad4a7b350ee0f85", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "php"}
// tiktok-embed-viewer.css — portiert nach php
// Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
function generateCSS($outputFile = null) {
    $cssVariables = [
        'dark' => [
            '--bg' => '#0f1115',
            '--card' => '#171a21',
            '--line' => '#262b36',
            '--text' => '#f2f4f8',
            '--muted' => '#9aa3b2',
            '--accent' => '#25f4ee',
            '--accent2' => '#fe2c55',
            '--ok' => '#22c55e',
            '--off' => '#6b7280'
        ],
        'light' => [
            '--bg' => '#f6f7f9',
            '--card' => '#fff',
            '--line' => '#e3e6ea',
            '--text' => '#16191d',
            '--muted' => '#6b7280'
        ]
    ];

    $css = "/* abstraction-provenance: {\"artifact_sha256\": \"bfde9f0eb82297708981cc80ed4b76c79832035e1a0b424619cf99b89f43d7a3\", \"source_sha256\": \"acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3\", \"target_language\": \"css\"} */\n";
    $css .= "/* tiktok-embed-viewer.html — portiert nach css */\n";
    $css .= "/* Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html */\n";
    $css .= "/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n";

    // Root styles for dark theme
    $css .= ":root{\n";
    foreach ($cssVariables['dark'] as $var => $value) {
        $css .= "  {$var}:{$value};\n";
    }
    $css .= "  color-scheme: dark;\n";
    $css .= "}\n";

    // Media query for light theme
    $css .= "@media (prefers-color-scheme: light){\n";
    $css .= "  :root{";
    foreach ($cssVariables['light'] as $var => $value) {
        $css .= " {$var}:{$value};";
    }
    $css .= " }\n";
    $css .= "}\n";

    // Universal selector
    $css .= "*{box-sizing:border-box}\n";

    // Body styles
    $css .= "body{margin:0;background:var(--bg);color:var(--text);\n";
    $css .= "     font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n";

    // Layout classes
    $css .= ".wrap{max-width:1120px;margin:0 auto;padding:16px}\n";
    $css .= "header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px}\n";
    $css .= "h1{font-size:17px;margin:0;font-weight:650}\n";

    // Badge styles
    $css .= ".badge{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:700;\n";
    $css .= "       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}\n";
    $css .= ".badge.live{background:var(--accent2);color:#fff}\n";
    $css .= ".badge .dot{width:7px;height:7px;border-radius:50%;background:currentColor}\n";
    $css .= ".badge.live .dot{animation:pulse 1.6s infinite}\n";

    // Keyframes
    $css .= "@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}\n";

    // Form elements
    $css .= "input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);\n";
    $css .= "                    background:var(--card);color:var(--text);padding:8px 11px}\n";
    $css .= "button{cursor:pointer;font-weight:600}\n";
    $css .= "button.primary{background:var(--accent2);border-color:var(--accent2);color:#fff}\n";

    // Layout helpers
    $css .= ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:12px}\n";
    $css .= ".grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:14px}\n";

    // Responsive grid
    $css .= "@media (max-width:860px){ .grid{grid-template-columns:1fr} }\n";

    // Card component
    $css .= ".card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}\n";

    // Player component
    $css .= ".player{position:relative;width:100%;aspect-ratio:9/16;max-height:78vh;background:#000;\n";
    $css .= "        border-radius:12px;overflow:hidden;border:1px solid var(--line)}\n";
    $css .= ".player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}\n";

    // Placeholder
    $css .= ".placeholder{position:absolute;inset:0;display:flex;flex-direction:column;gap:8px;\n";
    $css .= "             align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:24px}\n";

    // Typography
    $css .= "h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);\n";
    $css .= "   margin:0 0 8px;font-weight:600}\n";
    $css .= ".meta{color:var(--muted);font-size:13px}\n";

    // Stream list
    $css .= ".stream{display:flex;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:13.5px}\n";
    $css .= ".stream:last-child{border-bottom:0}\n";
    $css .= ".stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}\n";
    $css .= ".stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\n";
    $css .= ".stream.now{color:var(--accent2);font-weight:600}\n";

    // Note and links
    $css .= ".note{font-size:12.5px;color:var(--muted);margin-top:10px;line-height:1.45}\n";
    $css .= "a{color:var(--accent2)} a:hover{text-decoration:underline}\n";

    // Error message
    $css .= ".err{background:#3a1d22;border:1px solid #5c2a33;color:#ffb4c0;padding:9px 12px;\n";
    $css .= "     border-radius:8px;font-size:13px;margin-bottom:10px}\n";

    // Light theme error message
    $css .= "@media (prefers-color-scheme: light){ .err{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c} }\n";

    if ($outputFile) {
        file_put_contents($outputFile, $css);
    }

    return $css;
}

// Wenn das Skript direkt aufgerufen wird, generiere die CSS-Datei
if (basename(__FILE__) === basename($_SERVER['SCRIPT_NAME'])) {
    $outputFile = $argv[1] ?? 'tiktok-embed-viewer.css';
    generateCSS($outputFile);
    echo "CSS wurde in $outputFile geschrieben.\n";
}
