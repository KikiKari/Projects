<?php
// abstraction-provenance: {"artifact_sha256": "e60b876c42a474b414f4812e84e2b399d2ac2585966afbd202b8bf97dfe1fc1a", "source_sha256": "b32c733987d23de98ace1b2a5119f7cb7989a0887c165c1db133ecb4ef278438", "target_language": "php"}
// index_f17dea.css — portiert nach php
// Quelle: css, Projects@abstractions:css/index_f17dea.css
// Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

/**
 * Erzeugt das CSS-Dokument index_f17dea.css und schreibt es in eine Datei.
 *
 * Aufruf: php index_f17dea.php <zieldatei>
 */

/**
 * Baut einen Regelknoten (Selektor + Deklarationen).
 *
 * @param array<int, array{0: string, 1: string}> $deklarationen
 */
function cssRegel(string $selektor, array $deklarationen): array
{
    return [
        'typ'          => 'regel',
        'selektor'     => $selektor,
        'deklarationen' => $deklarationen,
    ];
}

/**
 * Baut einen Kommentarknoten.
 */
function cssKommentar(string ...$zeilen): array
{
    return [
        'typ'    => 'kommentar',
        'zeilen' => $zeilen,
    ];
}

/**
 * Baut einen Media-Query-Knoten mit verschachtelten Regeln.
 */
function cssMedia(string $bedingung, array $kinder): array
{
    return [
        'typ'       => 'media',
        'bedingung' => $bedingung,
        'kinder'    => $kinder,
    ];
}

/**
 * Erzeugt die vollstaendige Dokumentstruktur.
 */
