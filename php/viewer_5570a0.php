<?php
// abstraction-provenance: {"artifact_sha256": "af7fb62ebcd473e417f6c3adadcd9db206e3b6a4d9433dab542e180568471ed5", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "php"}
// viewer_5570a0.css — portiert nach php
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/**
 * Erzeugt das Stylesheet viewer_5570a0.css strukturell und schreibt es
 * in die per Parameter uebergebene Datei.
 *
 * Aufruf: php viewer_5570a0.php [ausgabedatei]
 */

/**
 * Deklarationen einzeilig rendern (fuer kompakte Bloecke wie @keyframes).
 */
function css_inline(array $decls): string
{
    $parts = [];
    foreach ($decls as $prop => $value) {
        $parts[] = is_int($prop) ? (string) $value : $prop . ':' . $value;
    }
    return implode(';', $parts);
}

/**
 * Einen Regelblock mit Selektor und Deklarationen rendern.
 */
function css_rule(string $selector, array $decls, string $indent = ''): string
{
    $lines = [];
    foreach ($decls as $prop => $value) {
        $line = is_int($prop) ? (string) $value : $prop . ':' . $value;
        $lines[] = $indent . '  ' . $line . ';';
    }
    return $indent . $selector . "{\n" . implode("\n", $lines) . "\n" . $indent . '}';
}

/**
 * Eine Media-Query um bereits gerenderte Bloecke legen.
 */
function css_media(string $query, array $inner): string
{
    return '@media ' . $query . "{\n" . implode("\n", $inner) . "\n}";
}

/**
 * Eine @keyframes-Regel aus Frame-Selektor => Deklarationen bauen.
 */
function css_keyframes(string $name, array $frames): string
{
    $parts = [];
    foreach ($frames as $selector => $decls) {
        $parts[] = '  ' . $selector . '{' . css_inline($decls) . '}';
    }
    return '@keyframes ' . $name . "{\n" . implode("\n", $parts) . "\n}";
}

/* --- Design-Tokens ------------------------------------------------------ */

$rootVars = [
    '--bg'         => '#0f1115',
    '--card'       => '#171a21',
    '--line'       => '#262b36',
    '--text'       => '#f2f4f8',
    '--muted'      => '#9aa3b2',
    '--tt'         => '#fe2c55',
    '--ok'         => '#22c55e',
    '--warn'       => '#f59e0b',
    'color-scheme' => 'dark',
];

$lightVars = [
    '--bg'    => '#f6f7f9',
    '--card'  => '#fff',
    '--line'  => '#e3e6ea',
    '--text'  => '#16191d',
    '--muted' => '#6b7280',
];

/* --- Regelwerk ---------------------------------------------------------- */

$blocks = [];

$blocks[] = css_rule(':root', $rootVars);

$blocks[] = css_media('(prefers-color-scheme: light)', [
    css_rule(':root', $lightVars, '  '),
]);

$blocks[] = css_rule('*', [
    'box-sizing' => 'border-box',
]);

$blocks[] = css_rule('body', [
    'margin'     => '0',
    'background' => 'var(--bg)',
    'color'      => 'var(--text)',
    'font'       => '15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
]);

$blocks[] = css_rule('.wrap', [
    'max-width' => '1180px',
    'margin'    => '0 auto',
    'padding'   => '16px',
]);

$blocks[] = css_rule('header', [
    'display'       => 'flex',
    'gap'           => '12px',
    'align-items'   => 'center',
    'flex-wrap'     => 'wrap',
    'margin-bottom' => '12px',
]);

$blocks[] = css_rule('h1', [
    'font-size'   => '17px',
    'margin'      => '0',
    'font-weight' => '650',
]);

$blocks[] = css_rule('.badge', [
    'display'      => 'inline-flex',
    'align-items'  => 'center',
    'gap'          => '6px',
    'font-size'    => '11.5px',
    'font-weight'  => '700',
    'padding'      => '3px 10px',
    'border-radius' => '99px',
    'background'   => '#2a2f3a',
    'color'        => 'var(--muted)',
]);

$blocks[] = css_rule('.badge.live', [
    'background' => 'var(--tt)',
    'color'      => '#fff',
]);

$blocks[] = css_rule('.badge .dot', [
    'width'        => '6px',
    'height'       => '6px',
    'border-radius' => '50%',
    'background'   => 'currentColor',
]);

$blocks[] = css_rule('.badge.live .dot', [
    'animation' => 'pulse 1.6s infinite',
]);

$blocks[] = css_keyframes('pulse', [
    '0%,100%' => ['opacity' => '1'],
    '50%'     => ['opacity' => '.25'],
]);

$blocks[] = css_rule('input,select,button', [
    'font'         => 'inherit',
    'border-radius' => '8px',
    'border'       => '1px solid var(--line)',
    'background'   => 'var(--card)',
    'color'        => 'var(--text)',
    'padding'      => '9px 12px',
]);

