<?php
// abstraction-provenance: {"artifact_sha256": "a0da84e358d59190ed66b3670f9411137239039f7328005f4987f22012b57341", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "php"}
// viewer.css — portiert nach php
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/*
 * Erzeugt das Stylesheet viewer.css aus einer strukturierten Beschreibung
 * und schreibt es ueber einen Aufrufparameter in eine Datei.
 *
 * Aufruf: php viewer.php [ausgabedatei]
 */

/**
 * Eine einzelne Deklaration (Eigenschaft/Wert) innerhalb eines Regelblocks.
 */
function decl(string $property, string $value): array
{
    return ['property' => $property, 'value' => $value];
}

/**
 * Eine Stilregel: Selektor plus geordnete Deklarationsliste.
 */
function rule(string $selector, array $declarations): array
{
    return [
        'type' => 'rule',
        'selector' => $selector,
        'declarations' => $declarations,
    ];
}

/**
 * Eine At-Regel (@media, @keyframes, ...) mit Kindknoten.
 * $compact steuert, ob die Kinder ohne Leerzeile aneinandergehaengt werden.
 */
function at_rule(string $name, string $prelude, array $children, bool $compact = false): array
{
    return [
        'type' => 'at',
        'name' => $name,
        'prelude' => $prelude,
        'children' => $children,
        'compact' => $compact,
    ];
}

/**
 * Ein CSS-Kommentar.
 */
function css_comment(string $text): array
{
    return ['type' => 'comment', 'text' => $text];
}

/**
 * Rendert einen einzelnen Knoten (ohne abschliessenden Zeilenumbruch).
 */
function render_node(array $node, int $depth): string
{
    $pad = str_repeat('  ', $depth);

    switch ($node['type']) {
        case 'comment':
            return $pad . '/* ' . $node['text'] . ' */';

        case 'rule':
            $lines = [$pad . $node['selector'] . ' {'];
            foreach ($node['declarations'] as $declaration) {
                $lines[] = $pad . '  ' . $declaration['property'] . ': ' . $declaration['value'] . ';';
            }
            $lines[] = $pad . '}';
            return implode("\n", $lines);

        case 'at':
            $head = $pad . '@' . $node['name'];
            if ($node['prelude'] !== '') {
                $head .= ' ' . $node['prelude'];
            }
            $head .= ' {';

            $inner = render_nodes($node['children'], $depth + 1, $node['compact']);

            return $head . "\n" . $inner . "\n" . $pad . '}';
    }

    throw new RuntimeException('Unbekannter Knotentyp: ' . $node['type']);
}

/**
 * Rendert eine Knotenliste. Aufeinanderfolgende Kommentare werden mit einer
 * einzelnen Zeilenschaltung getrennt, alle anderen Bloecke mit einer Leerzeile.
 */
function render_nodes(array $nodes, int $depth = 0, bool $compact = false): string
{
    $out = '';
    $previousType = null;

    foreach ($nodes as $node) {
        if ($out !== '') {
            $tight = $compact || ($previousType === 'comment' && $node['type'] === 'comment');
            $out .= $tight ? "\n" : "\n\n";
        }
        $out .= render_node($node, $depth);
        $previousType = $node['type'];
    }

    return $out;
}

/* ------------------------------------------------------------------ */
/* Aufbau des Stylesheets                                              */
/* ------------------------------------------------------------------ */

