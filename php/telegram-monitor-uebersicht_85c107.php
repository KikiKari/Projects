<?php
// abstraction-provenance: {"artifact_sha256": "a507a59244bd9953a7fc51a43ee1e5d0b7f88da51feb06ac2edcaef3cafe7656", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "php"}
// telegram-monitor-uebersicht.css — portiert nach php
// Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py
/**
 * Generates the telegram-monitor-uebersicht.css stylesheet programmatically.
 * Usage: php generate-css.php <output-file>
 */

declare(strict_types=1);

function buildCssRules(): array
{
    return [
        ':root' => [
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
        ],
        '*' => [
            'box-sizing' => 'border-box',
        ],
        'body' => [
            'margin' => '0',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'font' => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
        ],
        '.wrap' => [
            'max-width' => '940px',
            'margin' => '0 auto',
            'padding' => '4px 2px 40px',
        ],
        'h1' => [
            'font-size' => '20px',
            'margin' => '0 0 4px',
        ],
        'h2' => [
            'font-size' => '14px',
            'margin' => '26px 0 10px',
            'text-transform' => 'uppercase',
            'letter-spacing' => '.05em',
            'color' => 'var(--muted)',
            'font-weight' => '650',
        ],
        '.sub' => [
            'color' => 'var(--muted)',
            'font-size' => '13px',
            'margin' => '0 0 12px',
        ],
        '.bar' => [
            'display' => 'flex',
            'gap' => '8px',
            'flex-wrap' => 'wrap',
            'align-items' => 'center',
            'margin' => '12px 0 6px',
        ],
        'select, input' => [
            'font' => 'inherit',
            'border' => '1px solid var(--line)',
            'border-radius' => '8px',
            'padding' => '7px 10px',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
        ],
        'button' => [
            'font' => 'inherit',
            'font-weight' => '600',
            'border' => '1px solid var(--line)',
            'background' => 'var(--bg)',
            'color' => 'var(--text)',
            'border-radius' => '8px',
            'padding' => '7px 13px',
            'cursor' => 'pointer',
        ],
        'button.primary' => [
            'background' => 'var(--accent)',
            'border-color' => 'var(--accent)',
            'color' => '#fff',
        ],
        'button:disabled' => [
            'opacity' => '.55',
            'cursor' => 'default',
        ],
        '.live' => [
            'display' => 'inline-flex',
            'align-items' => 'center',
            'gap' => '7px',
            'font-size' => '12.5px',
            'color' => 'var(--muted)',
            'font-weight' => '600',
        ],
        '.dot' => [
            'width' => '9px',
            'height' => '9px',
            'border-radius' => '50%',
            'background' => 'var(--ok)',
            'animation' => 'pulse 1.8s infinite',
        ],
        '.dot.paused' => [
            'background' => 'var(--muted)',
            'animation' => 'none',
        ],
        '.dot.err' => [
            'background' => 'var(--err)',
            'animation' => 'none',
        ],
        '@keyframes pulse' => [
            '0%, 100%' => ['opacity' => '1'],
            '50%' => ['opacity' => '.3'],
        ],
        '.chips' => [
            'display' => 'flex',
            'gap' => '6px',
            'flex-wrap' => 'wrap',
            'margin' => '8px 0 4px',
        ],
        '.chip' => [
            'font-size' => '11.5px',
            'padding' => '3px 9px',
            'border-radius' => '99px',
            'background' => 'var(--ok-soft)',
            'color' => 'var(--ok)',
            'font-weight' => '650',
        ],
        '.chip.off' => [
            'background' => 'var(--soft)',
            'color' => 'var(--muted)',
        ],
        '.chip.mode' => [
            'background' => 'var(--accent-soft)',
            'color' => 'var(--accent)',
        ],
        '.chip.warn' => [
            'background' => 'var(--warn-soft)',
            'color' => 'var(--warn)',
        ],
        '.card' => [
            'border' => '1px solid var(--line)',
            'border-radius' => '12px',
            'padding' => '14px 16px',
            'margin-bottom' => '10px',
        ],
        '.head' => [
            'display' => 'flex',
            'gap' => '11px',
            'align-items' => 'flex-start',
        ],
        '.avatar' => [
            'width' => '38px',
            'height' => '38px',
            'border-radius' => '50%',
            'object-fit' => 'cover',
            'background' => 'var(--soft)',
            'flex' => 'none',
        ],
        '.title' => [
            'font-weight' => '650',
            'font-size' => '15px',
            'display' => 'flex',
            'gap' => '7px',
            'align-items' => 'center',
            'flex-wrap' => 'wrap',
        ],
        '.meta' => [
            'color' => 'var(--muted)',
            'font-size' => '12.5px',
            'margin-top' => '2px',
        ],
        '.desc' => [
            'font-size' => '13.5px',
            'margin-top' => '7px',
            'white-space' => 'pre-wrap',
        ],
        '.tag' => [
            'font-size' => '11px',
            'padding' => '2px 7px',
            'border-radius' => '5px',
            'background' => 'var(--soft)',
            'color' => 'var(--muted)',
            'font-weight' => '650',
        ],
        '.tag.tg' => [
            'background' => 'var(--accent-soft)',
            'color' => 'var(--accent)',
        ],
        '.tag.dc' => [
            'background' => 'var(--discord-soft)',
            'color' => 'var(--discord)',
        ],
        '.tag.ok' => [
            'background' => 'var(--ok-soft)',
            'color' => 'var(--ok)',
        ],
        '.tag.no' => [
            'background' => 'var(--err-soft)',
            'color' => 'var(--err)',
        ],
        '.score' => [
            'font-variant-numeric' => 'tabular-nums',
            'font-size' => '11.5px',
            'color' => 'var(--muted)',
            'border' => '1px solid var(--line)',
            'border-radius' => '5px',
            'padding' => '1px 6px',
        ],
        '.stream' => [
            'max-height' => '430px',
            'overflow' => 'auto',
            'border' => '1px solid var(--line)',
            'border-radius' => '10px',
            'padding' => '4px 12px',
            'margin-top' => '11px',
            'background' => 'var(--soft)',
        ],
        '.post' => [
            'border-left' => '3px solid var(--accent-soft)',
            'padding' => '6px 0 6px 11px',
            'margin' => '9px 0',
            'background' => 'var(--bg)',
            'border-radius' => '0 6px 6px 0',
            'padding-right' => '8px',
        ],
        '.post.fresh' => [
            'border-left-color' => 'var(--ok)',
            'background' => '#f3fbf5',
        ],
        '.when' => [
            'color' => 'var(--muted)',
            'font-size' => '12px',
        ],
        '.txt' => [
            'font-size' => '13.5px',
            'white-space' => 'pre-wrap',
            'margin-top' => '3px',
            'word-break' => 'break-word',
        ],
        '.reac' => [
            'font-size' => '12px',
            'color' => 'var(--muted)',
            'margin-top' => '4px',
        ],
        '.new-badge' => [
            'background' => 'var(--ok)',
            'color' => '#fff',
            'font-size' => '10.5px',
            'font-weight' => '700',
            'padding' => '1px 6px',
            'border-radius' => '4px',
            'margin-left' => '6px',
        ],
        '.empty' => [
            'color' => 'var(--muted)',
            'border' => '1px dashed var(--line)',
            'border-radius' => '10px',
            'padding' => '16px',
            'text-align' => 'center',
            'font-size' => '13.5px',
        ],
        '.errbox' => [
            'background' => 'var(--err-soft)',
            'border' => '1px solid #f5c6c2',
            'color' => 'var(--err)',
            'padding' => '9px 12px',
            'border-radius' => '8px',
            'font-size' => '13px',
            'margin-top' => '8px',
        ],
        '.note' => [
            'background' => 'var(--soft)',
            'border' => '1px solid var(--line)',
            'border-radius' => '10px',
            'padding' => '12px 14px',
            'font-size' => '13.5px',
            'color' => 'var(--muted)',
            'margin-top' => '18px',
        ],
        '.note b' => [
            'color' => 'var(--text)',
        ],
        'code' => [
            'background' => 'var(--soft)',
            'padding' => '1px 5px',
            'border-radius' => '4px',
            'font-size' => '12.5px',
            'font-family' => 'ui-monospace,SFMono-Regular,Menlo,monospace',
        ],
        'a' => [
            'color' => 'var(--accent)',
            'text-decoration' => 'none',
        ],
        'a:hover' => [
            'text-decoration' => 'underline',
        ],
        'details' => [
            'margin-top' => '20px',
            'border' => '1px solid var(--line)',
            'border-radius' => '12px',
            'padding' => '12px 14px',
        ],
        'summary' => [
            'cursor' => 'pointer',
            'font-weight' => '650',
            'font-size' => '14px',
        ],
    ];
}

