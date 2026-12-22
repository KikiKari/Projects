<?php
// abstraction-provenance: {"artifact_sha256": "cd8b35292c91bc42e58b473777fb87da2164187be4d215ccac0da4411a1c4184", "source_sha256": "902e4e6fa157d8f76bb20b7b21eb51af1e266f087317cd16510ad7f701088c8a", "target_language": "php"}
// index_8000e9.css — portiert nach php
// Quelle: css, Projects@abstractions:css/index_8000e9.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

class CssGenerator
{
    private array $rules = [];
    private array $keyframes = [];
    private array $mediaQueries = [];

    public function addRule(string $selector, array $properties): void
    {
        $this->rules[$selector] = $properties;
    }

    public function addKeyframes(string $name, array $frames): void
    {
        $this->keyframes[$name] = $frames;
    }

    public function addMediaQuery(string $condition, array $rules): void
    {
        $this->mediaQueries[$condition] = $rules;
    }

    public function generate(): string
    {
        $output = [];

        // Root variables
        if (isset($this->rules[':root'])) {
            $output[] = $this->formatRule(':root', $this->rules[':root']);
            unset($this->rules[':root']);
        }

        // Regular rules
        foreach ($this->rules as $selector => $properties) {
            $output[] = $this->formatRule($selector, $properties);
        }

        // Keyframes
        foreach ($this->keyframes as $name => $frames) {
            $output[] = $this->formatKeyframes($name, $frames);
        }

        // Media queries
        foreach ($this->mediaQueries as $condition => $rules) {
            $mediaRules = [];
            foreach ($rules as $selector => $properties) {
                $mediaRules[] = $this->formatRule($selector, $properties, 1);
            }
            $output[] = "@media {$condition} {\n" . implode("\n\n", $mediaRules) . "\n}";
        }

        return implode("\n\n", $output) . "\n";
    }

    private function formatRule(string $selector, array $properties, int $indentLevel = 0): string
    {
        $indent = str_repeat('  ', $indentLevel);
        $nextIndent = str_repeat('  ', $indentLevel + 1);
        $lines = ["{$indent}{$selector} {"];

        foreach ($properties as $property => $value) {
            $lines[] = "{$nextIndent}{$property}: {$value};";
        }

        $lines[] = "{$indent}}";
        return implode("\n", $lines);
    }

    private function formatKeyframes(string $name, array $frames): string
    {
        $lines = ["@keyframes {$name} {"];
        foreach ($frames as $selector => $properties) {
            $propLines = [];
            foreach ($properties as $property => $value) {
                $propLines[] = "    {$property}: {$value};";
            }
            $lines[] = "  {$selector} {\n" . implode("\n", $propLines) . "\n  }";
        }
        $lines[] = "}";
        return implode("\n", $lines);
    }
}

