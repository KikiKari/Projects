<?php
// abstraction-provenance: {"artifact_sha256": "091f227674cfc49411ce786f7a0fa62d1fea13f877bedc891ce915d6f51258fc", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "php"}
// 3d_f358b1.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt das Stylesheet 3d_f358b1.css (Portierung von 3d.html nach CSS).
 * Aufruf: php erzeuge_3d_f358b1.php [zieldatei]
 */

/**
 * Baut einen Regelknoten.
 *
 * @param string[]             $selektoren
 * @param array<string,string> $deklarationen
 * @return array<string,mixed>
 */
function regel(array $selektoren, array $deklarationen): array
{
    return [
        'art'           => 'regel',
        'selektoren'    => $selektoren,
        'deklarationen' => $deklarationen,
    ];
}

/**
 * Baut einen At-Rule-Knoten (z. B. @media) mit Kindknoten.
 *
 * @param array<int,array<string,mixed>> $kinder
 * @return array<string,mixed>
 */
function atRegel(string $name, array $kinder): array
{
    return [
        'art'    => 'at',
        'name'   => $name,
        'kinder' => $kinder,
    ];
}

/**
 * Baut einen Kommentarknoten.
 *
 * @return array<string,mixed>
 */
function kommentar(string $text): array
{
    return [
        'art'  => 'kommentar',
        'text' => $text,
    ];
}

/**
 * Beschreibt das gesamte Stylesheet als Knotenbaum.
 *
 * @return array<int,array<string,mixed>>
 */
function stylesheet(): array
{
    return [
        kommentar('abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}'),
        kommentar('3d.html — portiert nach css'),
        kommentar('Quelle: html, Projects@Telegram-Monitor:public/3d.html'),
        kommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

        regel([':root'], [
            '--bg'          => '#fbfaf7',
            '--panel'       => '#fff',
            '--line'        => '#e6e3dc',
            '--text'        => '#16191d',
            '--muted'       => '#5f6773',
            '--ac'          => '#2481cc',
            '--buehne'      => '#0e1420',
            '--buehne-line' => '#1d2739',
            'color-scheme'  => 'light',
        ]),

        atRegel('@media (prefers-color-scheme: dark)', [
            regel([':root'], [
                '--bg'         => '#0f1115',
                '--panel'      => '#171a21',
                '--line'       => '#262b36',
                '--text'       => '#f2f4f8',
                '--muted'      => '#9aa3b2',
                'color-scheme' => 'dark',
            ]),
        ]),

        regel(['*'], [
            'box-sizing' => 'border-box',
        ]),

        regel(['body'], [
            'margin'     => '0',
            'background' => 'var(--bg)',
            'color'      => 'var(--text)',
            'font'       => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
        ]),

        regel(['.wrap'], [
            'max-width' => '1240px',
            'margin'    => '0 auto',
            'padding'   => '34px 22px 60px',
        ]),

        regel(['.technik'], [
            'font-size'      => '12px',
            'font-weight'    => '700',
            'letter-spacing' => '.1em',
            'text-transform' => 'uppercase',
            'color'          => 'var(--ac)',
            'margin'         => '0 0 10px',
        ]),

        regel(['h1'], [
            'font-size'      => 'clamp(30px,5vw,52px)',
            'line-height'    => '1.05',
            'margin'         => '0 0 14px',
            'letter-spacing' => '-.03em',
        ]),

        regel(['.lede'], [
            'font-size' => '16.5px',
            'color'     => 'var(--muted)',
            'max-width' => '62ch',
            'margin'    => '0 0 26px',
        ]),

        regel(['.raster'], [
            'display'               => 'grid',
            'grid-template-columns' => 'minmax(0,1fr) 288px',
            'gap'                   => '18px',
            'align-items'           => 'start',
        ]),

        atRegel('@media (max-width:880px)', [
            regel(['.raster'], [
                'grid-template-columns' => '1fr',
            ]),
        ]),

        regel(['.buehne'], [
            'position'      => 'relative',
            'background'    => 'var(--buehne)',
            'border-radius' => '14px',
            'overflow'      => 'hidden',
            'min-height'    => '520px',
            'aspect-ratio'  => '16/11',
        ]),

        regel(['.buehne canvas'], [
            'display' => 'block',
            'width'   => '100%',
            'height'  => '100%',
        ]),

        regel(['.knoepfe'], [
            'position' => 'absolute',
            'top'      => '14px',
            'right'    => '14px',
            'display'  => 'flex',
            'gap'      => '8px',
            'z-index'  => '2',
        ]),

        regel(['button'], [
            'font'         => 'inherit',
            'font-size'    => '14px',
            'font-weight'  => '650',
            'padding'      => '9px 14px',
            'border-radius' => '9px',
            'border'       => '1px solid var(--line)',
            'background'   => 'var(--panel)',
            'color'        => 'var(--text)',
            'cursor'       => 'pointer',
        ]),

        regel(['button:hover'], [
            'border-color' => 'var(--ac)',
        ]),

        regel(['button[aria-pressed="true"]'], [
            'background'   => 'var(--ac)',
            'border-color' => 'var(--ac)',
            'color'        => '#fff',
        ]),

        regel(['.karte'], [
            'background'    => 'var(--panel)',
            'border'        => '1px solid var(--line)',
            'border-radius' => '14px',
            'padding'       => '20px',
        ]),

        regel(['.karte h2'], [
            'font-size'      => '11px',
            'font-weight'    => '700',
            'letter-spacing' => '.09em',
            'text-transform' => 'uppercase',
            'color'          => 'var(--muted)',
            'margin'         => '0 0 12px',
        ]),

        regel(['.karte h3'], [
            'font-size'      => '23px',
            'margin'         => '0 0 4px',
            'letter-spacing' => '-.02em',
        ]),

        regel(['.karte .sub'], [
            'color'     => 'var(--muted)',
            'margin'    => '0 0 18px',
            'font-size' => '14.5px',
        ]),

        regel(['.feld'], [
            'border-top' => '1px solid var(--line)',
            'padding'    => '12px 0 0',
            'margin'     => '0 0 12px',
        ]),

        regel(['.feld dt'], [
            'font-size'      => '11px',
            'font-weight'    => '700',
            'letter-spacing' => '.08em',
            'text-transform' => 'uppercase',
            'color'          => 'var(--muted)',
            'margin'         => '0 0 3px',
        ]),

        regel(['.feld dd'], [
            'margin'     => '0',
            'font-weight' => '650',
        ]),

        regel(['.blaettern'], [
            'display'    => 'flex',
            'gap'        => '8px',
            'margin-top' => '16px',
        ]),

        regel(['.blaettern button'], [
            'flex'       => '1',
            'text-align' => 'center',
            'line-height' => '1.25',
            'padding'    => '11px 8px',
        ]),

        regel(['.legende'], [
            'display'    => 'flex',
            'gap'        => '22px',
            'flex-wrap'  => 'wrap',
            'margin'     => '16px 0 0',
            'font-size'  => '13.5px',
            'color'      => 'var(--muted)',
        ]),

        regel(['.legende span'], [
            'display'     => 'inline-flex',
            'align-items' => 'center',
            'gap'         => '9px',
        ]),

        regel(['.strich'], [
            'width'           => '30px',
            'height'          => '0',
            'border-top-width' => '3px',
            'border-top-style' => 'solid',
            'display'         => 'inline-block',
        ]),

        regel(['.fuss'], [
            'margin'    => '14px 0 0',
            'font-size' => '13px',
            'color'     => 'var(--muted)',
            'max-width' => '80ch',
        ]),

        regel(['.fehler'], [
            'padding'    => '40px',
            'text-align' => 'center',
            'color'      => 'var(--muted)',
        ]),

        regel(['a'], [
            'color' => 'var(--ac)',
        ]),
    ];
}

