<?php
// abstraction-provenance: {"artifact_sha256": "94217509f637dbb4ec04c60dc883caa19b60902af6d4c0718c7906ae288f72ea", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "php"}
// 3d.css — portiert nach php
// Quelle: css, Projects@abstractions:css/3d.css
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt das Stylesheet 3d.css und schreibt es über einen
 * Aufrufparameter in eine Datei.
 * Aufruf: php 3d.php <zieldatei.css>
 */

$ziel = $argv[1] ?? null;
if ($ziel === null || $ziel === '') {
    fwrite(STDERR, "Aufruf: php 3d.php <zieldatei.css>\n");
    exit(1);
}

/**
 * Baut einen einfachen Regelknoten (Selektor + Deklarationen).
 */
function regel(string $selektor, array $deklarationen): array
{
    return ['selektor' => $selektor, 'deklarationen' => $deklarationen];
}

/**
 * Baut einen At-Rule-Knoten (@media usw.) mit verschachtelten Knoten.
 */
function atRegel(string $kopf, array $knoten): array
{
    return ['at' => $kopf, 'knoten' => $knoten];
}

/**
 * Baut einen Kommentarknoten.
 */
function kommentar(string $text): array
{
    return ['kommentar' => $text];
}

/**
 * Rendert die Knotenliste rekursiv zu CSS-Text.
 */
function stylesheet(array $knoten, int $tiefe = 0): string
{
    $einrueckung = str_repeat('  ', $tiefe);
    $ausgabe = '';

    foreach ($knoten as $eintrag) {
        if (isset($eintrag['kommentar'])) {
            $ausgabe .= $einrueckung . '/* ' . $eintrag['kommentar'] . " */\n";
            continue;
        }

        if (isset($eintrag['at'])) {
            $ausgabe .= $einrueckung . $eintrag['at'] . "{\n";
            $ausgabe .= stylesheet($eintrag['knoten'], $tiefe + 1);
            $ausgabe .= $einrueckung . "}\n";
            continue;
        }

        $ausgabe .= $einrueckung . $eintrag['selektor'] . "{\n";
        foreach ($eintrag['deklarationen'] as $eigenschaft => $wert) {
            $ausgabe .= $einrueckung . '  ' . $eigenschaft . ':' . $wert . ";\n";
        }
        $ausgabe .= $einrueckung . "}\n";
    }

    return $ausgabe;
}