function buildCss(): CssGenerator
{
    $css = new CssGenerator();

    // :root variables
    $css->addRule(':root', [
        '--bg' => '#FAF8F4',
        '--ink' => '#1B1A17',
        '--accent' => '#A8542F',
        '--accent-2' => '#2E7D7B',
        '--font-display' => "'Newsreader', Georgia, serif",
        '--font-body' => "'Hanken Grotesk', -apple-system, sans-serif",
        '--font-mono' => "'JetBrains Mono', monospace",
    ]);

    // Universal selector
    $css->addRule('*', [
        'box-sizing' => 'border-box',
        'margin' => '0',
        'padding' => '0',
    ]);

    // body
    $css->addRule('body', [
        'font-family' => 'var(--font-body)',
        'background' => 'var(--bg)',
        'color' => 'var(--ink)',
        'padding' => '32px 16px 80px',
    ]);

    // h1
    $css->addRule('h1', [
        'font-family' => 'var(--font-display)',
        'font-weight' => '500',
        'font-size' => '28px',
        'max-width' => '1400px',
        'margin' => '0 auto 12px',
    ]);

    // .intro
    $css->addRule('.intro', [
        'max-width' => '1400px',
        'margin' => '0 auto 32px',
        'color' => '#666',
        'font-size' => '14px',
        'line-height' => '1.5',
    ]);

    // .grid
    $css->addRule('.grid', [
        'display' => 'grid',
        'gap' => '32px',
        'max-width' => '1400px',
        'margin' => '0 auto',
    ]);

    // .variant
    $css->addRule('.variant', [
        'background' => '#000',
        'border-radius' => '16px',
        'overflow' => 'hidden',
        'box-shadow' => '0 12px 40px rgba(0,0,0,0.15)',
    ]);

    // .variant-header
    $css->addRule('.variant-header', [
        'background' => '#fff',
        'padding' => '16px 24px',
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'space-between',
        'gap' => '16px',
        'border-bottom' => '1px solid #eee',
    ]);

    // .variant-label
    $css->addRule('.variant-label', [
        'font-family' => 'var(--font-mono)',
        'font-size' => '11px',
        'letter-spacing' => '0.2em',
        'text-transform' => 'uppercase',
        'color' => 'var(--accent)',
        'font-weight' => '600',
    ]);

    // .variant-title
    $css->addRule('.variant-title', [
        'font-family' => 'var(--font-display)',
        'font-size' => '20px',
        'font-weight' => '500',
    ]);

    // .variant-desc
    $css->addRule('.variant-desc', [
        'font-size' => '13px',
        'color' => '#666',
        'flex' => '1',
        'text-align' => 'right',
    ]);

    // .scene
    $css->addRule('.scene', [
        'position' => 'relative',
        'aspect-ratio' => '16 / 9',
        'background' => "url('bg.png') center/cover no-repeat",
        'overflow' => 'hidden',
    ]);

    // .orb
    $css->addRule('.orb', [
        'position' => 'absolute',
        'width' => '12%',
        'aspect-ratio' => '1',
        'left' => '42%',
        'top' => '55%',
        'transform' => 'translate(-50%, -50%)',
        'cursor' => 'pointer',
    ]);

    // .orb img
    $css->addRule('.orb img', [
        'width' => '100%',
        'height' => '100%',
        'object-fit' => 'contain',
    ]);

    // .card-preview (Variante 1)
    $css->addRule('.card-preview', [
        'position' => 'absolute',
        'left' => '55%',
        'top' => '45%',
        'background' => 'rgba(255,255,255,0.98)',
        'padding' => '16px 20px',
        'border-radius' => '12px',
        'box-shadow' => '0 8px 24px rgba(0,0,0,0.25)',
        'width' => '240px',
        'animation' => 'slideIn 0.3s ease-out',
    ]);

    $css->addRule('.card-preview .badge', [
        'display' => 'inline-block',
        'background' => 'var(--accent-2)',
        'color' => 'white',
        'font-family' => 'var(--font-mono)',
        'font-size' => '9px',
        'letter-spacing' => '0.15em',
        'text-transform' => 'uppercase',
        'padding' => '3px 8px',
        'border-radius' => '3px',
        'margin-bottom' => '8px',
    ]);

    $css->addRule('.card-preview h3', [
        'font-family' => 'var(--font-display)',
        'font-size' => '18px',
        'font-weight' => '500',
        'margin-bottom' => '6px',
        'color' => 'var(--ink)',
    ]);

    $css->addRule('.card-preview p', [
        'font-size' => '12px',
        'color' => '#555',
        'line-height' => '1.4',
    ]);

    // @keyframes slideIn
    $css->addKeyframes('slideIn', [
        'from' => [
            'opacity' => '0',
            'transform' => 'translateX(-8px)',
        ],
        'to' => [
            'opacity' => '1',
            'transform' => 'translateX(0)',
        ],
    ]);

    // .tooltip (Variante 2)
    $css->addRule('.tooltip', [
        'position' => 'absolute',
        'left' => '42%',
        'top' => '46%',
        'transform' => 'translate(-50%, -100%)',
        'color' => 'white',
        'text-shadow' => '0 2px 12px rgba(0,0,0,0.8)',
        'font-family' => 'var(--font-display)',
        'font-size' => '20px',
        'font-weight' => '500',
        'white-space' => 'nowrap',
        'animation' => 'fadeUp 0.3s ease-out',
    ]);

    // @keyframes fadeUp
    $css->addKeyframes('fadeUp', [
        'from' => [
            'opacity' => '0',
            'transform' => 'translate(-50%, -80%)',
        ],
        'to' => [
            'opacity' => '1',
            'transform' => 'translate(-50%, -100%)',
        ],
    ]);

    // .full-overlay (Variante 3)
    $css->addRule('.full-overlay', [
        'position' => 'absolute',
        'inset' => '0',
        'background' => 'rgba(0,0,0,0.5)',
        'backdrop-filter' => 'blur(6px)',
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'center',
        'animation' => 'fadeIn 0.35s ease-out',
    ]);

    $css->addRule('.full-overlay .panel', [
        'background' => 'rgba(255,255,255,0.98)',
        'padding' => '32px 40px',
        'border-radius' => '20px',
        'max-width' => '420px',
        'box-shadow' => '0 20px 60px rgba(0,0,0,0.4)',
        'text-align' => 'center',
    ]);

    $css->addRule('.full-overlay .badge', [
        'display' => 'inline-block',
        'background' => 'var(--accent)',
        'color' => 'white',
        'font-family' => 'var(--font-mono)',
        'font-size' => '10px',
        'letter-spacing' => '0.2em',
        'text-transform' => 'uppercase',
        'padding' => '4px 10px',
        'border-radius' => '4px',
        'margin-bottom' => '14px',
    ]);

    $css->addRule('.full-overlay h3', [
        'font-family' => 'var(--font-display)',
        'font-size' => '28px',
        'font-weight' => '500',
        'margin-bottom' => '10px',
        'color' => 'var(--ink)',
    ]);

    $css->addRule('.full-overlay p', [
        'font-size' => '14px',
        'color' => '#555',
        'line-height' => '1.5',
        'margin-bottom' => '20px',
    ]);

    $css->addRule('.full-overlay .preview-img', [
        'width' => '100%',
        'aspect-ratio' => '16/10',
        'background' => 'linear-gradient(135deg, #A8542F, #2E7D7B)',
        'border-radius' => '8px',
        'margin-bottom' => '16px',
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'center',
        'color' => 'white',
        'font-family' => 'var(--font-mono)',
        'font-size' => '11px',
        'letter-spacing' => '0.15em',
        'opacity' => '0.9',
    ]);

    // @keyframes fadeIn
    $css->addKeyframes('fadeIn', [
        'from' => [
            'opacity' => '0',
        ],
        'to' => [
            'opacity' => '1',
        ],
    ]);

    // .instruction
    $css->addRule('.instruction', [
        'text-align' => 'center',
        'color' => '#999',
        'font-size' => '12px',
        'margin-top' => '16px',
        'font-family' => 'var(--font-mono)',
        'letter-spacing' => '0.15em',
        'text-transform' => 'uppercase',
    ]);

    // Media query: max-width 900px
    $css->addMediaQuery('(max-width: 900px)', [
        '.card-preview' => [
            'width' => '180px',
            'padding' => '12px 14px',
        ],
        '.card-preview h3' => [
            'font-size' => '15px',
        ],
        '.card-preview p' => [
            'font-size' => '11px',
        ],
        '.tooltip' => [
            'font-size' => '15px',
        ],
        '.full-overlay .panel' => [
            'padding' => '20px 24px',
            'max-width' => '300px',
        ],
        '.full-overlay h3' => [
            'font-size' => '20px',
        ],
    ]);

    return $css;
}

function main(): void
{
    $outputFile = $argv[1] ?? 'index_8000e9.css';

    $css = buildCss();
    $generatedCss = $css->generate();

    // Prepend the provenance comment
    $header = "/* abstraction-provenance: {\"artifact_sha256\": \"50aebf2d1d10e4ad074a50e2b0bd451a6c86206ca6d2a94a111305552465c90c\", \"source_sha256\": \"8000e9809d37f9906f93defd5eae67343fbc40139349c6251ff385eeee2cb8fb\", \"target_language\": \"css\"} */\n";
    $header .= "/* index.html — portiert nach css */\n";
    $header .= "/* Quelle: html, Onboarding@main:development/preview-renders/hover-mock/index.html */\n";
    $header .= "/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n";

    $fullOutput = $header . $generatedCss;

    if (file_put_contents($outputFile, $fullOutput) === false) {
        fwrite(STDERR, "Fehler: Konnte Datei '$outputFile' nicht schreiben.\n");
        exit(1);
    }

    echo "CSS erfolgreich nach '$outputFile' geschrieben.\n";
}

main();
