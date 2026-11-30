<?php
// abstraction-provenance: {"artifact_sha256": "2b2c6f2a96987397453feaca43197c063b79dd9cf0e48cac62792381ce2ea169", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "php"}
// 3d_5ebda0.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_5ebda0.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
class CSSGenerator {
    private $variables = [];
    private $media_queries = [];
    private $rules = [];

    public function __construct() {
        $this->initializeVariables();
        $this->generateRules();
    }

    private function initializeVariables() {
        $this->variables['light'] = [
            '--bg' => '#fbfaf7',
            '--panel' => '#fff',
            '--line' => '#e6e3dc',
            '--text' => '#16191d',
            '--muted' => '#5f6773',
            '--ac' => '#6d5bd0',
            '--buehne' => '#0e1420',
            '--buehne-line' => '#1d2739'
        ];

        $this->variables['dark'] = [
            '--bg' => '#0f1115',
            '--panel' => '#171a21',
            '--line' => '#262b36',
            '--text' => '#f2f4f8',
            '--muted' => '#9aa3b2'
        ];
    }

    private function generateRules() {
        // Root rules
        $this->rules[':root'] = [
            'color-scheme' => 'light'
        ];

        // Media query for dark mode
        $this->media_queries['(prefers-color-scheme: dark)'] = [
            ':root' => [
                'color-scheme' => 'dark'
            ]
        ];

        // Universal selector
        $this->rules['*'] = [
            'box-sizing' => 'border-box'
        ];

        // Body rules
        $this->rules['body'] = [
            'margin' => '0',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
        ];

        // Wrap rules
        $this->rules['.wrap'] = [
            'max-width' => '1240px',
            'margin' => '0 auto',
            'padding' => '34px 22px 60px'
        ];

        // Technik rules
        $this->rules['.technik'] = [
            'font-size' => '12px',
            'font-weight' => '700',
            'letter-spacing' => '.1em',
            'text-transform' => 'uppercase',
            'color' => 'var(--ac)',
            'margin' => '0 0 10px'
        ];

        // H1 rules
        $this->rules['h1'] = [
            'font-size' => 'clamp(30px,5vw,52px)',
            'line-height' => '1.05',
            'margin' => '0 0 14px',
            'letter-spacing' => '-.03em'
        ];

        // Lede rules
        $this->rules['.lede'] = [
            'font-size' => '16.5px',
            'color' => 'var(--muted)',
            'max-width' => '62ch',
            'margin' => '0 0 26px'
        ];

        // Raster rules
        $this->rules['.raster'] = [
            'display' => 'grid',
            'grid-template-columns' => 'minmax(0,1fr) 288px',
            'gap' => '18px',
            'align-items' => 'start'
        ];

        // Media query for raster
        $this->media_queries['(max-width:880px)'] = [
            '.raster' => [
                'grid-template-columns' => '1fr'
            ]
        ];

        // Buehne rules
        $this->rules['.buehne'] = [
            'position' => 'relative',
            'background' => 'var(--buehne)',
            'border-radius' => '14px',
            'overflow' => 'hidden',
            'min-height' => '520px',
            'aspect-ratio' => '16/11'
        ];

        // Canvas rules
        $this->rules['.buehne canvas'] = [
            'display' => 'block',
            'width' => '100%',
            'height' => '100%'
        ];

        // Knoepfe rules
        $this->rules['.knoepfe'] = [
            'position' => 'absolute',
            'top' => '14px',
            'right' => '14px',
            'display' => 'flex',
            'gap' => '8px',
            'z-index' => '2'
        ];

        // Button rules
        $this->rules['button'] = [
            'font' => 'inherit',
            'font-size' => '14px',
            'font-weight' => '650',
            'padding' => '9px 14px',
            'border-radius' => '9px',
            'border' => '1px solid var(--line)',
            'background' => 'var(--panel)',
            'color' => 'var(--text)',
            'cursor' => 'pointer'
        ];

        // Button hover rules
        $this->rules['button:hover'] = [
            'border-color' => 'var(--ac)'
        ];

        // Button pressed rules
        $this->rules['button[aria-pressed="true"]'] = [
            'background' => 'var(--ac)',
            'border-color' => 'var(--ac)',
            'color' => '#fff'
        ];

        // Karte rules
        $this->rules['.karte'] = [
            'background' => 'var(--panel)',
            'border' => '1px solid var(--line)',
            'border-radius' => '14px',
            'padding' => '20px'
        ];

        // Karte h2 rules
        $this->rules['.karte h2'] = [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.09em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 12px'
        ];

        // Karte h3 rules
        $this->rules['.karte h3'] = [
            'font-size' => '23px',
            'margin' => '0 0 4px',
            'letter-spacing' => '-.02em'
        ];

        // Karte sub rules
        $this->rules['.karte .sub'] = [
            'color' => 'var(--muted)',
            'margin' => '0 0 18px',
            'font-size' => '14.5px'
        ];

        // Feld rules
        $this->rules['.feld'] = [
            'border-top' => '1px solid var(--line)',
            'padding' => '12px 0 0',
            'margin' => '0 0 12px'
        ];

        // Feld dt rules
        $this->rules['.feld dt'] = [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.08em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 3px'
        ];

        // Feld dd rules
        $this->rules['.feld dd'] = [
            'margin' => '0',
            'font-weight' => '650'
        ];

        // Blaettern rules
        $this->rules['.blaettern'] = [
            'display' => 'flex',
            'gap' => '8px',
            'margin-top' => '16px'
        ];

        // Blaettern button rules
        $this->rules['.blaettern button'] = [
            'flex' => '1',
            'text-align' => 'center',
            'line-height' => '1.25',
            'padding' => '11px 8px'
        ];

        // Legende rules
        $this->rules['.legende'] = [
            'display' => 'flex',
            'gap' => '22px',
            'flex-wrap' => 'wrap',
            'margin' => '16px 0 0',
            'font-size' => '13.5px',
            'color' => 'var(--muted)'
        ];

        // Legende span rules
        $this->rules['.legende span'] = [
            'display' => 'inline-flex',
            'align-items' => 'center',
            'gap' => '9px'
        ];

        // Strich rules
        $this->rules['.strich'] = [
            'width' => '30px',
            'height' => '0',
            'border-top-width' => '3px',
            'border-top-style' => 'solid',
            'display' => 'inline-block'
        ];

        // Fuss rules
        $this->rules['.fuss'] = [
            'margin' => '14px 0 0',
            'font-size' => '13px',
            'color' => 'var(--muted)',
            'max-width' => '80ch'
        ];

        // Fehler rules
        $this->rules['.fehler'] = [
            'padding' => '40px',
            'text-align' => 'center',
            'color' => 'var(--muted)'
        ];

        // Link rules
        $this->rules['a'] = [
            'color' => 'var(--ac)'
        ];
    }

