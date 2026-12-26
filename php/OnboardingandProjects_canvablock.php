<?php
// abstraction-provenance: {"artifact_sha256": "48a981ad55f26be15af3165c13be09b080e5f337e572c226dea66c3ce37343f1", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "php"}
// OnboardingandProjects_canvablock.css — portiert nach php
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt die Datei OnboardingandProjects_canvablock.css.
 * Aufruf (CLI): php OnboardingandProjects_canvablock.php [zieldatei]
 * Aufruf (Web): OnboardingandProjects_canvablock.php?out=zieldatei
 */

/**
 * Rendert eine Deklarationsliste. Integer-Schluessel enthalten Kommentarzeilen,
 * String-Schluessel sind CSS-Eigenschaften.
 */
function renderDeclarations(array $declarations, int $indentLevel): string
{
    $pad = str_repeat('  ', $indentLevel);
    $out = '';
    foreach ($declarations as $key => $value) {
        if (is_int($key)) {
            $out .= $pad . $value . "\n";
            continue;
        }
        $out .= $pad . $key . ': ' . $value . ";\n";
    }
    return $out;
}

/**
 * Rendert eine Regel. Einzelner Selektor oder Liste von Selektoren.
 */
function renderRule($selectors, array $declarations): string
{
    $selectorText = is_array($selectors) ? implode(",\n", $selectors) : $selectors;
    return $selectorText . " {\n" . renderDeclarations($declarations, 1) . "}";
}

/**
 * Rendert eine @keyframes-Regel.
 */
function renderKeyframes(string $name, array $frames): string
{
    $out = '@keyframes ' . $name . " {\n";
    foreach ($frames as $frame) {
        $offsets = $frame['offsets'];
        $offsetText = is_array($offsets) ? implode(",\n  ", $offsets) : $offsets;
        $out .= '  ' . $offsetText . " {\n";
        $out .= renderDeclarations($frame['decls'], 2);
        $out .= "  }\n";
    }
    $out .= '}';
    return $out;
}

// ===== Tokens =====

$colorTokens = [
    '--bg' => '#FAF8F4',
    '--surface' => '#FFFFFF',
    '--surface-2' => '#F1EEE7',
    '--ink' => '#1B1A17',
    '--ink-2' => '#3C3A34',
    '--muted' => '#6E6A61',
    '--line' => '#E5E1D8',
    '--line-strong' => '#D4CFC3',
    '--accent' => '#A8542F',
    '--accent-press' => '#8E4526',
    '--accent-tint' => '#F1E5DD',
    '--on-accent' => '#FFFFFF',
    '--accent-2' => '#2E7D7B',
    '--accent-2-press' => '#225E5B',
    '--accent-3' => '#C77D2E',
    '--footer-bg' => '#191815',
    '--footer-fg' => '#EFEAE0',
    '--footer-muted' => '#9A958A',
];

$typeTokens = [
    '--font-display' => "'Newsreader', Georgia, 'Times New Roman', serif",
    '--font-sans' => "'Hanken Grotesk', system-ui, -apple-system, sans-serif",
    '--font-mono' => "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace",
];

$radiusTokens = [
    '--radius-sm' => '6px',
    '--radius-md' => '10px',
    '--radius-lg' => '18px',
    '--radius-pill' => '999px',
];

$shadowTokens = [
    '--shadow-sm' => '0 1px 2px rgba(27, 26, 23, .06)',
    '--shadow-md' => '0 10px 30px -16px rgba(27, 26, 23, .22)',
    '--shadow-lg' => '0 34px 70px -34px rgba(27, 26, 23, .32)',
];

$rootDecls = ['/* ===== Color tokens ===== */'];
foreach ($colorTokens as $prop => $value) {
    $rootDecls[$prop] = $value;
}
$rootDecls[] = '/* ===== Type tokens ===== */';
foreach ($typeTokens as $prop => $value) {
    $rootDecls[$prop] = $value;
}
$rootDecls[] = '/* ===== Radius tokens ===== */';
foreach ($radiusTokens as $prop => $value) {
    $rootDecls[$prop] = $value;
}
$rootDecls[] = '/* ===== Shadow tokens ===== */';
foreach ($shadowTokens as $prop => $value) {
    $rootDecls[$prop] = $value;
}

// ===== Keyframes =====