function formatCss(array $rules): string
{
    $output = [];
    foreach ($rules as $selector => $declarations) {
        if (str_starts_with($selector, '@keyframes')) {
            $output[] = formatKeyframes($selector, $declarations);
        } else {
            $output[] = formatRule($selector, $declarations);
        }
    }
    return implode("\n\n", $output);
}

function formatRule(string $selector, array $declarations): string
{
    $lines = [];
    foreach ($declarations as $property => $value) {
        $lines[] = "  $property: $value;";
    }
    return "$selector {\n" . implode("\n", $lines) . "\n}";
}

function formatKeyframes(string $selector, array $keyframes): string
{
    $lines = [];
    foreach ($keyframes as $keyframeSelector => $declarations) {
        $inner = [];
        foreach ($declarations as $property => $value) {
            $inner[] = "    $property: $value;";
        }
        $lines[] = "  $keyframeSelector {\n" . implode("\n", $inner) . "\n  }";
    }
    return "$selector {\n" . implode("\n", $lines) . "\n}";
}

function writeCssFile(string $outputPath): void
{
    $rules = buildCssRules();
    $css = formatCss($rules);
    
    // Prepend the provenance comment block
    $header = <<<'HEADER'
/* abstraction-provenance: {"artifact_sha256": "5b8cfaaba77e653e13e5534372bd3b6fd0149728a758265aafaff7c082e0de88", "source_sha256": "bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4", "target_language": "css"} */
/* telegram-monitor-uebersicht.html — portiert nach css */
/* Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html */
/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */

HEADER;
    
    $result = $header . $css . "\n";
    
    $bytes = file_put_contents($outputPath, $result);
    if ($bytes === false) {
        throw new RuntimeException("Failed to write CSS file to: $outputPath");
    }
    echo "Successfully wrote $bytes bytes to $outputPath\n";
}

// CLI entry point
if (php_sapi_name() === 'cli') {
    if ($argc < 2) {
        fwrite(STDERR, "Usage: php {$argv[0]} <output-file>\n");
        exit(1);
    }
    try {
        writeCssFile($argv[1]);
    } catch (Throwable $e) {
        fwrite(STDERR, "Error: {$e->getMessage()}\n");
        exit(1);
    }
}
