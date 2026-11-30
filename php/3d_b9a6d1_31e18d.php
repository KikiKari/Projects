<?php
// abstraction-provenance: {"artifact_sha256": "fbb4d09ecb87be17f668fc4a46fa808a3e7e10a88cd7bf83a46a5fe6572fba97", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "php"}
// 3d_b9a6d1.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
function generateCSS($outputFile) {
    $css = [
        'root' => [
            '--bg' => '#fbfaf7',
            '--panel' => '#fff',
            '--line' => '#e6e3dc',
            '--text' => '#16191d',
            '--muted' => '#5f6773',
            '--ac' => '#f5654a',
            '--buehne' => '#0e1420',
            '--buehne-line' => '#1d2739',
            'color-scheme' => 'light'
        ],
        'mediaDark' => [
            '--bg' => '#0f1115',
            '--panel' => '#171a21',
            '--line' => '#262b36',
            '--text' => '#f2f4f8',
            '--muted' => '#9aa3b2',
            'color-scheme' => 'dark'
        ]
    ];

    $styles = [];

    // Root styles
    $styles[':root'] = [
        '--bg:#fbfaf7',
        '--panel:#fff',
        '--line:#e6e3dc',
        '--text:#16191d',
        '--muted:#5f6773',
        '--ac:#f5654a',
        '--buehne:#0e1420',
        '--buehne-line:#1d2739',
        'color-scheme: light'
    ];

    // Media query for dark mode
    $styles['@media (prefers-color-scheme: dark)'] = [
        ':root' => [
            '--bg:#0f1115',
            '--panel:#171a21',
            '--line:#262b36',
            '--text:#f2f4f8',
            '--muted:#9aa3b2',
            'color-scheme: dark'
        ]
    ];

    // Universal selector
    $styles['*'] = ['box-sizing:border-box'];

    // Body styles
    $styles['body'] = [
        'margin:0',
        'background:var(--bg)',
        'color:var(--text)',
        'font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
    ];

    // Wrap styles
    $styles['.wrap'] = [
        'max-width:1240px',
        'margin:0 auto',
        'padding:34px 22px 60px'
    ];

    // Technik styles
    $styles['.technik'] = [
        'font-size:12px',
        'font-weight:700',
        'letter-spacing:.1em',
        'text-transform:uppercase',
        'color:var(--ac)',
        'margin:0 0 10px'
    ];

    // Heading styles
    $styles['h1'] = [
        'font-size:clamp(30px,5vw,52px)',
        'line-height:1.05',
        'margin:0 0 14px',
        'letter-spacing:-.03em'
    ];

    // Lede styles
    $styles['.lede'] = [
        'font-size:16.5px',
        'color:var(--muted)',
        'max-width:62ch',
        'margin:0 0 26px'
    ];

    // Raster grid styles
    $styles['.raster'] = [
        'display:grid',
        'grid-template-columns:minmax(0,1fr) 288px',
        'gap:18px',
        'align-items:start'
    ];

    // Media query for raster
    $styles['@media (max-width:880px)'] = [
        '.raster' => [
            'grid-template-columns:1fr'
        ]
    ];

    // Buehne styles
    $styles['.buehne'] = [
        'position:relative',
        'background:var(--buehne)',
        'border-radius:14px',
        'overflow:hidden',
        'min-height:520px',
        'aspect-ratio:16/11'
    ];

    // Canvas styles
    $styles['.buehne canvas'] = [
        'display:block',
        'width:100%',
        'height:100%'
    ];

    // Knoepfe styles
    $styles['.knoepfe'] = [
        'position:absolute',
        'top:14px',
        'right:14px',
        'display:flex',
        'gap:8px',
        'z-index:2'
    ];

    // Button styles
    $styles['button'] = [
        'font:inherit',
        'font-size:14px',
        'font-weight:650',
        'padding:9px 14px',
        'border-radius:9px',
        'border:1px solid var(--line)',
        'background:var(--panel)',
        'color:var(--text)',
        'cursor:pointer'
    ];

    // Button hover styles
    $styles['button:hover'] = [
        'border-color:var(--ac)'
    ];

    // Active button styles
    $styles['button[aria-pressed="true"]'] = [
        'background:var(--ac)',
        'border-color:var(--ac)',
        'color:#fff'
    ];

    // Card styles
    $styles['.karte'] = [
        'background:var(--panel)',
        'border:1px solid var(--line)',
        'border-radius:14px',
        'padding:20px'
    ];

    // Card heading styles
    $styles['.karte h2'] = [
        'font-size:11px',
        'font-weight:700',
        'letter-spacing:.09em',
        'text-transform:uppercase',
        'color:var(--muted)',
        'margin:0 0 12px'
    ];

    // Card subheading styles
    $styles['.karte h3'] = [
        'font-size:23px',
        'margin:0 0 4px',
        'letter-spacing:-.02em'
    ];

    // Card sub styles
    $styles['.karte .sub'] = [
        'color:var(--muted)',
        'margin:0 0 18px',
        'font-size:14.5px'
    ];

    // Field styles
    $styles['.feld'] = [
        'border-top:1px solid var(--line)',
        'padding:12px 0 0',
        'margin:0 0 12px'
    ];

    // Field term styles
    $styles['.feld dt'] = [
        'font-size:11px',
        'font-weight:700',
        'letter-spacing:.08em',
        'text-transform:uppercase',
        'color:var(--muted)',
        'margin:0 0 3px'
    ];

    // Field description styles
    $styles['.feld dd'] = [
        'margin:0',
        'font-weight:650'
    ];

    // Blaettern styles
    $styles['.blaettern'] = [
        'display:flex',
        'gap:8px',
        'margin-top:16px'
    ];

    // Blaettern button styles
    $styles['.blaettern button'] = [
        'flex:1',
        'text-align:center',
        'line-height:1.25',
        'padding:11px 8px'
    ];

    // Legend styles
    $styles['.legende'] = [
        'display:flex',
        'gap:22px',
        'flex-wrap:wrap',
        'margin:16px 0 0',
        'font-size:13.5px',
        'color:var(--muted)'
    ];

    // Legend span styles
    $styles['.legende span'] = [
        'display:inline-flex',
        'align-items:center',
        'gap:9px'
    ];

    // Strich styles
    $styles['.strich'] = [
        'width:30px',
        'height:0',
        'border-top-width:3px',
        'border-top-style:solid',
        'display:inline-block'
    ];

    // Footer styles
    $styles['.fuss'] = [
        'margin:14px 0 0',
        'font-size:13px',
        'color:var(--muted)',
        'max-width:80ch'
    ];

    // Error styles
    $styles['.fehler'] = [
        'padding:40px',
        'text-align:center',
        'color:var(--muted)'
    ];

    // Link styles
    $styles['a'] = [
        'color:var(--ac)'
    ];

    // Generate CSS output
    $output = "/* abstraction-provenance: {\"artifact_sha256\": \"44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a\", \"source_sha256\": \"b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3\", \"target_language\": \"css\"} */\n";
    $output .= "/* 3d.html — portiert nach css */\n";
    $output .= "/* Quelle: html, Projects@clawhub:public/3d.html */\n";
    $output .= "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

    foreach ($styles as $selector => $properties) {
        if (is_array($properties)) {
            if ($selector === '@media (prefers-color-scheme: dark)') {
                $output .= "$selector{\n";
                foreach ($properties[':root'] as $prop) {
                    $output .= "  $prop;\n";
                }
                $output .= "}\n\n";
            } else {
                $output .= "$selector{";
                foreach ($properties as $prop) {
                    $output .= "$prop;";
                }
                $output .= "}\n\n";
            }
        } else {
            $output .= "$selector{$properties}\n\n";
        }
    }

    // Write to file
    file_put_contents($outputFile, $output);
}

// Generate CSS file
generateCSS('3d_b9a6d1.css');
?>