$keyframes = [
    'verbIn' => [
        [
            'offsets' => 'from',
            'decls' => [
                'opacity' => '0',
                'transform' => 'translateY(.55em)',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'opacity' => '1',
                'transform' => 'none',
            ],
        ],
    ],
    'orbFloat' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'transform' => 'translateY(0)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'translateY(-9px)',
            ],
        ],
    ],
    'orbShimmer' => [
        [
            'offsets' => 'from',
            'decls' => [
                'transform' => 'rotate(0deg)',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'transform' => 'rotate(360deg)',
            ],
        ],
    ],
    'stripeMove' => [
        [
            'offsets' => 'from',
            'decls' => [
                'background-position' => '0 0',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'background-position' => '12px 0',
            ],
        ],
    ],
    'softGlow' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'opacity' => '.55',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'opacity' => '.9',
            ],
        ],
    ],
    'auroraFlicker' => [
        ['offsets' => '0%', 'decls' => ['opacity' => '.32']],
        ['offsets' => '12%', 'decls' => ['opacity' => '.72']],
        ['offsets' => '24%', 'decls' => ['opacity' => '.4']],
        ['offsets' => '38%', 'decls' => ['opacity' => '.85']],
        ['offsets' => '52%', 'decls' => ['opacity' => '.46']],
        ['offsets' => '66%', 'decls' => ['opacity' => '.78']],
        ['offsets' => '80%', 'decls' => ['opacity' => '.5']],
        ['offsets' => '100%', 'decls' => ['opacity' => '.34']],
    ],
    'auroraDrift' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'transform' => 'translateY(0) rotate(0deg) scale(1)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'translateY(-6%) rotate(9deg) scale(1.09)',
            ],
        ],
    ],
    'auroraHue' => [
        [
            'offsets' => 'from',
            'decls' => [
                'filter' => 'blur(7px) hue-rotate(-22deg)',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'filter' => 'blur(10px) hue-rotate(46deg)',
            ],
        ],
    ],
    'heroKenburns' => [
        [
            'offsets' => '0%',
            'decls' => [
                'transform' => 'scale(1.06) translate(0, 0)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'scale(1.14) translate(-2.5%, -2%)',
            ],
        ],
        [
            'offsets' => '100%',
            'decls' => [
                'transform' => 'scale(1.06) translate(0, 0)',
            ],
        ],
    ],
    'cloudDrift1' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'transform' => 'translate(0, 0)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'translate(10%, -6%)',
            ],
        ],
    ],
    'cloudDrift2' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'transform' => 'translate(0, 0)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'translate(-9%, 5%)',
            ],
        ],
    ],
    'cloudDrift3' => [
        [
            'offsets' => ['0%', '100%'],
            'decls' => [
                'transform' => 'translate(0, 0)',
            ],
        ],
        [
            'offsets' => '50%',
            'decls' => [
                'transform' => 'translate(6%, 8%)',
            ],
        ],
    ],
    'auroraSpin' => [
        [
            'offsets' => 'from',
            'decls' => [
                'transform' => 'rotate(0deg)',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'transform' => 'rotate(360deg)',
            ],
        ],
    ],
    'cloudOrbit' => [
        [
            'offsets' => 'from',
            'decls' => [
                'transform' => 'rotate(0deg)',
            ],
        ],
        [
            'offsets' => 'to',
            'decls' => [
                'transform' => 'rotate(360deg)',
            ],
        ],
    ],
];

// ===== Dokument zusammenbauen =====

$blocks = [];

$blocks[] = implode("\n", [
    '/* abstraction-provenance: {"artifact_sha256": "780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "css"} */',
    '/* OnboardingandProjects_canvablock.html — portiert nach css */',
    '/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */',
    '/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */',
]);

$blocks[] = renderRule(':root', $rootDecls);

$blocks[] = renderRule('*', [
    'box-sizing' => 'border-box',
]);

$blocks[] = renderRule(['html', 'body'], [
    'margin' => '0',
    'padding' => '0',
]);

$blocks[] = renderRule('body', [
    'background' => 'var(--bg)',
]);

$blocks[] = renderRule('a', [
    'color' => 'inherit',
]);

foreach ($keyframes as $name => $frames) {
    $blocks[] = renderKeyframes($name, $frames);
}

$blocks[] = renderRule('::selection', [
    'background' => 'var(--accent-tint)',
    'color' => 'var(--ink)',
]);

$css = implode("\n\n", $blocks) . "\n";

// ===== Parameter und Ausgabe =====

$defaultTarget = 'OnboardingandProjects_canvablock.css';

if (PHP_SAPI === 'cli') {
    $target = $argv[1] ?? $defaultTarget;
} else {
    $target = $_GET['out'] ?? $defaultTarget;
}

$written = file_put_contents($target, $css);

if ($written === false) {
    if (PHP_SAPI === 'cli' && defined('STDERR')) {
        fwrite(STDERR, "Fehler: '" . $target . "' konnte nicht geschrieben werden.\n");
    } else {
        http_response_code(500);
        echo "Fehler: '" . htmlspecialchars($target, ENT_QUOTES, 'UTF-8') . "' konnte nicht geschrieben werden.\n";
    }
    exit(1);
}

if (PHP_SAPI === 'cli') {
    fwrite(STDOUT, $target . ' (' . $written . " Bytes)\n");
} else {
    header('Content-Type: text/plain; charset=utf-8');
    echo $target . ' (' . $written . " Bytes)\n";
}