function cssDokument(): array
{
    return [
        cssKommentar('abstraction-provenance: {"artifact_sha256": "9ebfdd610ffe88b7273a5ac8e215314a7bee0dffecf25fe9a995b6a39703e204", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "css"}'),
        cssKommentar('index.html — portiert nach css'),
        cssKommentar('Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html'),
        cssKommentar('auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html'),
        cssKommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

        /* General Styles */
        cssKommentar('General Styles'),
        cssRegel('html', [
            ['scroll-padding-top', '60px'],
        ]),
        cssRegel('body.has-navbar-fixed-top', [
            ['padding-top', '60px'],
        ]),

        /* Navbar Styles */
        cssKommentar('Navbar Styles'),
        cssRegel('.navbar.is-fixed-top', [
            ['position', 'fixed'],
            ['top', '0'],
            ['left', '0'],
            ['right', '0'],
            ['z-index', '30'],
            ['min-height', '3.25rem'],
        ]),
        cssRegel('.navbar.is-flex-touch', [
            ['display', 'flex'],
        ]),
        cssRegel('.container.is-justify-content-space-around', [
            ['justify-content', 'space-around'],
        ]),
        cssRegel('.navbar-brand', [
            ['display', 'flex'],
            ['align-items', 'center'],
        ]),
        cssRegel('.navbar-logo', [
            ['display', 'flex'],
            ['align-items', 'center'],
        ]),
        cssRegel('.navbar-logo-tm', [
            ['font-size', '0.75rem'],
            ['margin-left', '0.25rem'],
        ]),
        cssRegel('.navbar-burger', [
            ['display', 'block'],
            ['position', 'relative'],
            ['cursor', 'pointer'],
        ]),
        cssRegel('.navbar-burger span', [
            ['display', 'block'],
            ['height', '1px'],
            ['width', '20px'],
            ['background-color', 'currentColor'],
            ['margin', '5px 0'],
            ['transition', 'transform 0.3s ease'],
        ]),
        cssRegel('.navbar-menu', [
            ['display', 'none'],
        ]),
        cssRegel('.navbar-start, .navbar-end', [
            ['display', 'flex'],
            ['align-items', 'center'],
        ]),
        cssRegel('.navbar-item', [
            ['display', 'block'],
            ['padding', '0.5rem 0.75rem'],
        ]),
        cssRegel('.navbar-link', [
            ['display', 'block'],
            ['padding', '0.5rem 0.75rem'],
        ]),
        cssRegel('.navbar-dropdown', [
            ['display', 'none'],
            ['position', 'absolute'],
            ['top', '100%'],
            ['left', '0'],
            ['background-color', 'white'],
            ['border-radius', '4px'],
            ['box-shadow', '0 0.5em 1em -0.125em rgba(10, 10, 10, 0.1)'],
        ]),
        cssRegel('.navbar-dropdown.is-right', [
            ['left', 'auto'],
            ['right', '0'],
        ]),
        cssRegel('.navbar-dropdown.is-rounded', [
            ['border-radius', '4px'],
        ]),
        cssRegel('.navbar-divider', [
            ['display', 'block'],
            ['height', '1px'],
            ['background-color', '#dbdbdb'],
            ['margin', '0.5rem 0'],
        ]),
        cssRegel('.has-dropdown:hover .navbar-dropdown', [
            ['display', 'block'],
        ]),
        cssRegel('.navbar-search-wrapper', [
            ['display', 'flex'],
            ['align-items', 'center'],
        ]),
        cssRegel('.field.has-addons', [
            ['display', 'flex'],
        ]),
        cssRegel('.control', [
            ['position', 'relative'],
        ]),
        cssRegel('.autoComplete_options', [
            ['flex-grow', '1'],
        ]),
        cssRegel('.input', [
            ['display', 'block'],
            ['width', '100%'],
            ['padding', '0.375rem 0.75rem'],
            ['font-size', '1rem'],
            ['line-height', '1.5'],
            ['color', '#495057'],
            ['background-color', '#fff'],
            ['background-clip', 'padding-box'],
            ['border', '1px solid #ced4da'],
            ['border-radius', '0.25rem'],
            ['transition', 'border-color 0.15s ease-in-out, box-shadow 0.15s ease-in-out'],
        ]),
        cssRegel('.button.is-primary', [
            ['background-color', '#00d1b2'],
            ['border-color', 'transparent'],
            ['color', '#fff'],
        ]),
        cssRegel('.icon', [
            ['display', 'inline-flex'],
            ['justify-content', 'center'],
            ['align-items', 'center'],
        ]),
        cssRegel('.modal', [
            ['position', 'fixed'],
            ['top', '0'],
            ['left', '0'],
            ['right', '0'],
            ['bottom', '0'],
            ['z-index', '40'],
            ['display', 'none'],
            ['opacity', '0'],
            ['transition', 'opacity 0.15s linear'],
        ]),
        cssRegel('.modal.is-active', [
            ['display', 'flex'],
            ['opacity', '1'],
        ]),
        cssRegel('.modal-background', [
            ['position', 'absolute'],
            ['top', '0'],
            ['left', '0'],
            ['right', '0'],
            ['bottom', '0'],
            ['background-color', 'rgba(10, 10, 10, 0.86)'],
        ]),
        cssRegel('.modal-content', [
            ['position', 'relative'],
            ['width', '100%'],
            ['max-height', 'calc(100vh - 160px)'],
            ['overflow', 'auto'],
            ['margin', '0 auto'],
            ['padding', '20px'],
        ]),
        cssRegel('.box', [
            ['background-color', 'white'],
            ['border-radius', '6px'],
            ['box-shadow', '0 0.5em 1em -0.125em rgba(10, 10, 10, 0.1), 0 0 0 1px rgba(10, 10, 10, 0.02)'],
            ['padding', '1.25rem'],
        ]),
        cssRegel('.modal-close', [
            ['position', 'absolute'],
            ['top', '20px'],
            ['right', '20px'],
            ['width', '40px'],
            ['height', '40px'],
            ['background', 'none'],
            ['border', 'none'],
            ['cursor', 'pointer'],
        ]),
        cssRegel('.options-search-controls', [
            ['display', 'flex'],
            ['flex-direction', 'column'],
            ['gap', '1rem'],
        ]),
        cssRegel('.centreToggle', [
            ['display', 'flex'],
            ['align-items', 'center'],
            ['gap', '0.5rem'],
        ]),
        cssRegel('.centreToggle input[type="checkbox"]', [
            ['width', 'var(--switch-width, 10.5em)'],
            ['height', '2em'],
            ['appearance', 'none'],
            ['background', '#ccc'],
            ['border-radius', '1em'],
            ['position', 'relative'],
            ['cursor', 'pointer'],
        ]),
        cssRegel('.centreToggle input[type="checkbox"]:checked', [
            ['background', '#00d1b2'],
        ]),
        cssRegel('.centreToggle input[type="checkbox"]::before', [
            ['content', "''"],
            ['position', 'absolute'],
            ['width', '1.6em'],
            ['height', '1.6em'],
            ['background', 'white'],
            ['border-radius', '50%'],
            ['top', '0.2em'],
            ['left', '0.2em'],
            ['transition', 'transform 0.3s'],
        ]),
        cssRegel('.centreToggle input[type="checkbox"]:checked::before', [
            ['transform', 'translateX(calc(var(--switch-width, 10.5em) - 2em))'],
        ]),
        cssRegel('.centreToggle .text, .centreToggle .on, .centreToggle .off', [
            ['font-weight', 'bold'],
        ]),
        cssRegel('.centreToggle .on, .centreToggle .off', [
            ['position', 'absolute'],
            ['top', '50%'],
            ['transform', 'translateY(-50%)'],
        ]),
        cssRegel('.centreToggle .on', [
            ['left', '0.5em'],
            ['color', 'white'],
        ]),
        cssRegel('.centreToggle .off', [
            ['right', '0.5em'],
            ['color', '#333'],
        ]),

        /* Hero Section */
        cssKommentar('Hero Section'),
        cssRegel('.hero.is-medium', [
            ['min-height', '300px'],
        ]),
        cssRegel('.hero.is-primary', [
            ['background-color', '#00d1b2'],
            ['color', '#fff'],
        ]),
        cssRegel('.hero-body', [
            ['padding', '3rem 1.5rem'],
        ]),
        cssRegel('.title.is-1', [
            ['font-size', '3rem'],
        ]),
        cssRegel('.subtitle.is-4', [
            ['font-size', '1.5rem'],
        ]),
        cssRegel('.mt-3', [
            ['margin-top', '0.75rem'],
        ]),
        cssRegel('.has-text-centered', [
            ['text-align', 'center'],
        ]),

        /* Cards */
        cssKommentar('Cards'),
        cssRegel('.card-home', [
            ['border-radius', '6px'],
            ['box-shadow', '0 0.5em 1em -0.125em rgba(10, 10, 10, 0.1), 0 0 0 1px rgba(10, 10, 10, 0.02)'],
            ['background-color', 'white'],
            ['margin-bottom', '1.5rem'],
        ]),
        cssRegel('.card-content', [
            ['padding', '1.5rem'],
        ]),
        cssRegel('.content.has-text-centered', [
            ['text-align', 'center'],
        ]),
        cssRegel('.title.is-5', [
            ['font-size', '1.25rem'],
            ['margin-bottom', '0.5rem'],
        ]),
        cssRegel('.has-text-primary', [
            ['color', '#00d1b2 !important'],
        ]),
        cssRegel('.icon.is-large', [
            ['font-size', '2rem'],
        ]),
        cssRegel('.button.is-primary', [
            ['background-color', '#00d1b2'],
            ['border-color', 'transparent'],
            ['color', '#fff'],
        ]),

        /* Links Block */
        cssKommentar('Links Block'),
        cssRegel('.raku.links-block', [
            ['background-color', '#f5f5f5'],
            ['padding', '2rem 0'],
        ]),
        cssRegel('.columns.is-vcentered', [
            ['align-items', 'center'],
        ]),
        cssRegel('.column.is-one-third', [
            ['flex', 'none'],
            ['width', '33.3333%'],
        ]),
        cssRegel('.column.is-two-thirds', [
            ['flex', 'none'],
            ['width', '66.6666%'],
        ]),
        cssRegel('.pt-5', [
            ['padding-top', '1.5rem'],
        ]),
        cssRegel('.head', [
            ['font-weight', 'bold'],
            ['margin-bottom', '0.5rem'],
        ]),

        /* Footer */
        cssKommentar('Footer'),
        cssRegel('.footer.main-footer', [
            ['background-color', '#fafafa'],
            ['padding', '3rem 1.5rem'],
        ]),
        cssRegel('.level', [
            ['display', 'flex'],
            ['justify-content', 'space-between'],
            ['align-items', 'center'],
        ]),
        cssRegel('.level-left, .level-right', [
            ['display', 'flex'],
            ['align-items', 'center'],
        ]),
        cssRegel('.level-item', [
            ['margin', '0 0.5rem'],
        ]),

        /* Responsive Adjustments */
        cssKommentar('Responsive Adjustments'),
        cssMedia('screen and (max-width: 1023px)', [
            cssRegel('.navbar-menu', [
                ['background-color', 'white'],
                ['box-shadow', '0 8px 16px rgba(10, 10, 10, 0.1)'],
                ['padding', '0.5rem 0'],
            ]),
            cssRegel('.navbar-menu.is-active', [
                ['display', 'block'],
            ]),
            cssRegel('.navbar-end', [
                ['margin-top', '1rem'],
            ]),
        ]),
        cssMedia('screen and (max-width: 768px)', [
            cssRegel('.title.is-1.is-size-2-mobile', [
                ['font-size', '2rem'],
            ]),
            cssRegel('.columns.is-multiline', [
                ['display', 'flex'],
                ['flex-wrap', 'wrap'],
            ]),
            cssRegel('.column.is-one-half, .column.is-one-third', [
                ['width', '100%'],
            ]),
            cssRegel('.raku.links-block .columns', [
                ['flex-direction', 'column'],
            ]),
            cssRegel('.column.is-one-third, .column.is-two-thirds', [
                ['width', '100%'],
            ]),
        ]),
    ];
}