$stylesheet = [
    css_comment('abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}'),
    css_comment('viewer.html — portiert nach css'),
    css_comment('Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html'),
    css_comment('Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py'),

    rule(':root', [
        decl('--bg', '#0f1115'),
        decl('--card', '#171a21'),
        decl('--line', '#262b36'),
        decl('--text', '#f2f4f8'),
        decl('--muted', '#9aa3b2'),
        decl('--tt', '#fe2c55'),
        decl('--ok', '#22c55e'),
        decl('--warn', '#f59e0b'),
        decl('color-scheme', 'dark'),
    ]),

    at_rule('media', '(prefers-color-scheme: light)', [
        rule(':root', [
            decl('--bg', '#f6f7f9'),
            decl('--card', '#fff'),
            decl('--line', '#e3e6ea'),
            decl('--text', '#16191d'),
            decl('--muted', '#6b7280'),
        ]),
    ]),

    rule('*', [
        decl('box-sizing', 'border-box'),
    ]),

    rule('body', [
        decl('margin', '0'),
        decl('background', 'var(--bg)'),
        decl('color', 'var(--text)'),
        decl('font', '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'),
    ]),

    rule('.wrap', [
        decl('max-width', '1180px'),
        decl('margin', '0 auto'),
        decl('padding', '16px'),
    ]),

    rule('header', [
        decl('display', 'flex'),
        decl('gap', '12px'),
        decl('align-items', 'center'),
        decl('flex-wrap', 'wrap'),
        decl('margin-bottom', '12px'),
    ]),

    rule('h1', [
        decl('font-size', '17px'),
        decl('margin', '0'),
        decl('font-weight', '650'),
    ]),

    rule('.badge', [
        decl('display', 'inline-flex'),
        decl('align-items', 'center'),
        decl('gap', '6px'),
        decl('font-size', '11.5px'),
        decl('font-weight', '700'),
        decl('padding', '3px 10px'),
        decl('border-radius', '99px'),
        decl('background', '#2a2f3a'),
        decl('color', 'var(--muted)'),
    ]),

    rule('.badge.live', [
        decl('background', 'var(--tt)'),
        decl('color', '#fff'),
    ]),

    rule('.badge .dot', [
        decl('width', '6px'),
        decl('height', '6px'),
        decl('border-radius', '50%'),
        decl('background', 'currentColor'),
    ]),

    rule('.badge.live .dot', [
        decl('animation', 'pulse 1.6s infinite'),
    ]),

    at_rule('keyframes', 'pulse', [
        rule('0%, 100%', [
            decl('opacity', '1'),
        ]),
        rule('50%', [
            decl('opacity', '.25'),
        ]),
    ], true),

    rule('input, select, button', [
        decl('font', 'inherit'),
        decl('border-radius', '8px'),
        decl('border', '1px solid var(--line)'),
        decl('background', 'var(--card)'),
        decl('color', 'var(--text)'),
        decl('padding', '9px 12px'),
    ]),

    rule('input', [
        decl('min-width', '220px'),
    ]),

    rule('button', [
        decl('cursor', 'pointer'),
        decl('font-weight', '600'),
    ]),

    rule('button.primary', [
        decl('background', 'var(--tt)'),
        decl('border-color', 'var(--tt)'),
        decl('color', '#fff'),
    ]),

    rule('.row', [
        decl('display', 'flex'),
        decl('gap', '8px'),
        decl('flex-wrap', 'wrap'),
        decl('align-items', 'center'),
        decl('margin-bottom', '10px'),
    ]),

    rule('.grid', [
        decl('display', 'grid'),
        decl('grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'),
        decl('gap', '14px'),
    ]),

    at_rule('media', '(max-width: 900px)', [
        rule('.grid', [
            decl('grid-template-columns', '1fr'),
        ]),
    ]),

    rule('.card', [
        decl('background', 'var(--card)'),
        decl('border', '1px solid var(--line)'),
        decl('border-radius', '12px'),
        decl('padding', '14px'),
    ]),

    rule('.player', [
        decl('position', 'relative'),
        decl('width', '100%'),
        decl('aspect-ratio', '9/16'),
        decl('max-height', '80vh'),
        decl('background', '#000'),
        decl('border-radius', '12px'),
        decl('overflow', 'hidden'),
        decl('border', '1px solid var(--line)'),
    ]),

    rule('.player iframe', [
        decl('position', 'absolute'),
        decl('inset', '0'),
        decl('width', '100%'),
        decl('height', '100%'),
        decl('border', '0'),
    ]),

    rule('.ph', [
        decl('position', 'absolute'),
        decl('inset', '0'),
        decl('display', 'flex'),
        decl('flex-direction', 'column'),
        decl('gap', '10px'),
        decl('align-items', 'center'),
        decl('justify-content', 'center'),
        decl('color', 'var(--muted)'),
        decl('text-align', 'center'),
        decl('padding', '26px'),
    ]),

    rule('h2', [
        decl('font-size', '11.5px'),
        decl('text-transform', 'uppercase'),
        decl('letter-spacing', '.05em'),
        decl('color', 'var(--muted)'),
        decl('margin', '0 0 8px'),
        decl('font-weight', '650'),
    ]),

    rule('.meta', [
        decl('color', 'var(--muted)'),
        decl('font-size', '13px'),
    ]),

    rule('.strong', [
        decl('color', 'var(--text)'),
        decl('font-weight', '600'),
    ]),

    rule('.stream', [
        decl('display', 'flex'),
        decl('gap', '10px'),
        decl('padding', '6px 0'),
        decl('border-bottom', '1px solid var(--line)'),
        decl('font-size', '13px'),
    ]),

    rule('.stream:last-child', [
        decl('border-bottom', '0'),
    ]),

    rule('.stream .when', [
        decl('color', 'var(--muted)'),
        decl('white-space', 'nowrap'),
        decl('font-variant-numeric', 'tabular-nums'),
    ]),

    rule('.stream .t', [
        decl('flex', '1'),
        decl('min-width', '0'),
        decl('overflow', 'hidden'),
        decl('text-overflow', 'ellipsis'),
        decl('white-space', 'nowrap'),
    ]),

    rule('.stream.now', [
        decl('color', 'var(--tt)'),
        decl('font-weight', '650'),
    ]),

    rule('.hint', [
        decl('font-size', '12.5px'),
        decl('color', 'var(--muted)'),
        decl('line-height', '1.45'),
        decl('margin-top', '10px'),
    ]),

    rule('a', [
        decl('color', 'var(--tt)'),
    ]),

    rule('a:hover', [
        decl('text-decoration', 'underline'),
    ]),

    rule('code', [
        decl('background', 'rgba(127, 127, 127, .15)'),
        decl('padding', '1px 5px'),
        decl('border-radius', '4px'),
        decl('font-size', '12.5px'),
        decl('font-family', 'ui-monospace, SFMono-Regular, Menlo, monospace'),
    ]),
];

/* ------------------------------------------------------------------ */
/* Zielpfad aus dem Aufrufparameter bestimmen                          */
/* ------------------------------------------------------------------ */

$target = 'viewer.css';

if (PHP_SAPI === 'cli') {
    if (isset($argv[1]) && $argv[1] !== '') {
        $target = $argv[1];
    }
} elseif (isset($_GET['out']) && is_string($_GET['out']) && $_GET['out'] !== '') {
    $target = $_GET['out'];
}

/* ------------------------------------------------------------------ */
/* Rendern und schreiben                                               */
/* ------------------------------------------------------------------ */

$css = render_nodes($stylesheet) . "\n";

$written = @file_put_contents($target, $css);

if ($written === false) {
    $message = "Fehler: konnte '" . $target . "' nicht schreiben\n";
    if (PHP_SAPI === 'cli') {
        fwrite(STDERR, $message);
    } else {
        echo $message;
    }
    exit(1);
}

$message = "viewer.css geschrieben nach '" . $target . "' (" . $written . " Bytes)\n";
if (PHP_SAPI === 'cli') {
    fwrite(STDERR, $message);
} else {
    echo $message;
}
