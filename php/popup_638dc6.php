<?php
// abstraction-provenance: {"artifact_sha256": "56b1aaee3feb970172561d9437a8e152e8b3e6c30680151bf0484736957a7cdf", "source_sha256": "638dc60323e7b18098ef0f5b3cef4b90dd9bb4ffeca2fdedb49c5b2aebbe59c3", "target_language": "php"}
// popup.css — portiert nach php
// Quelle: css, Projects@abstractions:css/popup.css
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt popup.css aus einer strukturierten Beschreibung und schreibt das
 * Ergebnis ueber einen Aufrufparameter in eine Datei.
 *
 * Aufruf: php popup.php [zieldatei]
 */

/**
 * Gibt die Deklarationen eines Blocks aus, eine pro Zeile.
 *
 * @param array<int, array{0: string, 1: string}> $declarations
 */
function css_declarations(array $declarations, int $indent): string
{
    $pad = str_repeat('  ', $indent);
    $out = '';
    foreach ($declarations as $declaration) {
        $out .= $pad . $declaration[0] . ': ' . $declaration[1] . ";\n";
    }
    return $out;
}

/**
 * Gibt einen einzelnen Knoten (Kommentar, Regel oder At-Rule) aus.
 */
function css_block(array $node, int $indent): string
{
    $pad = str_repeat('  ', $indent);

    if (isset($node['comment'])) {
        return $pad . '/* ' . $node['comment'] . ' */';
    }

    if (isset($node['at'])) {
        return $pad . $node['at'] . " {\n"
            . css_children($node['children'], $indent + 1)
            . $pad . '}';
    }

    return $pad . $node['selector'] . " {\n"
        . css_declarations($node['declarations'], $indent + 1)
        . $pad . '}';
}

/**
 * Gibt eine Knotenliste aus. Aufeinanderfolgende Kommentare werden ohne
 * Leerzeile aneinandergehaengt, alle anderen Bloecke durch eine Leerzeile
 * getrennt.
 */
function css_children(array $nodes, int $indent): string
{
    $blocks = [];
    foreach ($nodes as $node) {
        $blocks[] = css_block($node, $indent);
    }

    $out = '';
    $previousWasComment = false;
    foreach ($blocks as $index => $block) {
        $isComment = str_starts_with(ltrim($block), '/*');
        if ($index > 0 && !($isComment && $previousWasComment)) {
            $out .= "\n";
        }
        $out .= $block . "\n";
        $previousWasComment = $isComment;
    }
    return $out;
}

/* ------------------------------------------------------------------ */
/* Struktur des Stylesheets                                            */
/* ------------------------------------------------------------------ */

