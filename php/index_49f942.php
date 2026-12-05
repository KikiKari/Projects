<?php
// abstraction-provenance: {"artifact_sha256": "6bd1d9d956028813b4d2c1b1f55b2e877e67c83c480d7f9928dd9c68b309590b", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "php"}
// index.css — portiert nach php
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
/* abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"} */
/* index.css — portiert nach PHP */
/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html */
/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

declare(strict_types=1);

/**
 * Rendert eine Liste von CSS-Regeln (inkl. Kommentaren und At-Rules)
 * in ihre textuelle Darstellung.
 */
function renderRules(array $rules, int $level = 0): string
{
    $pad = str_repeat('  ', $level);
    $out = '';

    foreach ($rules as $rule) {
        if (isset($rule['comment'])) {
            $out .= $pad . '/* ' . $rule['comment'] . " */\n";
            continue;
        }

        if (isset($rule['at'])) {
            $out .= $pad . $rule['at'] . " {\n";
            $body = rtrim(renderRules($rule['rules'], $level + 1), "\n");
            $out .= $body . "\n" . $pad . "}\n\n";
            continue;
        }

        $out .= $pad . implode(",\n" . $pad, $rule['selectors']) . " {\n";
        foreach ($rule['declarations'] as $property => $value) {
            $out .= $pad . '  ' . $property . ': ' . $value . ";\n";
        }
        $out .= $pad . "}\n\n";
    }

    return $out;
}

