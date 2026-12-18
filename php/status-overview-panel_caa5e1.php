<?php
// abstraction-provenance: {"artifact_sha256": "34305d041f206cb355bc4e1602da6478e99aab62201d02acdf28e27ef9e6d46e", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "php"}
// status-overview-panel.css — portiert nach php
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py
$rules = [
    [
        'selector' => '.overview-row',
        'declarations' => [
            'display' => 'grid',
            'grid-template-columns' => '24px minmax(0,1fr) 11px 22px auto',
            'gap' => '7px',
            'align-items' => 'center',
            'margin' => '6px 0',
        ],
    ],
    [
        'selector' => '.overview-row input',
        'declarations' => [
            'min-width' => '0',
            'width' => '100%',
        ],
    ],
    [
        'selector' => '.overview-state',
        'declarations' => [
            'width' => '11px',
            'height' => '11px',
            'border-radius' => '50%',
            'background' => '#888',
        ],
    ],
    [
        'selector' => '.overview-state.online',
        'declarations' => [
            'background' => 'var(--good)',
            'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)',
        ],
    ],
    [
        'selector' => '.overview-state.offline',
        'declarations' => [
            'background' => 'var(--bad)',
            'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)',
        ],
    ],
    [
        'selector' => '.overview-state.checking',
        'declarations' => [
            'background' => 'var(--warn)',
        ],
    ],
    [
        'selector' => '.overview-state.error',
        'declarations' => [
            'background' => '#e6c200',
        ],
    ],
    [
        'selector' => '.overview-count',
        'declarations' => [
            'font-size' => '11px',
            'text-align' => 'center',
            'font-variant-numeric' => 'tabular-nums',
        ],
    ],
    [
        'selector' => '.overview-actions',
        'declarations' => [
            'display' => 'grid',
            'grid-template-columns' => '44px repeat(2,minmax(0,1fr))',
            'gap' => '6px',
            'align-items' => 'stretch',
        ],
    ],
    [
        'selector' => '.overview-actions button',
        'declarations' => [
            'min-width' => '0',
            'padding' => '8px 2px',
            'font-size' => '11px',
            'white-space' => 'nowrap',
        ],
    ],
    [
        'selector' => '#overview-rows',
        'declarations' => [
            'display' => 'flex',
            'flex-direction' => 'column',
        ],
    ],
    [
        'selector' => '.monitor-settings > label:not(.option-row)',
        'declarations' => [
            'display' => 'block',
            'margin' => '12px 0',
        ],
    ],
    [
        'selector' => '.monitor-settings .option-row input',
        'declarations' => [
            'appearance' => 'auto',
            'width' => '13px',
            'height' => '13px',
            'min-width' => '13px',
            'background' => 'none',
        ],
    ],
    [
        'selector' => '.overview-link',
        'declarations' => [
            'padding' => '8px 0',
            'border-bottom' => '1px solid #bbb',
            'overflow-wrap' => 'anywhere',
        ],
    ],
    [
        'selector' => '.overview-link p',
        'declarations' => [
            'margin' => '4px 0',
        ],
    ],
    [
        'selector' => '.overview-row .overview-retry',
        'declarations' => [
            'width' => '24px',
            'min-width' => '24px',
            'height' => '26px',
            'min-height' => '26px',
            'padding' => '0',
            'background-image' => 'var(--icon-reset)',
            'background-size' => '20px',
            'background-position' => 'center',
            'background-repeat' => 'no-repeat',
        ],
    ],
    [
        'selector' => '.top-setting input',
        'declarations' => [
            'appearance' => 'auto',
            '-webkit-appearance' => 'checkbox',
            'width' => '13px',
            'height' => '13px',
            'min-width' => '13px',
            'background' => 'none',
        ],
    ],
    [
        'selector' => '.overview-visually-hidden',
        'declarations' => [
            'position' => 'absolute',
            'width' => '1px',
            'height' => '1px',
            'padding' => '0',
            'margin' => '-1px',
            'overflow' => 'hidden',
            'clip' => 'rect(0,0,0,0)',
            'white-space' => 'nowrap',
            'border' => '0',
        ],
    ],
    [
        'selector' => '.overview-row[hidden]',
        'declarations' => [
            'display' => 'none',
        ],
    ],
];

function renderStylesheet(array $rules): string
{
    $css = '';

    foreach ($rules as $rule) {
        $css .= $rule['selector'] . " {\n";

        foreach ($rule['declarations'] as $property => $value) {
            $css .= '  ' . $property . ': ' . $value . ";\n";
        }

        $css .= "}\n";
    }

    return $css;
}

$target = $argv[1] ?? null;

if ($target === null || $target === '') {
    fwrite(STDERR, "Usage: php status-overview-panel.php <output-file>\n");
    exit(1);
}

$css = renderStylesheet($rules);

if (file_put_contents($target, $css, LOCK_EX) === false) {
    fwrite(STDERR, "Could not write file: " . $target . "\n");
    exit(1);
}
