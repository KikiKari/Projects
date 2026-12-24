<?php
// abstraction-provenance: {"artifact_sha256": "9bf05ad5a9e64453dd6e66d57b26ce2b4d621335576c24fd61d97dd359257389", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "php"}
// artifact_template.css — portiert nach php
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
function cssRule(string $selector, array $declarations): array
{
    return [
        'type' => 'rule',
        'selector' => $selector,
        'declarations' => $declarations,
    ];
}

function cssDeclarations(array $declarations, string $indent = '  '): string
{
    $output = '';

    foreach ($declarations as $property => $value) {
        $output .= $indent . $property . ':' . $value . ";\n";
    }

    return $output;
}

function renderCss(array $nodes): string
{
    $output = '';

    foreach ($nodes as $node) {
        if ($node['type'] === 'comment') {
            $output .= '/* ' . $node['text'] . " */\n";
            continue;
        }

        if ($node['type'] === 'keyframes') {
            $output .= '@keyframes ' . $node['name'] . "{\n";

            foreach ($node['frames'] as $frame) {
                $output .= $frame['selector'] . "{\n";
                $output .= cssDeclarations($frame['declarations']);
                $output .= "}\n";
            }

            $output .= "}\n";
            continue;
        }

        $output .= $node['selector'] . "{\n";
        $output .= cssDeclarations($node['declarations']);
        $output .= "}\n";
    }

    return $output;
}

