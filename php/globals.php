<?php
// abstraction-provenance: {"artifact_sha256": "6bf2868a157c68e04b5874176b524d404c06ca317b816f15699084d171aa37a5", "source_sha256": "b88df9f02f19546f5017a166224fb0f62931a65cd0239064afc9de2e7c454027", "target_language": "php"}
// globals.css — portiert nach php
// Quelle: css, Onboarding@main:app/globals.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/**
 * Erzeugt das Stylesheet globals.css und schreibt es in die als
 * Kommandozeilenparameter uebergebene Datei.
 */

function renderDeclarations(array $declarations, string $indent = '  '): string
{
    $out = '';
    foreach ($declarations as $property => $value) {
        $out .= $indent . $property . ': ' . $value . ";\n";
    }

    return $out;
}

function renderRule(string $selector, array $declarations, bool $multiline = true, string $indent = ''): string
{
    if (!$multiline) {
        $parts = [];
        foreach ($declarations as $property => $value) {
            $parts[] = $property . ': ' . $value . ';';
        }

        return $indent . $selector . ' { ' . implode(' ', $parts) . " }\n";
    }

    return $indent . $selector . " {\n"
        . renderDeclarations($declarations, $indent . '  ')
        . $indent . "}\n";
}

function renderMedia(string $query, array $rules): string
{
    $out = '@media ' . $query . " {\n";
    foreach ($rules as $rule) {
        $out .= renderRule(
            $rule['selector'],
            $rule['declarations'],
            $rule['multiline'] ?? true,
            '  '
        );
    }
    $out .= "}\n";

    return $out;
}

function renderKeyframes(string $name, array $steps): string
{
    $out = '@keyframes ' . $name . " {\n";
    foreach ($steps as $step => $declarations) {
        $out .= '  ' . $step . " {\n";
        $out .= renderDeclarations($declarations, '    ');
        $out .= "  }\n";
    }
    $out .= "}\n";

    return $out;
}

