<?php
// abstraction-provenance: {"artifact_sha256": "0ea81232fbed1cd86849c0a7f2f77f64b9013f5e3bff3e5a559c179029d9d2fc", "source_sha256": "78a0609ef754dbf7d5febd3f84528c99312484c2849efc2a8b8f79ee4a5792e3", "target_language": "php"}
// 3d_111adf.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_111adf.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
function generateCSS($outputFile) {
    $css = [
        ':root' => [
            '--bg' => '#fbfaf7',
            '--panel' => '#fff',
            '--line' => '#e6e3dc',
            '--text' => '#16191d',
            '--muted' => '#5f6773',
            '--ac' => '#2481cc',
            '--buehne' => '#0e1420',
            '--buehne-line' => '#1d2739',
            'color-scheme' => 'light'
        ],
        '@media (prefers-color-scheme: dark)' => [
            ':root' => [
                '--bg' => '#0f1115',
                '--panel' => '#171a21',
                '--line' => '#262b36',
                '--text' => '#f2f4f8',
                '--muted' => '#9aa3b2',
                'color-scheme' => 'dark'
            ]
        ],
        '*' => [
            'box-sizing' => 'border-box'
        ],
        'body' => [
            'margin' => '0',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
        ],
        '.wrap' => [
            'max-width' => '1240px',
            'margin' => '0 auto',
            'padding' => '34px 22px 60px'
        ],
        '.technik' => [
            'font-size' => '12px',
            'font-weight' => '700',
            'letter-spacing' => '.1em',
            'text-transform' => 'uppercase',
            'color' => 'var(--ac)',
            'margin' => '0 0 10px'
        ],
        'h1' => [
            'font-size' => 'clamp(30px,5vw,52px)',
            'line-height' => '1.05',
            'margin' => '0 0 14px',
            'letter-spacing' => '-.03em'
        ],
        '.lede' => [
            'font-size' => '16.5px',
            'color' => 'var(--muted)',
            'max-width' => '62ch',
            'margin' => '0 0 26px'
        ],
        '.raster' => [
            'display' => 'grid',
            'grid-template-columns' => 'minmax(0,1fr) 288px',
            'gap' => '18px',
            'align-items' => 'start'
        ],
        '@media (max-width:880px)' => [
            '.raster' => [
                'grid-template-columns' => '1fr'
            ]
        ],
        '.buehne' => [
            'position' => 'relative',
            'background' => 'var(--buehne)',
            'border-radius' => '14px',
            'overflow' => 'hidden',
            'min-height' => '520px',
            'aspect-ratio' => '16/11'
        ],
        '.buehne canvas' => [
            'display' => 'block',
            'width' => '100%',
            'height' => '100%'
        ],
        '.knoepfe' => [
            'position' => 'absolute',
            'top' => '14px',
            'right' => '14px',
            'display' => 'flex',
            'gap' => '8px',
            'z-index' => '2'
        ],
        'button' => [
            'font' => 'inherit',
            'font-size' => '14px',
            'font-weight' => '650',
            'padding' => '9px 14px',
            'border-radius' => '9px',
            'border' => '1px solid var(--line)',
            'background' => 'var(--panel)',
            'color' => 'var(--text)',
            'cursor' => 'pointer'
        ],
        'button:hover' => [
            'border-color' => 'var(--ac)'
        ],
        'button[aria-pressed="true"]' => [
            'background' => 'var(--ac)',
            'border-color' => 'var(--ac)',
            'color' => '#fff'
        ],
        '.karte' => [
            'background' => 'var(--panel)',
            'border' => '1px solid var(--line)',
            'border-radius' => '14px',
            'padding' => '20px'
        ],
        '.karte h2' => [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.09em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 12px'
        ],
        '.karte h3' => [
            'font-size' => '23px',
            'margin' => '0 0 4px',
            'letter-spacing' => '-.02em'
        ],
        '.karte .sub' => [
            'color' => 'var(--muted)',
            'margin' => '0 0 18px',
            'font-size' => '14.5px'
        ],
        '.feld' => [
            'border-top' => '1px solid var(--line)',
            'padding' => '12px 0 0',
            'margin' => '0 0 12px'
        ],
        '.feld dt' => [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.08em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 3px'
        ],
        '.feld dd' => [
            'margin' => '0',
            'font-weight' => '650'
        ],
        '.blaettern' => [
            'display' => 'flex',
            'gap' => '8px',
            'margin-top' => '16px'
        ],
        '.blaettern button' => [
            'flex' => '1',
            'text-align' => 'center',
            'line-height' => '1.25',
            'padding' => '11px 8px'
        ],
        '.legende' => [
            'display' => 'flex',
            'gap' => '22px',
            'flex-wrap' => 'wrap',
            'margin' => '16px 0 0',
            'font-size' => '13.5px',
            'color' => 'var(--muted)'
        ],
        '.legende span' => [
            'display' => 'inline-flex',
            'align-items' => 'center',
            'gap' => '9px'
        ],
        '.strich' => [
            'width' => '30px',
            'height' => '0',
            'border-top-width' => '3px',
            'border-top-style' => 'solid',
            'display' => 'inline-block'
        ],
        '.fuss' => [
            'margin' => '14px 0 0',
            'font-size' => '13px',
            'color' => 'var(--muted)',
            'max-width' => '80ch'
        ],
        '.fehler' => [
            'padding' => '40px',
            'text-align' => 'center',
            'color' => 'var(--muted)'
        ],
        'a' => [
            'color' => 'var(--ac)'
        ]
    ];

    $cssContent = "/* abstraction-provenance: {\"artifact_sha256\": \"2f3de4b836bb7acbce554cafb1872078b7cb29aafb1f6de9aa7764a02f9a2cdd\", \"source_sha256\": \"111adf6b9c65ce31302bda7f1c9a87ea50cbd03c92f40bbe5efb205927786223\", \"target_language\": \"css\"} */\n";
    $cssContent .= "/* 3d.html — portiert nach css */\n";
    $cssContent .= "/* Quelle: html, Projects@Weather-Check:public/3d.html */\n";
    $cssContent .= "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

    foreach ($css as $selector => $properties) {
        if (strpos($selector, '@media') === 0) {
            $cssContent .= $selector . "{\n";
            foreach ($properties as $subSelector => $subProperties) {
                $cssContent .= "  " . $subSelector . "{" . $this->formatProperties($subProperties) . "}\n";
            }
            $cssContent .= "}\n";
        } else {
            $cssContent .= $selector . "{" . $this->formatProperties($properties) . "}\n";
        }
    }

    file_put_contents($outputFile, $cssContent);
}

function formatProperties($properties) {
    $formatted = "";
    foreach ($properties as $property => $value) {
        $formatted .= $property . ":" . $value . ";";
    }
    return $formatted;
}

// Beispielaufruf: generateCSS('output.css');

?>