    private function formatValue($value) {
        if (is_array($value)) {
            return implode(', ', $value);
        }
        return $value;
    }

    private function generateCSSRule($selector, $properties) {
        $css = $selector . "{\n";
        foreach ($properties as $property => $value) {
            $css .= "  " . $property . ":" . $this->formatValue($value) . ";\n";
        }
        $css .= "}\n";
        return $css;
    }

    public function generateCSS() {
        $css = "/* abstraction-provenance: {\"artifact_sha256\": \"b3690f4550f653ea3353aa8abe80e84390f2317f17e4c79709bb6f130450ae5f\", \"source_sha256\": \"5ebda0c91861b9d8d2ae99f5398be5d1575d3455820afa453f98b6f6cb14312f\", \"target_language\": \"css\"} */\n";
        $css .= "/* 3d.html — portiert nach css */\n";
        $css .= "/* Quelle: html, Projects@Program-Derivation:public/3d.html */\n";
        $css .= "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

        // Generate root variables
        $css .= ":root{\n";
        foreach ($this->variables['light'] as $var => $val) {
            $css .= "  " . $var . ":" . $val . "; ";
        }
        foreach ($this->rules[':root'] as $prop => $val) {
            $css .= $prop . ": " . $val . ";";
        }
        $css .= "\n}\n";

        // Generate media queries
        foreach ($this->media_queries as $query => $rules) {
            $css .= "@media " . $query . "{\n";
            foreach ($rules as $selector => $properties) {
                $css .= "  " . $selector . "{ ";
                foreach ($properties as $property => $value) {
                    $css .= $property . ": " . $value . "; ";
                }
                $css .= "}\n";
            }
            $css .= "}\n";
        }

        // Generate other rules
        foreach ($this->rules as $selector => $properties) {
            if ($selector !== ':root') {
                $css .= $this->generateCSSRule($selector, $properties);
            }
        }

        return $css;
    }

    public function saveToFile($filename) {
        $css = $this->generateCSS();
        file_put_contents($filename, $css);
        return strlen($css);
    }
}

// Main execution
if (isset($argv[1])) {
    $generator = new CSSGenerator();
    $bytes_written = $generator->saveToFile($argv[1]);
    echo "CSS file generated successfully. Wrote " . $bytes_written . " bytes to " . $argv[1] . "\n";
} else {
    $generator = new CSSGenerator();
    echo $generator->generateCSS();
}

?>
