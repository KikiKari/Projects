<?php
// abstraction-provenance: {"artifact_sha256": "b15211004f2f4088175c8577cf427b30f60199ceb13df3c787f044460f140f0d", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "php"}
// TikTok-Live-Viewer.css — portiert nach php
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/**
 * Erzeugt das Stylesheet "TikTok-Live-Viewer.css" aus einer strukturellen
 * Beschreibung (Kommentare, Regeln, At-Rules, Keyframes).
 *
 * Aufruf: php TikTok-Live-Viewer.php [zieldatei]
 */

final class CssDocument
{
    /** @var array<int, array<string, mixed>> */
    private array $nodes = [];

    public function comment(string $text): self
    {
        $this->nodes[] = ['type' => 'comment', 'text' => $text];
        return $this;
    }

    /**
     * @param array<string, string> $declarations Eigenschaft => Wert
     */
    public function rule(string $selector, array $declarations): self
    {
        $this->nodes[] = [
            'type' => 'rule',
            'selector' => $selector,
            'declarations' => $declarations,
        ];
        return $this;
    }

    /**
     * At-Rule mit verschachtelten Regeln, z. B. @media.
     */
    public function atRule(string $prelude, callable $build): self
    {
        $child = new self();
        $build($child);
        $this->nodes[] = [
            'type' => 'at',
            'prelude' => $prelude,
            'children' => $child->nodes,
        ];
        return $this;
    }

    /**
     * @param array<string, array<string, string>> $frames Selektor => Deklarationen
     */
    public function keyframes(string $name, array $frames): self
    {
        $children = [];
        foreach ($frames as $selectors => $declarations) {
            $children[] = [
                'type' => 'rule',
                'selector' => (string) $selectors,
                'declarations' => $declarations,
            ];
        }
        $this->nodes[] = [
            'type' => 'at',
            'prelude' => '@keyframes ' . $name,
            'children' => $children,
        ];
        return $this;
    }

    public function render(): string
    {
        return rtrim($this->renderNodes($this->nodes, 0), "\n") . "\n";
    }

    /**
     * @param array<int, array<string, mixed>> $nodes
     */
    private function renderNodes(array $nodes, int $depth): string
    {
        $chunks = [];
        foreach ($nodes as $node) {
            $chunks[] = $this->renderNode($node, $depth);
        }
        // Auf oberster Ebene werden die Bloecke durch Leerzeilen getrennt.
        $separator = $depth === 0 ? "\n" : '';
        return implode($separator, $chunks);
    }

    /**
     * @param array<string, mixed> $node
     */
    private function renderNode(array $node, int $depth): string
    {
        $indent = str_repeat('  ', $depth);

        switch ($node['type']) {
            case 'comment':
                return $indent . '/* ' . $node['text'] . " */\n";

            case 'rule':
                $out = $indent . $node['selector'] . " {\n";
                foreach ($node['declarations'] as $property => $value) {
                    $out .= $indent . '  ' . $property . ': ' . $value . ";\n";
                }
                return $out . $indent . "}\n";

            case 'at':
                $out = $indent . $node['prelude'] . " {\n";
                $out .= $this->renderNodes($node['children'], $depth + 1);
                return $out . $indent . "}\n";
        }

        return '';
    }
}

$target = $argv[1] ?? 'TikTok-Live-Viewer.css';

$doc = new CssDocument();

$doc->comment('abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}');
$doc->comment('TikTok-Live-Viewer.html — portiert nach css');
$doc->comment('Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html');
$doc->comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py');

$doc->rule(':root', [
    '--bg' => '#0f1115',
    '--card' => '#171a21',
    '--line' => '#262b36',
    '--text' => '#f2f4f8',
    '--muted' => '#9aa3b2',
    '--tt' => '#fe2c55',
    '--ok' => '#22c55e',
    '--warn' => '#f59e0b',
    'color-scheme' => 'dark',
]);

$doc->atRule('@media (prefers-color-scheme: light)', static function (CssDocument $media): void {
    $media->rule(':root', [
        '--bg' => '#f6f7f9',
        '--card' => '#fff',
        '--line' => '#e3e6ea',
        '--text' => '#16191d',
        '--muted' => '#6b7280',
    ]);
});

$doc->rule('*', [
    'box-sizing' => 'border-box',
]);

$doc->rule('body', [
    'margin' => '0',
    'background' => 'var(--bg)',
    'color' => 'var(--text)',
    'font' => '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
]);

$doc->rule('.wrap', [
    'max-width' => '1180px',
    'margin' => '0 auto',
    'padding' => '16px',
]);

$doc->rule('header', [
    'display' => 'flex',
    'gap' => '12px',
    'align-items' => 'center',
    'flex-wrap' => 'wrap',
    'margin-bottom' => '12px',
]);

$doc->rule('h1', [
    'font-size' => '17px',
    'margin' => '0',
    'font-weight' => '650',
]);