function buildStylesheet(): string
{
    $rootVariables = [
        '--bg' => '#faf8f4',
        '--surface' => '#ffffff',
        '--surface-2' => '#f1eee7',
        '--ink' => '#1b1a17',
        '--ink-2' => '#3c3a34',
        '--muted' => '#6e6a61',
        '--line' => '#e5e1d8',
        '--line-strong' => '#d4cfc3',
        '--accent' => '#a8542f',
        '--accent-press' => '#8e4526',
        '--accent-tint' => '#f1e5dd',
        '--on-accent' => '#ffffff',
        '--accent-2' => '#2e7d7b',
        '--accent-2-press' => '#225e5b',
        '--accent-3' => '#c77d2e',
        '--footer-bg' => '#191815',
        '--footer-fg' => '#efeae0',
        '--footer-muted' => '#9a958a',
        '--success' => '#2e7d5b',
        '--danger' => '#9e3f32',
        '--font-display' => '"Iowan Old Style", "Palatino Linotype", Georgia, "Times New Roman", serif',
        '--font-sans' => '"Segoe UI", Inter, system-ui, -apple-system, sans-serif',
        '--font-mono' => '"Cascadia Code", "SFMono-Regular", Consolas, ui-monospace, monospace',
        '--space-1' => '0.25rem',
        '--space-2' => '0.5rem',
        '--space-3' => '0.75rem',
        '--space-4' => '1rem',
        '--space-5' => '1.25rem',
        '--space-6' => '1.5rem',
        '--space-8' => '2rem',
        '--space-10' => '2.5rem',
        '--space-12' => '3rem',
        '--space-16' => '4rem',
        '--space-20' => '5rem',
        '--space-24' => '6rem',
        '--space-30' => '7.5rem',
        '--radius-sm' => '0.375rem',
        '--radius-md' => '0.625rem',
        '--radius-lg' => '1.125rem',
        '--radius-pill' => '999px',
        '--shadow-sm' => '0 1px 2px rgb(27 26 23 / 6%)',
        '--shadow-md' => '0 10px 30px -16px rgb(27 26 23 / 22%)',
        '--shadow-lg' => '0 34px 70px -34px rgb(27 26 23 / 32%)',
        '--container' => '75rem',
        '--motion-fast' => '180ms',
        '--motion-base' => '350ms',
        '--motion-slow' => '800ms',
        '--ease-out' => 'cubic-bezier(0.22, 0.61, 0.36, 1)',
    ];

    $themeVariables = [
        '--color-bg' => 'var(--bg)',
        '--color-surface' => 'var(--surface)',
        '--color-surface-2' => 'var(--surface-2)',
        '--color-ink' => 'var(--ink)',
        '--color-ink-2' => 'var(--ink-2)',
        '--color-muted' => 'var(--muted)',
        '--color-line' => 'var(--line)',
        '--color-line-strong' => 'var(--line-strong)',
        '--color-accent' => 'var(--accent)',
        '--color-accent-2' => 'var(--accent-2)',
        '--color-accent-3' => 'var(--accent-3)',
        '--font-display' => 'var(--font-display)',
        '--font-sans' => 'var(--font-sans)',
        '--font-mono' => 'var(--font-mono)',
    ];

    $bodyDeclarations = [
        'margin' => '0',
        'background' => 'var(--bg)',
        'color' => 'var(--ink)',
        'font-family' => 'var(--font-sans)',
        'line-height' => '1.5',
        '-webkit-font-smoothing' => 'antialiased',
    ];

    $displayDeclarations = [
        'font-family' => 'var(--font-display)',
        'font-weight' => '400',
        'letter-spacing' => '-0.022em',
    ];

    $eyebrowDeclarations = [
        'font-family' => 'var(--font-mono)',
        'font-size' => '0.75rem',
        'letter-spacing' => '0.16em',
        'text-transform' => 'uppercase',
    ];

    $focusRingDeclarations = [
        'outline' => '2px solid var(--accent)',
        'outline-offset' => '4px',
    ];

    $contentAutoDeclarations = [
        'content-visibility' => 'auto',
        'contain-intrinsic-size' => '1px 800px',
    ];

    $reducedMotionRules = [
        [
            'selector' => 'html',
            'declarations' => [
                'scroll-behavior' => 'auto',
            ],
            'multiline' => false,
        ],
        [
            'selector' => '*, *::before, *::after',
            'declarations' => [
                'animation-duration' => '0.01ms !important',
                'animation-iteration-count' => '1 !important',
                'scroll-behavior' => 'auto !important',
                'transition-duration' => '0.01ms !important',
            ],
        ],
    ];

    $headerSelector = 'body[data-hero-immersive="true"] > header,' . "\n"
        . 'body[data-hero-immersive="true"] header[data-site-header]';

    $headerDeclarations = [
        'opacity' => '0',
        'pointer-events' => 'none',
        'transition' => 'opacity 0.4s ease-out',
    ];

    $dropfallSteps = [
        '0%' => [
            'transform' => 'translateY(0)',
            'opacity' => '0',
        ],
        '10%' => [
            'opacity' => '0.9',
        ],
        '90%' => [
            'opacity' => '0.7',
        ],
        '100%' => [
            'transform' => 'translateY(110vh)',
            'opacity' => '0',
        ],
    ];

    $document = '';

    $document .= '@import "tailwindcss";' . "\n\n";

    $document .= renderRule(':root', $rootVariables) . "\n";
    $document .= renderRule('@theme inline', $themeVariables) . "\n";

    $document .= renderRule('*', ['box-sizing' => 'border-box'], false);
    $document .= renderRule('html', ['scroll-behavior' => 'smooth'], false);
    $document .= renderRule('body', $bodyDeclarations);
    $document .= renderRule('a', ['color' => 'inherit'], false);
    $document .= renderRule('button, input, textarea', ['font' => 'inherit'], false);
    $document .= renderRule(
        '::selection',
        [
            'background' => 'var(--accent-tint)',
            'color' => 'var(--ink)',
        ],
        false
    );
    $document .= "\n";

    $document .= renderRule('.display', $displayDeclarations);
    $document .= renderRule('.eyebrow', $eyebrowDeclarations);
    $document .= renderRule('.focus-ring:focus-visible', $focusRingDeclarations);
    $document .= renderRule('.content-auto', $contentAutoDeclarations, false);
    $document .= "\n";

    $document .= renderMedia('(prefers-reduced-motion: reduce)', $reducedMotionRules) . "\n";

    $document .= '/* Header ausblenden solange PondExperience aktiv ist (data-hero-immersive) */' . "\n";
    $document .= renderRule($headerSelector, $headerDeclarations) . "\n";

    $document .= '/* Wassertropfen die frontal am Screen herunterlaufen (Splash-Overlay) */' . "\n";
    $document .= renderKeyframes('dropfall', $dropfallSteps);

    return $document;
}

$target = $argv[1] ?? 'globals.css';

if ($target === '') {
    fwrite(STDERR, "Aufruf: php globals.php <zieldatei>\n");
    exit(1);
}

$stylesheet = buildStylesheet();

if (file_put_contents($target, $stylesheet) === false) {
    fwrite(STDERR, 'Konnte Datei nicht schreiben: ' . $target . "\n");
    exit(1);
}