$document = [
    [
        'type' => 'comment',
        'text' => 'abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"}',
    ],
    [
        'type' => 'comment',
        'text' => 'artifact_template.html — portiert nach css',
    ],
    [
        'type' => 'comment',
        'text' => 'Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html',
    ],
    [
        'type' => 'comment',
        'text' => 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py',
    ],

    cssRule(':root', [
        '--bg' => '#ffffff',
        '--soft' => '#f6f7f9',
        '--line' => '#e3e6ea',
        '--text' => '#16191d',
        '--muted' => '#6b7280',
        '--accent' => '#2481cc',
        '--accent-soft' => '#e8f2fb',
        '--discord' => '#5865f2',
        '--discord-soft' => '#eceefe',
        '--ok' => '#15803d',
        '--ok-soft' => '#e7f6ec',
        '--err' => '#b91c1c',
        '--err-soft' => '#fdeceb',
        '--warn' => '#b45309',
        '--warn-soft' => '#fdf3e3',
        'color-scheme' => 'light',
    ]),
    cssRule('*', [
        'box-sizing' => 'border-box',
    ]),
    cssRule('body', [
        'margin' => '0',
        'background' => 'var(--bg)',
        'color' => 'var(--text)',
        'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
    ]),
    cssRule('.wrap', [
        'max-width' => '940px',
        'margin' => '0 auto',
        'padding' => '4px 2px 40px',
    ]),
    cssRule('h1', [
        'font-size' => '20px',
        'margin' => '0 0 4px',
    ]),
    cssRule('h2', [
        'font-size' => '14px',
        'margin' => '26px 0 10px',
        'text-transform' => 'uppercase',
        'letter-spacing' => '.05em',
        'color' => 'var(--muted)',
        'font-weight' => '650',
    ]),
    cssRule('.sub', [
        'color' => 'var(--muted)',
        'font-size' => '13px',
        'margin' => '0 0 12px',
    ]),
    cssRule('.bar', [
        'display' => 'flex',
        'gap' => '8px',
        'flex-wrap' => 'wrap',
        'align-items' => 'center',
        'margin' => '12px 0 6px',
    ]),
    cssRule('select,input', [
        'font' => 'inherit',
        'border' => '1px solid var(--line)',
        'border-radius' => '8px',
        'padding' => '7px 10px',
        'background' => 'var(--bg)',
        'color' => 'var(--text)',
    ]),
    cssRule('button', [
        'font' => 'inherit',
        'font-weight' => '600',
        'border' => '1px solid var(--line)',
        'background' => 'var(--bg)',
        'color' => 'var(--text)',
        'border-radius' => '8px',
        'padding' => '7px 13px',
        'cursor' => 'pointer',
    ]),
    cssRule('button.primary', [
        'background' => 'var(--accent)',
        'border-color' => 'var(--accent)',
        'color' => '#fff',
    ]),
    cssRule('button:disabled', [
        'opacity' => '.55',
        'cursor' => 'default',
    ]),
    cssRule('.live', [
        'display' => 'inline-flex',
        'align-items' => 'center',
        'gap' => '7px',
        'font-size' => '12.5px',
        'color' => 'var(--muted)',
        'font-weight' => '600',
    ]),
    cssRule('.dot', [
        'width' => '9px',
        'height' => '9px',
        'border-radius' => '50%',
        'background' => 'var(--ok)',
        'animation' => 'pulse 1.8s infinite',
    ]),
    cssRule('.dot.paused', [
        'background' => 'var(--muted)',
        'animation' => 'none',
    ]),
    cssRule('.dot.err', [
        'background' => 'var(--err)',
        'animation' => 'none',
    ]),
    [
        'type' => 'keyframes',
        'name' => 'pulse',
        'frames' => [
            [
                'selector' => '0%,100%',
                'declarations' => ['opacity' => '1'],
            ],
            [
                'selector' => '50%',
                'declarations' => ['opacity' => '.3'],
            ],
        ],
    ],
    cssRule('.chips', [
        'display' => 'flex',
        'gap' => '6px',
        'flex-wrap' => 'wrap',
        'margin' => '8px 0 4px',
    ]),
    cssRule('.chip', [
        'font-size' => '11.5px',
        'padding' => '3px 9px',
        'border-radius' => '99px',
        'background' => 'var(--ok-soft)',
        'color' => 'var(--ok)',
        'font-weight' => '650',
    ]),
    cssRule('.chip.off', [
        'background' => 'var(--soft)',
        'color' => 'var(--muted)',
    ]),
    cssRule('.chip.mode', [
        'background' => 'var(--accent-soft)',
        'color' => 'var(--accent)',
    ]),
    cssRule('.chip.warn', [
        'background' => 'var(--warn-soft)',
        'color' => 'var(--warn)',
    ]),
    cssRule('.card', [
        'border' => '1px solid var(--line)',
        'border-radius' => '12px',
        'padding' => '14px 16px',
        'margin-bottom' => '10px',
    ]),
    cssRule('.head', [
        'display' => 'flex',
        'gap' => '11px',
        'align-items' => 'flex-start',
    ]),
    cssRule('.avatar', [
        'width' => '38px',
        'height' => '38px',
        'border-radius' => '50%',
        'object-fit' => 'cover',
        'background' => 'var(--soft)',
        'flex' => 'none',
    ]),
    cssRule('.title', [
        'font-weight' => '650',
        'font-size' => '15px',
        'display' => 'flex',
        'gap' => '7px',
        'align-items' => 'center',
        'flex-wrap' => 'wrap',
    ]),
    cssRule('.meta', [
        'color' => 'var(--muted)',
        'font-size' => '12.5px',
        'margin-top' => '2px',
    ]),
    cssRule('.desc', [
        'font-size' => '13.5px',
        'margin-top' => '7px',
        'white-space' => 'pre-wrap',
    ]),
    cssRule('.tag', [
        'font-size' => '11px',
        'padding' => '2px 7px',
        'border-radius' => '5px',
        'background' => 'var(--soft)',
        'color' => 'var(--muted)',
        'font-weight' => '650',
    ]),
    cssRule('.tag.tg', [
        'background' => 'var(--accent-soft)',
        'color' => 'var(--accent)',
    ]),
    cssRule('.tag.dc', [
        'background' => 'var(--discord-soft)',
        'color' => 'var(--discord)',
    ]),
    cssRule('.tag.ok', [
        'background' => 'var(--ok-soft)',
        'color' => 'var(--ok)',
    ]),
    cssRule('.tag.no', [
        'background' => 'var(--err-soft)',
        'color' => 'var(--err)',
    ]),
    cssRule('.score', [
        'font-variant-numeric' => 'tabular-nums',
        'font-size' => '11.5px',
        'color' => 'var(--muted)',
        'border' => '1px solid var(--line)',
        'border-radius' => '5px',
        'padding' => '1px 6px',
    ]),
    cssRule('.stream', [
        'max-height' => '430px',
        'overflow' => 'auto',
        'border' => '1px solid var(--line)',
        'border-radius' => '10px',
        'padding' => '4px 12px',
        'margin-top' => '11px',
        'background' => 'var(--soft)',
    ]),
    cssRule('.post', [
        'border-left' => '3px solid var(--accent-soft)',
        'padding' => '6px 0 6px 11px',
        'margin' => '9px 0',
        'background' => 'var(--bg)',
        'border-radius' => '0 6px 6px 0',
        'padding-right' => '8px',
    ]),
    cssRule('.post.fresh', [
        'border-left-color' => 'var(--ok)',
        'background' => '#f3fbf5',
    ]),
    cssRule('.when', [
        'color' => 'var(--muted)',
        'font-size' => '12px',
    ]),
    cssRule('.txt', [
        'font-size' => '13.5px',
        'white-space' => 'pre-wrap',
        'margin-top' => '3px',
        'word-break' => 'break-word',
    ]),
    cssRule('.reac', [
        'font-size' => '12px',
        'color' => 'var(--muted)',
        'margin-top' => '4px',
    ]),
    cssRule('.new-badge', [
        'background' => 'var(--ok)',
        'color' => '#fff',
        'font-size' => '10.5px',
        'font-weight' => '700',
        'padding' => '1px 6px',
        'border-radius' => '4px',
        'margin-left' => '6px',
    ]),
    cssRule('.empty', [
        'color' => 'var(--muted)',
        'border' => '1px dashed var(--line)',
        'border-radius' => '10px',
        'padding' => '16px',
        'text-align' => 'center',
        'font-size' => '13.5px',
    ]),
    cssRule('.errbox', [
        'background' => 'var(--err-soft)',
        'border' => '1px solid #f5c6c2',
        'color' => 'var(--err)',
        'padding' => '9px 12px',
        'border-radius' => '8px',
        'font-size' => '13px',
        'margin-top' => '8px',
    ]),
    cssRule('.note', [
        'background' => 'var(--soft)',
        'border' => '1px solid var(--line)',
        'border-radius' => '10px',
        'padding' => '12px 14px',
        'font-size' => '13.5px',
        'color' => 'var(--muted)',
        'margin-top' => '18px',
    ]),
    cssRule('.note b', [
        'color' => 'var(--text)',
    ]),
    cssRule('code', [
        'background' => 'var(--soft)',
        'padding' => '1px 5px',
        'border-radius' => '4px',
        'font-size' => '12.5px',
        'font-family' => 'ui-monospace,SFMono-Regular,Menlo,monospace',
    ]),
    cssRule('a', [
        'color' => 'var(--accent)',
        'text-decoration' => 'none',
    ]),
    cssRule('a:hover', [
        'text-decoration' => 'underline',
    ]),
    cssRule('details', [
        'margin-top' => '20px',
        'border' => '1px solid var(--line)',
        'border-radius' => '12px',
        'padding' => '12px 14px',
    ]),
    cssRule('summary', [
        'cursor' => 'pointer',
        'font-weight' => '650',
        'font-size' => '14px',
    ]),
];

if ($argc < 2 || $argv[1] === '') {
    fwrite(STDERR, "Verwendung: php " . basename($argv[0]) . " <ausgabedatei>\n");
    exit(1);
}

$css = renderCss($document);
$bytesWritten = file_put_contents($argv[1], $css);

if ($bytesWritten === false) {
    fwrite(STDERR, "Fehler: Die Ausgabedatei konnte nicht geschrieben werden.\n");
    exit(1);
}