/**
 * Rendert die Knotenliste als CSS-Text.
 */
function cssRendern(array $knoten, int $ebene = 0): string
{
    $einrueckung = str_repeat('    ', $ebene);
    $ausgabe     = '';

    foreach ($knoten as $eintrag) {
        switch ($eintrag['typ']) {
            case 'kommentar':
                foreach ($eintrag['zeilen'] as $zeile) {
                    $ausgabe .= $einrueckung . '/* ' . $zeile . " */\n";
                }
                break;

            case 'regel':
                $ausgabe .= $einrueckung . $eintrag['selektor'] . " {\n";
                foreach ($eintrag['deklarationen'] as $deklaration) {
                    $ausgabe .= $einrueckung . '    '
                        . $deklaration[0] . ': ' . $deklaration[1] . ";\n";
                }
                $ausgabe .= $einrueckung . "}\n";
                break;

            case 'media':
                $ausgabe .= $einrueckung . '@media ' . $eintrag['bedingung'] . " {\n";
                $innen = rtrim(cssRendern($eintrag['kinder'], $ebene + 1), "\n");
                if ($innen !== '') {
                    $ausgabe .= $innen . "\n";
                }
                $ausgabe .= $einrueckung . "}\n";
                break;

            default:
                throw new RuntimeException('Unbekannter Knotentyp: ' . $eintrag['typ']);
        }

        $ausgabe .= "\n";
    }

    return $ausgabe;
}

/* ------------------------------------------------------------------ */
/* Programmstart                                                       */
/* ------------------------------------------------------------------ */

$ziel = $argv[1] ?? '';

if ($ziel === '') {
    fwrite(STDERR, 'Aufruf: php ' . basename(__FILE__) . " <zieldatei>\n");
    exit(1);
}

$css = rtrim(cssRendern(cssDokument()), "\n") . "\n";

if (file_put_contents($ziel, $css) === false) {
    fwrite(STDERR, "Fehler: konnte '" . $ziel . "' nicht schreiben.\n");
    exit(1);
}

fwrite(STDERR, 'CSS geschrieben nach: ' . $ziel . "\n");