/**
 * Rendert einen einzelnen Knoten mit Einzug.
 *
 * @param array<string,mixed> $knoten
 */
function rendernKnoten(array $knoten, int $ebene): string
{
    $einzug = str_repeat('  ', $ebene);

    switch ($knoten['art']) {
        case 'kommentar':
            return $einzug . '/* ' . $knoten['text'] . " */\n";

        case 'regel':
            $aus = $einzug . implode(",\n" . $einzug, $knoten['selektoren']) . " {\n";
            foreach ($knoten['deklarationen'] as $eigenschaft => $wert) {
                $aus .= $einzug . '  ' . $eigenschaft . ': ' . $wert . ";\n";
            }
            return $aus . $einzug . "}\n";

        case 'at':
            $aus  = $einzug . $knoten['name'] . " {\n";
            $aus .= rendern($knoten['kinder'], $ebene + 1);
            return $aus . $einzug . "}\n";
    }

    throw new RuntimeException('Unbekannte Knotenart: ' . (string) $knoten['art']);
}

/**
 * Rendert eine Knotenliste.
 *
 * @param array<int,array<string,mixed>> $knoten
 */
function rendern(array $knoten, int $ebene = 0): string
{
    $teile = [];
    foreach ($knoten as $k) {
        $teile[] = rendernKnoten($k, $ebene);
    }
    return implode('', $teile);
}

/**
 * Erzeugt den vollständigen CSS-Text.
 */
function erzeugeStylesheet(): string
{
    $teile = [];
    foreach (stylesheet() as $knoten) {
        $teile[] = rendernKnoten($knoten, 0);
    }
    return rtrim(implode("\n", $teile), "\n") . "\n";
}

// Zielpfad: erster Kommandozeilenparameter, sonst GET-Parameter, sonst Standardname.
$ziel = $argv[1] ?? ($_GET['ziel'] ?? '3d_f358b1.css');

$css = erzeugeStylesheet();

$geschrieben = @file_put_contents($ziel, $css);
if ($geschrieben === false) {
    if (defined('STDERR')) {
        fwrite(STDERR, "Konnte '" . $ziel . "' nicht schreiben.\n");
    }
    exit(1);
}

exit(0);
