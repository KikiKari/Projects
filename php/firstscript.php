<?php
// abstraction-provenance: {"artifact_sha256": "99a9d08e583823f5fadc03141bcd519671186f5cc91c1fabdefb8470e3c6b6b5", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "php"}
// firstscript.css — portiert nach php
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
// firstscript.css — portiert nach php
// Erzeugt die CSS-Struktur und schreibt sie in eine Datei.

$outFile = $argv[1] ?? null;
if ($outFile === null) {
    fwrite(STDERR, "Usage: php " . basename(__FILE__) . " <output-file>\n");
    exit(1);
}

$comments = [
    '/* abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"} */',
    '/* firstscript.html — portiert nach css */',
    '/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html */',
    '/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html */',
    '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */',
];

$rules = [
    [
        'selector' => 'body',
        'declarations' => [
            ['margin', '0'],
            ['padding', '0'],
            ['font-family', 'sans-serif'],
        ],
    ],
    [
        'selector' => '.header-wrapper',
        'declarations' => [
            ['role', 'banner'],
        ],
    ],
    [
        'selector' => '.header',
        'declarations' => [
            ['display', 'flex'],
            ['justify-content', 'space-between'],
            ['align-items', 'center'],
            ['padding', '10px'],
        ],
    ],
    [
        'selector' => '.headertitle a',
        'declarations' => [
            ['text-decoration', 'none'],
            ['color', 'inherit'],
        ],
    ],
    [
        'selector' => '.rel',
        'declarations' => [
            ['role', 'navigation'],
            ['aria-label', 'related navigation'],
        ],
    ],
    [
        'selector' => '.content-wrapper',
        'declarations' => [
            ['display', 'flex'],
        ],
    ],
    [
        'selector' => '.content',
        'declarations' => [
            ['display', 'flex'],
        ],
    ],
    [
        'selector' => '.sidebar',
        'declarations' => [
            ['width', '250px'],
            ['padding', '20px'],
        ],
    ],
    [
        'selector' => '.sidebar h3',
        'declarations' => [
            ['margin-top', '1.5em'],
        ],
    ],
    [
        'selector' => '.sidebar ul',
        'declarations' => [
            ['list-style-type', 'none'],
            ['padding-left', '0'],
        ],
    ],
    [
        'selector' => '.sidebar li',
        'declarations' => [
            ['margin-bottom', '5px'],
        ],
    ],
    [
        'selector' => '.sidebar .toctree-l1 a',
        'declarations' => [
            ['text-decoration', 'none'],
        ],
    ],
    [
        'selector' => '.sidebar .toctree-l1.current a',
        'declarations' => [
            ['font-weight', 'bold'],
        ],
    ],
    [
        'selector' => '.sidebar .caption',
        'declarations' => [
            ['role', 'heading'],
            ['font-weight', 'bold'],
            ['margin-top', '20px'],
        ],
    ],
    [
        'selector' => '.search',
        'declarations' => [
            ['margin-top', '10px'],
        ],
    ],
    [
        'selector' => '.search input[type="text"]',
        'declarations' => [
            ['width', '100%'],
            ['box-sizing', 'border-box'],
        ],
    ],
    [
        'selector' => '.document',
        'declarations' => [
            ['flex-grow', '1'],
            ['padding', '20px'],
        ],
    ],
    [
        'selector' => '.documentwrapper',
        'declarations' => [
            ['display', 'flex'],
        ],
    ],
    [
        'selector' => '.bodywrapper',
        'declarations' => [
            ['flex-grow', '1'],
        ],
    ],
    [
        'selector' => '.body',
        'declarations' => [
            ['role', 'main'],
        ],
    ],
    [
        'selector' => '.section',
        'declarations' => [
            ['margin-bottom', '30px'],
        ],
    ],
    [
        'selector' => '.section h1',
        'declarations' => [
            ['border-bottom', '1px solid #ccc'],
            ['padding-bottom', '10px'],
        ],
    ],
    [
        'selector' => '.highlight-default',
        'declarations' => [
            ['background-color', '#f5f5f5'],
            ['padding', '10px'],
            ['overflow-x', 'auto'],
        ],
    ],
    [
        'selector' => '.highlight pre',
        'declarations' => [
            ['margin', '0'],
            ['white-space', 'pre'],
        ],
    ],
    [
        'selector' => '.footer-wrapper',
        'declarations' => [
            ['clear', 'both'],
        ],
    ],
    [
        'selector' => '.footer',
        'declarations' => [
            ['display', 'flex'],
            ['justify-content', 'space-between'],
            ['align-items', 'center'],
            ['padding', '10px'],
            ['border-top', '1px solid #ccc'],
        ],
    ],
    [
        'selector' => '.footer .left',
        'declarations' => [
            ['flex', '1'],
        ],
    ],
    [
        'selector' => '.footer .right',
        'declarations' => [
            ['flex', '1'],
            ['text-align', 'right'],
        ],
    ],
    [
        'selector' => '.clearer',
        'declarations' => [
            ['clear', 'both'],
        ],
    ],
];

function renderCss(array $comments, array $rules): string
{
    $parts = [];
    if ($comments !== []) {
        $parts[] = implode("\n", $comments);
    }

    $ruleParts = [];
    foreach ($rules as $rule) {
        $lines = [];
        $lines[] = $rule['selector'] . ' {';
        foreach ($rule['declarations'] as $decl) {
            $lines[] = '  ' . $decl[0] . ': ' . $decl[1] . ';';
        }
        $lines[] = '}';
        $ruleParts[] = implode("\n", $lines);
    }

    if ($ruleParts !== []) {
        $parts[] = implode("\n\n", $ruleParts);
    }

    return implode("\n\n", $parts) . "\n";
}

$css = renderCss($comments, $rules);

if (file_put_contents($outFile, $css) === false) {
    fwrite(STDERR, "Fehler: Konnte Datei nicht schreiben: $outFile\n");
    exit(1);
}
