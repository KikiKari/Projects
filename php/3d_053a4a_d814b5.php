<?php
// abstraction-provenance: {"artifact_sha256": "3cfec7b5b275c4d580d86f35fccc80e203a13ce9725164d0680dcf3203b559b3", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "php"}
// 3d_053a4a.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_053a4a.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
class CSSGenerator {
    private $variables = [];
    private $media_queries = [];
    private $rules = [];

    public function __construct() {
        // Define CSS variables for light mode
        $this->variables[':root'] = [
            '--bg' => '#fbfaf7',
            '--panel' => '#fff',
            '--line' => '#e6e3dc',
            '--text' => '#16191d',
            '--muted' => '#5f6773',
            '--ac' => '#b45309',
            '--buehne' => '#0e1420',
            '--buehne-line' => '#1d2739',
            'color-scheme' => 'light'
        ];

        // Define media query for dark mode
        $this->media_queries['@media (prefers-color-scheme: dark)'] = [
            ':root' => [
                '--bg' => '#0f1115',
                '--panel' => '#171a21',
                '--line' => '#262b36',
                '--text' => '#f2f4f8',
                '--muted' => '#9aa3b2',
                'color-scheme' => 'dark'
            ]
        ];

        // Define base rules
        $this->rules['*'] = ['box-sizing' => 'border-box'];
        
        $this->rules['body'] = [
            'margin' => '0',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
        ];
        
        $this->rules['.wrap'] = [
            'max-width' => '1240px',
            'margin' => '0 auto',
            'padding' => '34px 22px 60px'
        ];
        
        $this->rules['.technik'] = [
            'font-size' => '12px',
            'font-weight' => '700',
            'letter-spacing' => '.1em',
            'text-transform' => 'uppercase',
            'color' => 'var(--ac)',
            'margin' => '0 0 10px'
        ];
        
        $this->rules['h1'] = [
            'font-size' => 'clamp(30px,5vw,52px)',
            'line-height' => '1.05',
            'margin' => '0 0 14px',
            'letter-spacing' => '-.03em'
        ];
        
        $this->rules['.lede'] = [
            'font-size' => '16.5px',
            'color' => 'var(--muted)',
            'max-width' => '62ch',
            'margin' => '0 0 26px'
        ];
        
        $this->rules['.raster'] = [
            'display' => 'grid',
            'grid-template-columns' => 'minmax(0,1fr) 288px',
            'gap' => '18px',
            'align-items' => 'start'
        ];
        
        // Media query rule
        $this->media_queries['@media (max-width:880px)']['.raster'] = [
            'grid-template-columns' => '1fr'
        ];
        
        $this->rules['.buehne'] = [
            'position' => 'relative',
            'background' => 'var(--buehne)',
            'border-radius' => '14px',
            'overflow' => 'hidden',
            'min-height' => '520px',
            'aspect-ratio' => '16/11'
        ];
        
        $this->rules['.buehne canvas'] = [
            'display' => 'block',
            'width' => '100%',
            'height' => '100%'
        ];
        
        $this->rules['.knoepfe'] = [
            'position' => 'absolute',
            'top' => '14px',
            'right' => '14px',
            'display' => 'flex',
            'gap' => '8px',
            'z-index' => '2'
        ];
        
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
        
        $this->rules['button:hover'] = [
            'border-color' => 'var(--ac)'
        ];
        
        $this->rules['button[aria-pressed="true"]'] = [
            'background' => 'var(--ac)',
            'border-color' => 'var(--ac)',
            'color' => '#fff'
        ];
        
        $this->rules['.karte'] = [
            'background' => 'var(--panel)',
            'border' => '1px solid var(--line)',
            'border-radius' => '14px',
            'padding' => '20px'
        ];
        
        $this->rules['.karte h2'] = [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.09em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 12px'
        ];
        
        $this->rules['.karte h3'] = [
            'font-size' => '23px',
            'margin' => '0 0 4px',
            'letter-spacing' => '-.02em'
        ];
        
        $this->rules['.karte .sub'] = [
            'color' => 'var(--muted)',
            'margin' => '0 0 18px',
            'font-size' => '14.5px'
        ];
        
        $this->rules['.feld'] = [
            'border-top' => '1px solid var(--line)',
            'padding' => '12px 0 0',
            'margin' => '0 0 12px'
        ];
        
        $this->rules['.feld dt'] = [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.08em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 3px'
        ];
        
        $this->rules['.feld dd'] = [
            'margin' => '0',
            'font-weight' => '650'
        ];
        
        $this->rules['.blaettern'] = [
            'display' => 'flex',
            'gap' => '8px',
            'margin-top' => '16px'
        ];
        
        $this->rules['.blaettern button'] = [
            'flex' => '1',
            'text-align' => 'center',
            'line-height' => '1.25',
            'padding' => '11px 8px'
        ];
        
        $this->rules['.legende'] = [
            'display' => 'flex',
            'gap' => '22px',
            'flex-wrap' => 'wrap',
            'margin' => '16px 0 0',
            'font-size' => '13.5px',
            'color' => 'var(--muted)'
        ];
        
        $this->rules['.legende span'] = [
            'display' => 'inline-flex',
            'align-items' => 'center',
            'gap' => '9px'
        ];
        
        $this->rules['.strich'] = [
            'width' => '30px',
            'height' => '0',
            'border-top-width' => '3px',
            'border-top-style' => 'solid',
            'display' => 'inline-block'
        ];
        
        $this->rules['.fuss'] = [
            'margin' => '14px 0 0',
            'font-size' => '13px',
            'color' => 'var(--muted)',
            'max-width' => '80ch'
        ];
        
        $this->rules['.fehler'] = [
            'padding' => '40px',
            'text-align' => 'center',
            'color' => 'var(--muted)'
        ];
        
        $this->rules['a'] = [
            'color' => 'var(--ac)'
        ];
    }

    private function format_rule($selector, $properties) {
        $formatted = "$selector{\n";
        foreach ($properties as $property => $value) {
            $formatted .= "  $property:$value;\n";
        }
        $formatted .= "}\n";
        return $formatted;
    }

    public function generate_css() {
        $css = "/* abstraction-provenance: {\"artifact_sha256\": \"39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712\", \"source_sha256\": \"053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8\", \"target_language\": \"css\"} */\n";
        $css .= "/* 3d.html — portiert nach css */\n";
        $css .= "/* Quelle: html, Projects@python-hardener:public/3d.html */\n";
        $css .= "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

        // Output root variables
        $css .= $this->format_rule(':root', $this->variables[':root']);

        // Output media queries
        foreach ($this->media_queries as $query => $selectors) {
            $css .= "\n$query{\n";
            foreach ($selectors as $selector => $properties) {
                $css .= "  " . substr($this->format_rule($selector, $properties), 0, -1) . " }\n";
            }
            $css .= "}\n";
        }

        // Output regular rules
        foreach ($this->rules as $selector => $properties) {
            $css .= "\n" . $this->format_rule($selector, $properties);
        }

        return $css;
    }

    public function save_to_file($filename) {
        $css_content = $this->generate_css();
        file_put_contents($filename, $css_content);
    }
}

// Main execution
if (isset($argv[1])) {
    $generator = new CSSGenerator();
    $generator->save_to_file($argv[1]);
} else {
    $generator = new CSSGenerator();
    echo $generator->generate_css();
}

?>
