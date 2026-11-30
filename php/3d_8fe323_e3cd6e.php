<?php
// abstraction-provenance: {"artifact_sha256": "93266f053df0aa485dac199343b67e2e8525cd037a3271cc09461acca81da207", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "php"}
// 3d_8fe323.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_8fe323.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py
// abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "php"}
// 3d.html — portiert nach php
// Quelle: css, Projects@abstractions:public/3d_8fe323.css
// Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator {
    private $variables = [];
    private $mediaQueries = [];
    private $rules = [];

    public function __construct() {
        // Root variables
        $this->addVariable(':root', [
            '--bg' => '#fbfaf7',
            '--panel' => '#fff',
            '--line' => '#e6e3dc',
            '--text' => '#16191d',
            '--muted' => '#5f6773',
            '--ac' => '#0f766e',
            '--buehne' => '#0e1420',
            '--buehne-line' => '#1d2739',
            'color-scheme' => 'light'
        ]);

        // Dark mode media query
        $this->addMediaQuery('(prefers-color-scheme: dark)', [
            ':root' => [
                '--bg' => '#0f1115',
                '--panel' => '#171a21',
                '--line' => '#262b36',
                '--text' => '#f2f4f8',
                '--muted' => '#9aa3b2',
                'color-scheme' => 'dark'
            ]
        ]);

        // Global rules
        $this->addRule('*', ['box-sizing' => 'border-box']);
        
        $this->addRule('body', [
            'margin' => '0',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
        ]);

        $this->addRule('.wrap', [
            'max-width' => '1240px',
            'margin' => '0 auto',
            'padding' => '34px 22px 60px'
        ]);

        $this->addRule('.technik', [
            'font-size' => '12px',
            'font-weight' => '700',
            'letter-spacing' => '.1em',
            'text-transform' => 'uppercase',
            'color' => 'var(--ac)',
            'margin' => '0 0 10px'
        ]);

        $this->addRule('h1', [
            'font-size' => 'clamp(30px,5vw,52px)',
            'line-height' => '1.05',
            'margin' => '0 0 14px',
            'letter-spacing' => '-.03em'
        ]);

        $this->addRule('.lede', [
            'font-size' => '16.5px',
            'color' => 'var(--muted)',
            'max-width' => '62ch',
            'margin' => '0 0 26px'
        ]);

        $this->addRule('.raster', [
            'display' => 'grid',
            'grid-template-columns' => 'minmax(0,1fr) 288px',
            'gap' => '18px',
            'align-items' => 'start'
        ]);

        // Media query for raster
        $this->addMediaQuery('(max-width:880px)', [
            '.raster' => [
                'grid-template-columns' => '1fr'
            ]
        ]);

        $this->addRule('.buehne', [
            'position' => 'relative',
            'background' => 'var(--buehne)',
            'border-radius' => '14px',
            'overflow' => 'hidden',
            'min-height' => '520px',
            'aspect-ratio' => '16/11'
        ]);

        $this->addRule('.buehne canvas', [
            'display' => 'block',
            'width' => '100%',
            'height' => '100%'
        ]);

        $this->addRule('.knoepfe', [
            'position' => 'absolute',
            'top' => '14px',
            'right' => '14px',
            'display' => 'flex',
            'gap' => '8px',
            'z-index' => '2'
        ]);

        $this->addRule('button', [
            'font' => 'inherit',
            'font-size' => '14px',
            'font-weight' => '650',
            'padding' => '9px 14px',
            'border-radius' => '9px',
            'border' => '1px solid var(--line)',
            'background' => 'var(--panel)',
            'color' => 'var(--text)',
            'cursor' => 'pointer'
        ]);

        $this->addRule('button:hover', [
            'border-color' => 'var(--ac)'
        ]);

        $this->addRule('button[aria-pressed="true"]', [
            'background' => 'var(--ac)',
            'border-color' => 'var(--ac)',
            'color' => '#fff'
        ]);

        $this->addRule('.karte', [
            'background' => 'var(--panel)',
            'border' => '1px solid var(--line)',
            'border-radius' => '14px',
            'padding' => '20px'
        ]);

        $this->addRule('.karte h2', [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.09em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 12px'
        ]);

        $this->addRule('.karte h3', [
            'font-size' => '23px',
            'margin' => '0 0 4px',
            'letter-spacing' => '-.02em'
        ]);

        $this->addRule('.karte .sub', [
            'color' => 'var(--muted)',
            'margin' => '0 0 18px',
            'font-size' => '14.5px'
        ]);

        $this->addRule('.feld', [
            'border-top' => '1px solid var(--line)',
            'padding' => '12px 0 0',
            'margin' => '0 0 12px'
        ]);

        $this->addRule('.feld dt', [
            'font-size' => '11px',
            'font-weight' => '700',
            'letter-spacing' => '.08em',
            'text-transform' => 'uppercase',
            'color' => 'var(--muted)',
            'margin' => '0 0 3px'
        ]);

        $this->addRule('.feld dd', [
            'margin' => '0',
            'font-weight' => '650'
        ]);

        $this->addRule('.blaettern', [
            'display' => 'flex',
            'gap' => '8px',
            'margin-top' => '16px'
        ]);

        $this->addRule('.blaettern button', [
            'flex' => '1',
            'text-align' => 'center',
            'line-height' => '1.25',
            'padding' => '11px 8px'
        ]);

        $this->addRule('.legende', [
            'display' => 'flex',
            'gap' => '22px',
            'flex-wrap' => 'wrap',
            'margin' => '16px 0 0',
            'font-size' => '13.5px',
            'color' => 'var(--muted)'
        ]);

        $this->addRule('.legende span', [
            'display' => 'inline-flex',
            'align-items' => 'center',
            'gap' => '9px'
        ]);

        $this->addRule('.strich', [
            'width' => '30px',
            'height' => '0',
            'border-top-width' => '3px',
            'border-top-style' => 'solid',
            'display' => 'inline-block'
        ]);

        $this->addRule('.fuss', [
            'margin' => '14px 0 0',
            'font-size' => '13px',
            'color' => 'var(--muted)',
            'max-width' => '80ch'
        ]);

        $this->addRule('.fehler', [
            'padding' => '40px',
            'text-align' => 'center',
            'color' => 'var(--muted)'
        ]);

        $this->addRule('a', [
            'color' => 'var(--ac)'
        ]);
    }

    private function addVariable($selector, $vars) {
        $this->variables[$selector] = $vars;
    }

    private function addMediaQuery($condition, $rules) {
        $this->mediaQueries[] = ['condition' => $condition, 'rules' => $rules];
    }

    private function addRule($selector, $properties) {
        $this->rules[$selector] = $properties;
    }

    private function formatProperties($properties) {
        $lines = [];
        foreach ($properties as $prop => $value) {
            $lines[] = "  $prop: $value;";
        }
        return implode("\n", $lines);
    }

    public function generateCSS() {
        $output = [];
        
        // Add comments
        $output[] = "/* abstraction-provenance: {\"artifact_sha256\": \"e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee\", \"source_sha256\": \"8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097\", \"target_language\": \"css\"} */";
        $output[] = "/* 3d.html — portiert nach css */";
        $output[] = "/* Quelle: html, Projects@abstractions:public/3d.html */";
        $output[] = "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */";
        $output[] = "";

        // Root variables
        foreach ($this->variables as $selector => $vars) {
            $output[] = "$selector{";
            foreach ($vars as $var => $value) {
                $output[] = "  $var:$value;";
            }
            $output[] = "}";
        }

        // Media queries
        foreach ($this->mediaQueries as $mq) {
            $output[] = "@media {$mq['condition']}{"; 
            foreach ($mq['rules'] as $selector => $properties) {
                $output[] = "  $selector{ " . implode('; ', array_map(function($k, $v) { return "$k:$v"; }, array_keys($properties), $properties)) . "; }";
            }
            $output[] = "}";
        }

        // Regular rules
        foreach ($this->rules as $selector => $properties) {
            $output[] = "$selector{";
            $output[] = $this->formatProperties($properties);
            $output[] = "}";
        }

        return implode("\n", $output);
    }

    public function saveToFile($filename) {
        file_put_contents($filename, $this->generateCSS());
    }
}

// Wenn das Skript direkt aufgerufen wird
if (isset($argv[1])) {
    $generator = new CSSGenerator();
    $generator->saveToFile($argv[1]);
} elseif (!empty($_SERVER['argv'][1])) {
    $generator = new CSSGenerator();
    $generator->saveToFile($_SERVER['argv'][1]);
}
?>