$stylesheet = [
    ['comment' => 'Allgemeine Stilrichtlinien'],
    [
        'selectors' => ['body'],
        'declarations' => [
            'font-family' => 'Arial, sans-serif',
            'margin' => '0',
            'padding' => '0',
            'background-color' => '#f8f8f8',
            'color' => '#333',
        ],
    ],

    ['comment' => 'Header-Bereich'],
    [
        'selectors' => ['.header-wrapper'],
        'declarations' => [
            'background-color' => '#333',
            'color' => 'white',
            'padding' => '10px 20px',
            'box-shadow' => '0 2px 4px rgba(0,0,0,0.1)',
        ],
    ],
    [
        'selectors' => ['.header'],
        'declarations' => [
            'display' => 'flex',
            'justify-content' => 'space-between',
            'align-items' => 'center',
            'max-width' => '1200px',
            'margin' => '0 auto',
        ],
    ],
    [
        'selectors' => ['.headertitle a'],
        'declarations' => [
            'color' => 'white',
            'text-decoration' => 'none',
            'font-size' => '1.5em',
            'font-weight' => 'bold',
        ],
    ],
    [
        'selectors' => ['.rel a'],
        'declarations' => [
            'color' => 'white',
            'text-decoration' => 'none',
            'padding' => '5px 10px',
            'border' => '1px solid #555',
            'border-radius' => '3px',
            'transition' => 'background-color 0.3s',
        ],
    ],
    [
        'selectors' => ['.rel a:hover'],
        'declarations' => [
            'background-color' => '#555',
        ],
    ],

    ['comment' => 'Hauptinhalt'],
    [
        'selectors' => ['.content-wrapper'],
        'declarations' => [
            'max-width' => '1200px',
            'margin' => '20px auto',
            'padding' => '0 20px',
            'display' => 'flex',
            'gap' => '20px',
        ],
    ],

    ['comment' => 'Sidebar'],
    [
        'selectors' => ['.sidebar'],
        'declarations' => [
            'width' => '250px',
            'background-color' => '#fff',
            'padding' => '15px',
            'border-radius' => '5px',
            'box-shadow' => '0 1px 3px rgba(0,0,0,0.1)',
            'height' => 'fit-content',
        ],
    ],
    [
        'selectors' => ['.sidebar h3'],
        'declarations' => [
            'margin-top' => '0',
            'color' => '#333',
            'border-bottom' => '1px solid #eee',
            'padding-bottom' => '5px',
        ],
    ],
    [
        'selectors' => ['.sidebar ul'],
        'declarations' => [
            'list-style-type' => 'none',
            'padding-left' => '0',
        ],
    ],
    [
        'selectors' => ['.sidebar li'],
        'declarations' => [
            'margin' => '5px 0',
        ],
    ],
    [
        'selectors' => ['.sidebar a'],
        'declarations' => [
            'text-decoration' => 'none',
            'color' => '#0066cc',
        ],
    ],
    [
        'selectors' => ['.sidebar a:hover'],
        'declarations' => [
            'text-decoration' => 'underline',
        ],
    ],
    [
        'selectors' => ['.sidebar .caption'],
        'declarations' => [
            'font-weight' => 'bold',
            'margin-top' => '20px',
        ],
    ],

    ['comment' => 'Dokumentenbereich'],
    [
        'selectors' => ['.document'],
        'declarations' => [
            'flex' => '1',
            'background-color' => '#fff',
            'padding' => '20px',
            'border-radius' => '5px',
            'box-shadow' => '0 1px 3px rgba(0,0,0,0.1)',
        ],
    ],
    [
        'selectors' => ['.document h1', '.document h2', '.document h3'],
        'declarations' => [
            'color' => '#333',
        ],
    ],
    [
        'selectors' => ['.document p'],
        'declarations' => [
            'line-height' => '1.6',
        ],
    ],
    [
        'selectors' => ['.document ul'],
        'declarations' => [
            'line-height' => '1.6',
        ],
    ],
    [
        'selectors' => ['.document a'],
        'declarations' => [
            'color' => '#0066cc',
            'text-decoration' => 'none',
        ],
    ],
    [
        'selectors' => ['.document a:hover'],
        'declarations' => [
            'text-decoration' => 'underline',
        ],
    ],
    [
        'selectors' => ['.document .headerlink'],
        'declarations' => [
            'visibility' => 'hidden',
            'font-size' => '0.8em',
            'margin-left' => '5px',
        ],
    ],
    [
        'selectors' => [
            '.document h1:hover .headerlink',
            '.document h2:hover .headerlink',
            '.document h3:hover .headerlink',
        ],
        'declarations' => [
            'visibility' => 'visible',
        ],
    ],

    ['comment' => 'Suchbereich in der Sidebar'],
    [
        'selectors' => ['.sidebar .search'],
        'declarations' => [
            'margin-top' => '20px',
        ],
    ],
    [
        'selectors' => ['.sidebar .search input[type="text"]'],
        'declarations' => [
            'width' => '100%',
            'padding' => '8px',
            'margin-top' => '5px',
            'box-sizing' => 'border-box',
            'border' => '1px solid #ccc',
            'border-radius' => '3px',
        ],
    ],
    [
        'selectors' => ['.sidebar .search input[type="submit"]'],
        'declarations' => [
            'width' => '100%',
            'padding' => '8px',
            'margin-top' => '10px',
            'background-color' => '#0066cc',
            'color' => 'white',
            'border' => 'none',
            'border-radius' => '3px',
            'cursor' => 'pointer',
        ],
    ],
    [
        'selectors' => ['.sidebar .search input[type="submit"]:hover'],
        'declarations' => [
            'background-color' => '#0052a3',
        ],
    ],

    ['comment' => 'Footer-Bereich'],
    [
        'selectors' => ['.footer-wrapper'],
        'declarations' => [
            'background-color' => '#333',
            'color' => 'white',
            'padding' => '20px 0',
            'margin-top' => '40px',
        ],
    ],
    [
        'selectors' => ['.footer'],
        'declarations' => [
            'max-width' => '1200px',
            'margin' => '0 auto',
            'padding' => '0 20px',
            'display' => 'flex',
            'justify-content' => 'space-between',
            'align-items' => 'center',
        ],
    ],
    [
        'selectors' => ['.footer a'],
        'declarations' => [
            'color' => 'white',
            'text-decoration' => 'none',
        ],
    ],
    [
        'selectors' => ['.footer a:hover'],
        'declarations' => [
            'text-decoration' => 'underline',
        ],
    ],

    ['comment' => 'Responsive Design'],
    [
        'at' => '@media (max-width: 768px)',
        'rules' => [
            [
                'selectors' => ['.content-wrapper'],
                'declarations' => [
                    'flex-direction' => 'column',
                ],
            ],
            [
                'selectors' => ['.sidebar'],
                'declarations' => [
                    'width' => '100%',
                ],
            ],
            [
                'selectors' => ['.header'],
                'declarations' => [
                    'flex-direction' => 'column',
                    'text-align' => 'center',
                ],
            ],
            [
                'selectors' => ['.rel'],
                'declarations' => [
                    'margin-top' => '10px',
                ],
            ],
        ],
    ],
];

if ($argc < 2) {
    fwrite(STDERR, "Aufruf: php " . basename(__FILE__) . " <zieldatei>\n");
    exit(1);
}

$target = $argv[1];
$css = rtrim(renderRules($stylesheet), "\n") . "\n";

if (file_put_contents($target, $css) === false) {
    fwrite(STDERR, "Fehler: konnte '" . $target . "' nicht schreiben\n");
    exit(1);
}
