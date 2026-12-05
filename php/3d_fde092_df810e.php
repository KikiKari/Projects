<?php
// abstraction-provenance: {"artifact_sha256": "6005c924b42548e3570866513b64bd85a7215a978e46747934fc37916d191655", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "php"}
// 3d_fde092.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt das Stylesheet 3d_fde092.css.
 * Aufruf: php 3d_fde092.php <zieldatei>
 */

const EINRUECKUNG = '  ';

/**
 * Rendert eine Deklarationsliste (Paare aus Eigenschaft und Wert).
 */
function cssDeklarationen(array $deklarationen, int $tiefe): string
{
    $ein = str_repeat(EINRUECKUNG, $tiefe);
    $text = '';
    foreach ($deklarationen as $paar) {
        $text .= $ein . $paar[0] . ':' . $paar[1] . ";\n";
    }
    return $text;
}

/**
 * Rendert einen Block: Kommentar, Regel oder At-Rule mit Kindern.
 */
function cssBlock(array $block, int $tiefe): string
{
    $ein = str_repeat(EINRUECKUNG, $tiefe);

    switch ($block[0]) {
        case 'kommentar':
            return $ein . '/* ' . $block[1] . " */\n";

        case 'regel':
            return $ein . $block[1] . "{\n"
                 . cssDeklarationen($block[2], $tiefe + 1)
                 . $ein . "}\n";

        case 'at':
            $text = $ein . $block[1] . "{\n";
            foreach ($block[2] as $kind) {
                $text .= cssBlock($kind, $tiefe + 1);
            }
            return $text . $ein . "}\n";
    }

    throw new InvalidArgumentException('Unbekannter Blocktyp: ' . $block[0]);
}

/* ---------------------------------------------------------------------
 * Dokumentstruktur
 * ------------------------------------------------------------------ */