$blocks[] = css_rule('input', [
    'min-width' => '220px',
]);

$blocks[] = css_rule('button', [
    'cursor'      => 'pointer',
    'font-weight' => '600',
]);

$blocks[] = css_rule('button.primary', [
    'background'  => 'var(--tt)',
    'border-color' => 'var(--tt)',
    'color'       => '#fff',
]);

$blocks[] = css_rule('.row', [
    'display'       => 'flex',
    'gap'           => '8px',
    'flex-wrap'     => 'wrap',
    'align-items'   => 'center',
    'margin-bottom' => '10px',
]);

$blocks[] = css_rule('.grid', [
    'display'             => 'grid',
    'grid-template-columns' => 'minmax(0,2fr) minmax(280px,1fr)',
    'gap'                 => '14px',
]);

$blocks[] = css_media('(max-width:900px)', [
    css_rule('.grid', ['grid-template-columns' => '1fr'], '  '),
]);

$blocks[] = css_rule('.card', [
    'background'   => 'var(--card)',
    'border'       => '1px solid var(--line)',
    'border-radius' => '12px',
    'padding'      => '14px',
]);

$blocks[] = css_rule('.player', [
    'position'     => 'relative',
    'width'        => '100%',
    'aspect-ratio' => '9/16',
    'max-height'   => '80vh',
    'background'   => '#000',
    'border-radius' => '12px',
    'overflow'     => 'hidden',
    'border'       => '1px solid var(--line)',
]);

$blocks[] = css_rule('.player iframe', [
    'position' => 'absolute',
    'inset'    => '0',
    'width'    => '100%',
    'height'   => '100%',
    'border'   => '0',
]);

$blocks[] = css_rule('.ph', [
    'position'         => 'absolute',
    'inset'            => '0',
    'display'          => 'flex',
    'flex-direction'   => 'column',
    'gap'              => '10px',
    'align-items'      => 'center',
    'justify-content'  => 'center',
    'color'            => 'var(--muted)',
    'text-align'       => 'center',
    'padding'          => '26px',
]);

$blocks[] = css_rule('h2', [
    'font-size'      => '11.5px',
    'text-transform' => 'uppercase',
    'letter-spacing' => '.05em',
    'color'          => 'var(--muted)',
    'margin'         => '0 0 8px',
    'font-weight'    => '650',
]);

$blocks[] = css_rule('.meta', [
    'color'     => 'var(--muted)',
    'font-size' => '13px',
]);

$blocks[] = css_rule('.strong', [
    'color'      => 'var(--text)',
    'font-weight' => '600',
]);

$blocks[] = css_rule('.stream', [
    'display'       => 'flex',
    'gap'           => '10px',
    'padding'       => '6px 0',
    'border-bottom' => '1px solid var(--line)',
    'font-size'     => '13px',
]);

$blocks[] = css_rule('.stream:last-child', [
    'border-bottom' => '0',
]);

$blocks[] = css_rule('.stream .when', [
    'color'                 => 'var(--muted)',
    'white-space'           => 'nowrap',
    'font-variant-numeric'  => 'tabular-nums',
]);

$blocks[] = css_rule('.stream .t', [
    'flex'            => '1',
    'min-width'       => '0',
    'overflow'        => 'hidden',
    'text-overflow'   => 'ellipsis',
    'white-space'     => 'nowrap',
]);

$blocks[] = css_rule('.stream.now', [
    'color'      => 'var(--tt)',
    'font-weight' => '650',
]);

$blocks[] = css_rule('.hint', [
    'font-size'   => '12.5px',
    'color'       => 'var(--muted)',
    'line-height' => '1.45',
    'margin-top'  => '10px',
]);

$blocks[] = css_rule('a', [
    'color' => 'var(--tt)',
]);

$blocks[] = css_rule('a:hover', [
    'text-decoration' => 'underline',
]);

$blocks[] = css_rule('code', [
    'background'   => 'rgba(127,127,127,.15)',
    'padding'      => '1px 5px',
    'border-radius' => '4px',
    'font-size'    => '12.5px',
    'font-family'  => 'ui-monospace,SFMono-Regular,Menlo,monospace',
]);

/* --- Dokument zusammensetzen ------------------------------------------- */

$header = [
    '/* abstraction-provenance: {"artifact_sha256": "c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "css"} */',
    '/* viewer.html — portiert nach css */',
    '/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */',
    '/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */',
];

$document = implode("\n", $header) . "\n\n" . implode("\n", $blocks) . "\n";

/* --- Ausgabe ------------------------------------------------------------ */

$args    = $argv ?? [];
$outPath = $args[1] ?? 'viewer_5570a0.css';

$written = @file_put_contents($outPath, $document);
if ($written === false) {
    fwrite(STDERR, "Fehler: konnte '" . $outPath . "' nicht schreiben\n");
    exit(1);
}

fwrite(STDOUT, "Geschrieben: " . $outPath . " (" . $written . " Bytes)\n");