$doc->rule('.badge', [
    'display' => 'inline-flex',
    'align-items' => 'center',
    'gap' => '6px',
    'font-size' => '11.5px',
    'font-weight' => '700',
    'padding' => '3px 10px',
    'border-radius' => '99px',
    'background' => '#2a2f3a',
    'color' => 'var(--muted)',
]);

$doc->rule('.badge.live', [
    'background' => 'var(--tt)',
    'color' => '#fff',
]);

$doc->rule('.badge .dot', [
    'width' => '6px',
    'height' => '6px',
    'border-radius' => '50%',
    'background' => 'currentColor',
]);

$doc->rule('.badge.live .dot', [
    'animation' => 'pulse 1.6s infinite',
]);

$doc->keyframes('pulse', [
    '0%, 100%' => ['opacity' => '1'],
    '50%' => ['opacity' => '.25'],
]);

$doc->rule('input, select, button', [
    'font' => 'inherit',
    'border-radius' => '8px',
    'border' => '1px solid var(--line)',
    'background' => 'var(--card)',
    'color' => 'var(--text)',
    'padding' => '9px 12px',
]);

$doc->rule('input', [
    'min-width' => '220px',
]);

$doc->rule('button', [
    'cursor' => 'pointer',
    'font-weight' => '600',
]);

$doc->rule('button.primary', [
    'background' => 'var(--tt)',
    'border-color' => 'var(--tt)',
    'color' => '#fff',
]);

$doc->rule('.row', [
    'display' => 'flex',
    'gap' => '8px',
    'flex-wrap' => 'wrap',
    'align-items' => 'center',
    'margin-bottom' => '10px',
]);

$doc->rule('.grid', [
    'display' => 'grid',
    'grid-template-columns' => 'minmax(0, 2fr) minmax(280px, 1fr)',
    'gap' => '14px',
]);

$doc->atRule('@media (max-width: 900px)', static function (CssDocument $media): void {
    $media->rule('.grid', [
        'grid-template-columns' => '1fr',
    ]);
});

$doc->rule('.card', [
    'background' => 'var(--card)',
    'border' => '1px solid var(--line)',
    'border-radius' => '12px',
    'padding' => '14px',
]);

$doc->rule('.player', [
    'position' => 'relative',
    'width' => '100%',
    'aspect-ratio' => '9/16',
    'max-height' => '80vh',
    'background' => '#000',
    'border-radius' => '12px',
    'overflow' => 'hidden',
    'border' => '1px solid var(--line)',
]);

$doc->rule('.player iframe', [
    'position' => 'absolute',
    'inset' => '0',
    'width' => '100%',
    'height' => '100%',
    'border' => '0',
]);

$doc->rule('.ph', [
    'position' => 'absolute',
    'inset' => '0',
    'display' => 'flex',
    'flex-direction' => 'column',
    'gap' => '10px',
    'align-items' => 'center',
    'justify-content' => 'center',
    'color' => 'var(--muted)',
    'text-align' => 'center',
    'padding' => '26px',
]);

$doc->rule('h2', [
    'font-size' => '11.5px',
    'text-transform' => 'uppercase',
    'letter-spacing' => '.05em',
    'color' => 'var(--muted)',
    'margin' => '0 0 8px',
    'font-weight' => '650',
]);

$doc->rule('.meta', [
    'color' => 'var(--muted)',
    'font-size' => '13px',
]);

$doc->rule('.strong', [
    'color' => 'var(--text)',
    'font-weight' => '600',
]);

$doc->rule('.stream', [
    'display' => 'flex',
    'gap' => '10px',
    'padding' => '6px 0',
    'border-bottom' => '1px solid var(--line)',
    'font-size' => '13px',
]);

$doc->rule('.stream:last-child', [
    'border-bottom' => '0',
]);

$doc->rule('.stream .when', [
    'color' => 'var(--muted)',
    'white-space' => 'nowrap',
    'font-variant-numeric' => 'tabular-nums',
]);

$doc->rule('.stream .t', [
    'flex' => '1',
    'min-width' => '0',
    'overflow' => 'hidden',
    'text-overflow' => 'ellipsis',
    'white-space' => 'nowrap',
]);

$doc->rule('.stream.now', [
    'color' => 'var(--tt)',
    'font-weight' => '650',
]);

$doc->rule('.hint', [
    'font-size' => '12.5px',
    'color' => 'var(--muted)',
    'line-height' => '1.45',
    'margin-top' => '10px',
]);

$doc->rule('a', [
    'color' => 'var(--tt)',
]);

$doc->rule('a:hover', [
    'text-decoration' => 'underline',
]);

$doc->rule('code', [
    'background' => 'rgba(127, 127, 127, .15)',
    'padding' => '1px 5px',
    'border-radius' => '4px',
    'font-size' => '12.5px',
    'font-family' => 'ui-monospace, SFMono-Regular, Menlo, monospace',
]);

$css = $doc->render();

if (@file_put_contents($target, $css) === false) {
    fwrite(STDERR, 'Fehler: konnte "' . $target . '" nicht schreiben.' . PHP_EOL);
    exit(1);
}

fwrite(STDOUT, 'geschrieben: ' . $target . PHP_EOL);