$dokument = [
    ['kommentar', 'abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}'],
    ['kommentar', '3d.html — portiert nach css'],
    ['kommentar', 'Quelle: html, Projects@secret-vault-public:public/3d.html'],
    ['kommentar', 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'],

    ['regel', ':root', [
        ['--bg', '#fbfaf7'],
        ['--panel', '#fff'],
        ['--line', '#e6e3dc'],
        ['--text', '#16191d'],
        ['--muted', '#5f6773'],
        ['--ac', '#5b5bd6'],
        ['--buehne', '#0e1420'],
        ['--buehne-line', '#1d2739'],
        ['color-scheme', 'light'],
    ]],

    ['at', '@media (prefers-color-scheme: dark)', [
        ['regel', ':root', [
            ['--bg', '#0f1115'],
            ['--panel', '#171a21'],
            ['--line', '#262b36'],
            ['--text', '#f2f4f8'],
            ['--muted', '#9aa3b2'],
            ['color-scheme', 'dark'],
        ]],
    ]],

    ['regel', '*', [
        ['box-sizing', 'border-box'],
    ]],

    ['regel', 'body', [
        ['margin', '0'],
        ['background', 'var(--bg)'],
        ['color', 'var(--text)'],
        ['font', '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'],
    ]],

    ['regel', '.wrap', [
        ['max-width', '1240px'],
        ['margin', '0 auto'],
        ['padding', '34px 22px 60px'],
    ]],

    ['regel', '.technik', [
        ['font-size', '12px'],
        ['font-weight', '700'],
        ['letter-spacing', '.1em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--ac)'],
        ['margin', '0 0 10px'],
    ]],

    ['regel', 'h1', [
        ['font-size', 'clamp(30px,5vw,52px)'],
        ['line-height', '1.05'],
        ['margin', '0 0 14px'],
        ['letter-spacing', '-.03em'],
    ]],

    ['regel', '.lede', [
        ['font-size', '16.5px'],
        ['color', 'var(--muted)'],
        ['max-width', '62ch'],
        ['margin', '0 0 26px'],
    ]],

    ['regel', '.raster', [
        ['display', 'grid'],
        ['grid-template-columns', 'minmax(0,1fr) 288px'],
        ['gap', '18px'],
        ['align-items', 'start'],
    ]],

    ['at', '@media (max-width:880px)', [
        ['regel', '.raster', [
            ['grid-template-columns', '1fr'],
        ]],
    ]],

    ['regel', '.buehne', [
        ['position', 'relative'],
        ['background', 'var(--buehne)'],
        ['border-radius', '14px'],
        ['overflow', 'hidden'],
        ['min-height', '520px'],
        ['aspect-ratio', '16/11'],
    ]],

    ['regel', '.buehne canvas', [
        ['display', 'block'],
        ['width', '100%'],
        ['height', '100%'],
    ]],

    ['regel', '.knoepfe', [
        ['position', 'absolute'],
        ['top', '14px'],
        ['right', '14px'],
        ['display', 'flex'],
        ['gap', '8px'],
        ['z-index', '2'],
    ]],

    ['regel', 'button', [
        ['font', 'inherit'],
        ['font-size', '14px'],
        ['font-weight', '650'],
        ['padding', '9px 14px'],
        ['border-radius', '9px'],
        ['border', '1px solid var(--line)'],
        ['background', 'var(--panel)'],
        ['color', 'var(--text)'],
        ['cursor', 'pointer'],
    ]],

    ['regel', 'button:hover', [
        ['border-color', 'var(--ac)'],
    ]],

    ['regel', 'button[aria-pressed="true"]', [
        ['background', 'var(--ac)'],
        ['border-color', 'var(--ac)'],
        ['color', '#fff'],
    ]],

    ['regel', '.karte', [
        ['background', 'var(--panel)'],
        ['border', '1px solid var(--line)'],
        ['border-radius', '14px'],
        ['padding', '20px'],
    ]],

    ['regel', '.karte h2', [
        ['font-size', '11px'],
        ['font-weight', '700'],
        ['letter-spacing', '.09em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--muted)'],
        ['margin', '0 0 12px'],
    ]],

    ['regel', '.karte h3', [
        ['font-size', '23px'],
        ['margin', '0 0 4px'],
        ['letter-spacing', '-.02em'],
    ]],

    ['regel', '.karte .sub', [
        ['color', 'var(--muted)'],
        ['margin', '0 0 18px'],
        ['font-size', '14.5px'],
    ]],

    ['regel', '.feld', [
        ['border-top', '1px solid var(--line)'],
        ['padding', '12px 0 0'],
        ['margin', '0 0 12px'],
    ]],

    ['regel', '.feld dt', [
        ['font-size', '11px'],
        ['font-weight', '700'],
        ['letter-spacing', '.08em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--muted)'],
        ['margin', '0 0 3px'],
    ]],

    ['regel', '.feld dd', [
        ['margin', '0'],
        ['font-weight', '650'],
    ]],

    ['regel', '.blaettern', [
        ['display', 'flex'],
        ['gap', '8px'],
        ['margin-top', '16px'],
    ]],

    ['regel', '.blaettern button', [
        ['flex', '1'],
        ['text-align', 'center'],
        ['line-height', '1.25'],
        ['padding', '11px 8px'],
    ]],

    ['regel', '.legende', [
        ['display', 'flex'],
        ['gap', '22px'],
        ['flex-wrap', 'wrap'],
        ['margin', '16px 0 0'],
        ['font-size', '13.5px'],
        ['color', 'var(--muted)'],
    ]],

    ['regel', '.legende span', [
        ['display', 'inline-flex'],
        ['align-items', 'center'],
        ['gap', '9px'],
    ]],

    ['regel', '.strich', [
        ['width', '30px'],
        ['height', '0'],
        ['border-top-width', '3px'],
        ['border-top-style', 'solid'],
        ['display', 'inline-block'],
    ]],

    ['regel', '.fuss', [
        ['margin', '14px 0 0'],
        ['font-size', '13px'],
        ['color', 'var(--muted)'],
        ['max-width', '80ch'],
    ]],

    ['regel', '.fehler', [
        ['padding', '40px'],
        ['text-align', 'center'],
        ['color', 'var(--muted)'],
    ]],

    ['regel', 'a', [
        ['color', 'var(--ac)'],
    ]],
];

/* ---------------------------------------------------------------------
 * Rendern und schreiben
 * ------------------------------------------------------------------ */

$css = '';
foreach ($dokument as $block) {
    $css .= cssBlock($block, 0);
}

$ziel = $argv[1] ?? ($_GET['ziel'] ?? null);

if (!is_string($ziel) || $ziel === '') {
    file_put_contents('php://stderr', "Aufruf: php 3d_fde092.php <zieldatei>\n");
    exit(1);
}

$geschrieben = @file_put_contents($ziel, $css);

if ($geschrieben === false || $geschrieben !== strlen($css)) {
    file_put_contents('php://stderr', 'Konnte "' . $ziel . "\" nicht vollstaendig schreiben.\n");
    exit(1);
}

exit(0);