$stylesheet = [
    ['comment' => 'abstraction-provenance: {"artifact_sha256": "9a98ca6b7904c136087b8d4d69db570323e127c17f3231983fad5ab0ede46fb9", "source_sha256": "460df65e46318ad1986c44053aeaeda0d4be58e1787c4233154a42f92badec94", "target_language": "css"}'],
    ['comment' => 'popup.html — portiert nach css'],
    ['comment' => 'Quelle: html, Projects@Telegram-Monitor:plugin/extension/popup.html'],
    ['comment' => 'Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py'],

    [
        'selector' => ':root',
        'declarations' => [
            ['--bg', '#0f1115'],
            ['--card', '#171a21'],
            ['--line', '#262b36'],
            ['--text', '#f2f4f8'],
            ['--muted', '#9aa3b2'],
            ['--accent', '#fe2c55'],
            ['--ok', '#22c55e'],
            ['color-scheme', 'dark'],
        ],
    ],

    [
        'at' => '@media (prefers-color-scheme: light)',
        'children' => [
            [
                'selector' => ':root',
                'declarations' => [
                    ['--bg', '#fff'],
                    ['--card', '#f6f7f9'],
                    ['--line', '#e3e6ea'],
                    ['--text', '#16191d'],
                    ['--muted', '#6b7280'],
                ],
            ],
        ],
    ],

    [
        'selector' => '*',
        'declarations' => [
            ['box-sizing', 'border-box'],
        ],
    ],

    [
        'selector' => 'body',
        'declarations' => [
            ['margin', '0'],
            ['width', '420px'],
            ['max-height', '600px'],
            ['overflow', 'auto'],
            ['background', 'var(--bg)'],
            ['color', 'var(--text)'],
            ['font', '14px/1.45 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'],
        ],
    ],

    [
        'selector' => '.wrap',
        'declarations' => [
            ['padding', '12px'],
        ],
    ],

    [
        'selector' => 'header',
        'declarations' => [
            ['display', 'flex'],
            ['gap', '8px'],
            ['align-items', 'center'],
            ['margin-bottom', '10px'],
        ],
    ],

    [
        'selector' => 'h1',
        'declarations' => [
            ['font-size', '14px'],
            ['margin', '0'],
            ['font-weight', '650'],
            ['flex', '1'],
        ],
    ],

    [
        'selector' => '.badge',
        'declarations' => [
            ['font-size', '11px'],
            ['font-weight', '700'],
            ['padding', '3px 9px'],
            ['border-radius', '99px'],
            ['background', '#2a2f3a'],
            ['color', 'var(--muted)'],
            ['display', 'inline-flex'],
            ['align-items', 'center'],
            ['gap', '5px'],
        ],
    ],

    [
        'selector' => '.badge.live',
        'declarations' => [
            ['background', 'var(--accent)'],
            ['color', '#fff'],
        ],
    ],

    [
        'selector' => '.badge .dot',
        'declarations' => [
            ['width', '6px'],
            ['height', '6px'],
            ['border-radius', '50%'],
            ['background', 'currentColor'],
        ],
    ],

    [
        'selector' => '.badge.live .dot',
        'declarations' => [
            ['animation', 'pulse 1.6s infinite'],
        ],
    ],

    [
        'at' => '@keyframes pulse',
        'children' => [
            [
                'selector' => '0%, 100%',
                'declarations' => [
                    ['opacity', '1'],
                ],
            ],
            [
                'selector' => '50%',
                'declarations' => [
                    ['opacity', '.25'],
                ],
            ],
        ],
    ],

    [
        'selector' => '.row',
        'declarations' => [
            ['display', 'flex'],
            ['gap', '6px'],
            ['flex-wrap', 'wrap'],
            ['align-items', 'center'],
            ['margin-bottom', '8px'],
        ],
    ],

    [
        'selector' => 'input, select, button',
        'declarations' => [
            ['font', 'inherit'],
            ['border-radius', '7px'],
            ['border', '1px solid var(--line)'],
            ['background', 'var(--card)'],
            ['color', 'var(--text)'],
            ['padding', '6px 9px'],
        ],
    ],

    [
        'selector' => 'button',
        'declarations' => [
            ['cursor', 'pointer'],
            ['font-weight', '600'],
        ],
    ],

    [
        'selector' => 'button.primary',
        'declarations' => [
            ['background', 'var(--accent)'],
            ['border-color', 'var(--accent)'],
            ['color', '#fff'],
        ],
    ],

    [
        'selector' => '.player',
        'declarations' => [
            ['position', 'relative'],
            ['width', '100%'],
            ['aspect-ratio', '9/16'],
            ['max-height', '360px'],
            ['background', '#000'],
            ['border-radius', '10px'],
            ['overflow', 'hidden'],
            ['border', '1px solid var(--line)'],
            ['margin', '8px 0'],
        ],
    ],

    [
        'selector' => '.player iframe',
        'declarations' => [
            ['position', 'absolute'],
            ['inset', '0'],
            ['width', '100%'],
            ['height', '100%'],
            ['border', '0'],
        ],
    ],

    [
        'selector' => '.placeholder',
        'declarations' => [
            ['position', 'absolute'],
            ['inset', '0'],
            ['display', 'flex'],
            ['flex-direction', 'column'],
            ['gap', '6px'],
            ['align-items', 'center'],
            ['justify-content', 'center'],
            ['color', 'var(--muted)'],
            ['text-align', 'center'],
            ['padding', '16px'],
            ['font-size', '13px'],
        ],
    ],

    [
        'selector' => '.card',
        'declarations' => [
            ['background', 'var(--card)'],
            ['border', '1px solid var(--line)'],
            ['border-radius', '10px'],
            ['padding', '10px 12px'],
            ['margin-bottom', '8px'],
        ],
    ],

    [
        'selector' => 'h2',
        'declarations' => [
            ['font-size', '11px'],
            ['text-transform', 'uppercase'],
            ['letter-spacing', '.05em'],
            ['color', 'var(--muted)'],
            ['margin', '0 0 6px'],
            ['font-weight', '650'],
        ],
    ],

    [
        'selector' => '.meta',
        'declarations' => [
            ['color', 'var(--muted)'],
            ['font-size', '12.5px'],
        ],
    ],

    [
        'selector' => '.strong',
        'declarations' => [
            ['color', 'var(--text)'],
            ['font-weight', '600'],
        ],
    ],

    [
        'selector' => '.stream',
        'declarations' => [
            ['display', 'flex'],
            ['gap', '8px'],
            ['padding', '5px 0'],
            ['border-bottom', '1px solid var(--line)'],
            ['font-size', '12.5px'],
        ],
    ],

    [
        'selector' => '.stream:last-child',
        'declarations' => [
            ['border-bottom', '0'],
        ],
    ],

    [
        'selector' => '.stream .when',
        'declarations' => [
            ['color', 'var(--muted)'],
            ['white-space', 'nowrap'],
            ['font-variant-numeric', 'tabular-nums'],
        ],
    ],

    [
        'selector' => '.stream .t',
        'declarations' => [
            ['flex', '1'],
            ['min-width', '0'],
            ['overflow', 'hidden'],
            ['text-overflow', 'ellipsis'],
            ['white-space', 'nowrap'],
        ],
    ],

    [
        'selector' => '.stream.now',
        'declarations' => [
            ['color', 'var(--accent)'],
            ['font-weight', '650'],
        ],
    ],

    [
        'selector' => '.err',
        'declarations' => [
            ['background', '#3a1d22'],
            ['border', '1px solid #5c2a33'],
            ['color', '#ffb4c0'],
            ['padding', '8px 10px'],
            ['border-radius', '8px'],
            ['font-size', '12.5px'],
            ['margin-bottom', '8px'],
        ],
    ],

    [
        'at' => '@media (prefers-color-scheme: light)',
        'children' => [
            [
                'selector' => '.err',
                'declarations' => [
                    ['background', '#fdeceb'],
                    ['border-color', '#f5c6c2'],
                    ['color', '#b91c1c'],
                ],
            ],
        ],
    ],

    [
        'selector' => '.note',
        'declarations' => [
            ['font-size', '11.5px'],
            ['color', 'var(--muted)'],
            ['line-height', '1.4'],
            ['margin-top', '8px'],
        ],
    ],

    [
        'selector' => 'a',
        'declarations' => [
            ['color', 'var(--accent)'],
        ],
    ],
];

/* ------------------------------------------------------------------ */
/* Ausgabe                                                             */
/* ------------------------------------------------------------------ */

$target = $argv[1] ?? 'popup.css';
$css = css_children($stylesheet, 0);

if (file_put_contents($target, $css) === false) {
    fwrite(STDERR, "Fehler: '" . $target . "' konnte nicht geschrieben werden.\n");
    exit(1);
}