$dokument = [
    kommentar('abstraction-provenance: {"artifact_sha256": "b19f0892bbfb0737bd3f85b00419d84851499531edc000a1d931d93703697507", "source_sha256": "1af3533731f49a592a9bf1403bd2219e023d0d8fc974ae8ed0223565071239ed", "target_language": "css"}'),
    kommentar('3d.html — portiert nach css'),
    kommentar('Quelle: html, Projects@MCP-Server-Monitor:public/3d.html'),
    kommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

    regel(':root', [
        '--bg' => '#fbfaf7',
        '--panel' => '#fff',
        '--line' => '#e6e3dc',
        '--text' => '#16191d',
        '--muted' => '#5f6773',
        '--ac' => '#6d5bd0',
        '--buehne' => '#0e1420',
        '--buehne-line' => '#1d2739',
        'color-scheme' => 'light',
    ]),

    atRegel('@media (prefers-color-scheme: dark)', [
        regel(':root', [
            '--bg' => '#0f1115',
            '--panel' => '#171a21',
            '--line' => '#262b36',
            '--text' => '#f2f4f8',
            '--muted' => '#9aa3b2',
            'color-scheme' => 'dark',
        ]),
    ]),

    regel('*', [
        'box-sizing' => 'border-box',
    ]),

    regel('body', [
        'margin' => '0',
        'background' => 'var(--bg)',
        'color' => 'var(--text)',
        'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
    ]),

    regel('.wrap', [
        'max-width' => '1240px',
        'margin' => '0 auto',
        'padding' => '34px 22px 60px',
    ]),

    regel('.technik', [
        'font-size' => '12px',
        'font-weight' => '700',
        'letter-spacing' => '.1em',
        'text-transform' => 'uppercase',
        'color' => 'var(--ac)',
        'margin' => '0 0 10px',
    ]),

    regel('h1', [
        'font-size' => 'clamp(30px,5vw,52px)',
        'line-height' => '1.05',
        'margin' => '0 0 14px',
        'letter-spacing' => '-.03em',
    ]),

    regel('.lede', [
        'font-size' => '16.5px',
        'color' => 'var(--muted)',
        'max-width' => '62ch',
        'margin' => '0 0 26px',
    ]),

    regel('.raster', [
        'display' => 'grid',
        'grid-template-columns' => 'minmax(0,1fr) 288px',
        'gap' => '18px',
        'align-items' => 'start',
    ]),

    atRegel('@media (max-width:880px)', [
        regel('.raster', [
            'grid-template-columns' => '1fr',
        ]),
    ]),

    regel('.buehne', [
        'position' => 'relative',
        'background' => 'var(--buehne)',
        'border-radius' => '14px',
        'overflow' => 'hidden',
        'min-height' => '520px',
        'aspect-ratio' => '16/11',
    ]),

    regel('.buehne canvas', [
        'display' => 'block',
        'width' => '100%',
        'height' => '100%',
    ]),

    regel('.knoepfe', [
        'position' => 'absolute',
        'top' => '14px',
        'right' => '14px',
        'display' => 'flex',
        'gap' => '8px',
        'z-index' => '2',
    ]),

    regel('button', [
        'font' => 'inherit',
        'font-size' => '14px',
        'font-weight' => '600',
        'padding' => '9px 14px',
        'border-radius' => '9px',
        'border' => '1px solid var(--line)',
        'background' => 'var(--panel)',
        'color' => 'var(--text)',
        'cursor' => 'pointer',
    ]),

    regel('button:hover', [
        'border-color' => 'var(--ac)',
    ]),

    regel('button[aria-pressed="true"]', [
        'background' => 'var(--ac)',
        'border-color' => 'var(--ac)',
        'color' => '#fff',
    ]),

    regel('.karte', [
        'background' => 'var(--panel)',
        'border' => '1px solid var(--line)',
        'border-radius' => '14px',
        'padding' => '20px',
    ]),

    regel('.karte h2', [
        'font-size' => '11px',
        'font-weight' => '700',
        'letter-spacing' => '.09em',
        'text-transform' => 'uppercase',
        'color' => 'var(--muted)',
        'margin' => '0 0 12px',
    ]),

    regel('.karte h3', [
        'font-size' => '23px',
        'margin' => '0 0 4px',
        'letter-spacing' => '-.02em',
    ]),

    regel('.karte .sub', [
        'color' => 'var(--muted)',
        'margin' => '0 0 18px',
        'font-size' => '14.5px',
    ]),

    regel('.feld', [
        'border-top' => '1px solid var(--line)',
        'padding' => '12px 0 0',
        'margin' => '0 0 12px',
    ]),

    regel('.feld dt', [
        'font-size' => '11px',
        'font-weight' => '700',
        'letter-spacing' => '.08em',
        'text-transform' => 'uppercase',
        'color' => 'var(--muted)',
        'margin' => '0 0 3px',
    ]),

    regel('.feld dd', [
        'margin' => '0',
        'font-weight' => '600',
    ]),

    regel('.blaettern', [
        'display' => 'flex',
        'gap' => '8px',
        'margin-top' => '16px',
    ]),

    regel('.blaettern button', [
        'flex' => '1',
        'text-align' => 'center',
        'line-height' => '1.25',
        'padding' => '11px 8px',
    ]),

    regel('.legende', [
        'display' => 'flex',
        'gap' => '22px',
        'flex-wrap' => 'wrap',
        'margin' => '16px 0 0',
        'font-size' => '13.5px',
        'color' => 'var(--muted)',
    ]),

    regel('.legende span', [
        'display' => 'inline-flex',
        'align-items' => 'center',
        'gap' => '9px',
    ]),

    regel('.strich', [
        'width' => '30px',
        'height' => '0',
        'border-top-width' => '3px',
        'border-top-style' => 'solid',
        'display' => 'inline-block',
    ]),

    regel('.fuss', [
        'margin' => '14px 0 0',
        'font-size' => '13px',
        'color' => 'var(--muted)',
        'max-width' => '80ch',
    ]),

    regel('.fehler', [
        'padding' => '40px',
        'text-align' => 'center',
        'color' => 'var(--muted)',
    ]),

    regel('a', [
        'color' => 'var(--ac)',
    ]),
];

$css = stylesheet($dokument);

$geschrieben = @file_put_contents($ziel, $css);
if ($geschrieben === false) {
    fwrite(STDERR, "Fehler: konnte '" . $ziel . "' nicht schreiben.\n");
    exit(1);
}

exit(0);
