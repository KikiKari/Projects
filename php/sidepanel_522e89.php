<?php
// abstraction-provenance: {"artifact_sha256": "7ceb4b85d3adb6c3405b0ff77bf39e0960beb940f9ba2add81ab9016c82da304", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "php"}
// sidepanel.css — portiert nach php
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

class CssGenerator
{
    /** @var array<string, mixed> */
    private array $rules = [];

    /** @var array<string, string> */
    private array $customProperties = [];

    /** @var array<string, string> */
    private array $comments = [];

    public function setCustomProperty(string $name, string $value): self
    {
        $this->customProperties[$name] = $value;
        return $this;
    }

    public function addRule(string $selector, array $properties, ?string $media = null, ?string $comment = null): self
    {
        $this->rules[] = [
            'selector' => $selector,
            'properties' => $properties,
            'media' => $media,
            'comment' => $comment,
        ];
        return $this;
    }

    public function generate(): string
    {
        $output = [];

        if (!empty($this->customProperties)) {
            $output[] = $this->renderRule(':root', $this->customProperties);
        }

        $mediaGroups = [];
        foreach ($this->rules as $rule) {
            $media = $rule['media'] ?? '';
            $mediaGroups[$media][] = $rule;
        }

        foreach ($mediaGroups as $media => $rules) {
            if ($media !== '') {
                $output[] = "@media {$media} {";
            }
            foreach ($rules as $rule) {
                if ($rule['comment'] !== null) {
                    $output[] = "/* {$rule['comment']} */";
                }
                $output[] = $this->renderRule($rule['selector'], $rule['properties']);
            }
            if ($media !== '') {
                $output[] = "}";
            }
        }

        return implode("\n", $output) . "\n";
    }

    private function renderRule(string $selector, array $properties): string
    {
        $lines = ["{$selector} {"];
        foreach ($properties as $property => $value) {
            $lines[] = "  {$property}: {$value};";
        }
        $lines[] = "}";
        return implode("\n", $lines);
    }

    public function writeToFile(string $path): void
    {
        $css = $this->generate();
        $dir = dirname($path);
        if (!is_dir($dir)) {
            mkdir($dir, 0755, true);
        }
        file_put_contents($path, $css);
    }
}

function buildSidepanelCss(): CssGenerator
{
    $css = new CssGenerator();

    $css->setCustomProperty('color-scheme', 'light dark')
        ->setCustomProperty('font-family', 'Inter, "Segoe UI", system-ui, sans-serif')
        ->setCustomProperty('--accent', '#fe2c55')
        ->setCustomProperty('--accent-dark', '#d91f46')
        ->setCustomProperty('--surface', 'color-mix(in srgb, Canvas 94%, CanvasText 6%)')
        ->setCustomProperty('--border', 'color-mix(in srgb, CanvasText 18%, transparent)')
        ->setCustomProperty('--muted', 'color-mix(in srgb, CanvasText 65%, transparent)')
        ->setCustomProperty('--good', '#147d45')
        ->setCustomProperty('--warn', '#a65f00')
        ->setCustomProperty('--bad', '#b42318');

    $css->addRule('*', ['box-sizing' => 'border-box']);
    $css->addRule('body', [
        'margin' => '0',
        'background' => 'Canvas',
        'color' => 'CanvasText',
        'min-width' => '300px',
    ]);
    $css->addRule('header', [
        'padding' => '11px 18px',
        'background' => 'linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)',
        'border-bottom' => '1px solid var(--border)',
    ]);
    $css->addRule('h2', ['margin' => '0', 'font-size' => '15px']);
    $css->addRule('main', [
        'padding' => '14px',
        'display' => 'grid',
        'grid-template-columns' => 'minmax(0, 1fr)',
        'gap' => '12px',
    ]);
    $css->addRule('section', [
        'min-width' => '0',
        'padding' => '14px',
        'background' => 'var(--surface)',
        'border' => '1px solid var(--border)',
        'border-radius' => '13px',
        'box-shadow' => '0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)',
    ]);
    $css->addRule('.section-title, .button-row', [
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'space-between',
        'gap' => '8px',
    ]);
    $css->addRule('.section-title', ['min-width' => '0', 'flex-wrap' => 'wrap']);
    $css->addRule('.title-actions', [
        'display' => 'flex',
        'min-width' => '0',
        'max-width' => '100%',
        'align-items' => 'center',
        'justify-content' => 'flex-end',
        'flex-wrap' => 'wrap',
        'gap' => '6px',
    ]);
    $css->addRule('.status-led', [
        'width' => '11px',
        'height' => '11px',
        'flex' => '0 0 11px',
        'border-radius' => '50%',
        'background' => 'var(--bad)',
        'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)',
    ]);
    $css->addRule('.status-led.on', [
        'background' => 'var(--good)',
        'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)',
    ]);
    $css->addRule('.status-led.off', ['background' => 'var(--bad)']);
    $css->addRule('.button-row', [
        'justify-content' => 'flex-start',
        'flex-wrap' => 'wrap',
        'margin-top' => '10px',
    ]);
    $css->addRule('button', [
        'border' => '0',
        'border-radius' => '9px',
        'padding' => '9px 11px',
        'font' => 'inherit',
        'font-size' => '12px',
        'font-weight' => '700',
        'cursor' => 'pointer',
    ]);
    $css->addRule('button:disabled', ['cursor' => 'not-allowed', 'opacity' => '.55']);
    $css->addRule('.compact', ['padding' => '7px 9px']);
    $css->addRule('.settings-button', ['min-width' => '34px', 'font-size' => '17px', 'line-height' => '1']);
    $css->addRule('.primary', ['color' => 'white', 'background' => 'var(--accent)']);
    $css->addRule('.primary:hover', ['background' => 'var(--accent-dark)']);
    $css->addRule('.secondary', [
        'color' => 'CanvasText',
        'background' => 'color-mix(in srgb, CanvasText 9%, Canvas)',
        'border' => '1px solid var(--border)',
    ]);
    $css->addRule('.ghost', ['color' => 'var(--muted)', 'background' => 'transparent']);
    $css->addRule('.danger-outline', [
        'color' => 'var(--bad)',
        'border-color' => 'color-mix(in srgb, var(--bad) 45%, transparent)',
    ]);
    $css->addRule('#enable-captions', ['width' => '100%', 'margin-top' => '11px']);
    $css->addRule('.muted', ['color' => 'var(--muted)']);
    $css->addRule('.small', ['font-size' => '12px', 'line-height' => '1.45']);
    $css->addRule('#page-title', [
        'margin' => '0',
        'font-size' => '12px',
        'white-space' => 'nowrap',
        'overflow' => 'hidden',
        'text-overflow' => 'ellipsis',
    ]);
    $css->addRule('.status-grid', [
        'display' => 'grid',
        'grid-template-columns' => '1fr 1fr',
        'gap' => '7px',
        'margin-top' => '11px',
    ]);
    $css->addRule('.status', [
        'padding' => '9px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'Canvas',
    ]);
    $css->addRule('.status-label', [
        'display' => 'block',
        'color' => 'var(--muted)',
        'font-size' => '10px',
        'text-transform' => 'uppercase',
        'letter-spacing' => '.06em',
    ]);
    $css->addRule('.status-value', [
        'display' => 'block',
        'margin-top' => '3px',
        'font-size' => '12px',
        'font-weight' => '750',
    ]);
    $css->addRule('.good .status-value', ['color' => 'var(--good)']);
    $css->addRule('.warn .status-value', ['color' => 'var(--warn)']);
    $css->addRule('.bad .status-value', ['color' => 'var(--bad)']);
    $css->addRule('.count', [
        'min-width' => '25px',
        'padding' => '3px 7px',
        'border-radius' => '999px',
        'background' => 'color-mix(in srgb, var(--accent) 15%, Canvas)',
        'color' => 'var(--accent)',
        'text-align' => 'center',
        'font-size' => '11px',
        'font-weight' => '800',
    ]);
    $css->addRule('.count-button', [
        'border' => '1px solid color-mix(in srgb, var(--accent) 30%, transparent)',
        'cursor' => 'pointer',
    ]);
    $css->addRule('.count-button:hover, .count-button:focus-visible', [
        'background' => 'color-mix(in srgb, var(--accent) 25%, Canvas)',
    ]);
    $css->addRule('.live-indicator', [
        'padding' => '3px 7px',
        'border-radius' => '999px',
        'background' => 'color-mix(in srgb, var(--muted) 15%, Canvas)',
        'color' => 'var(--muted)',
        'font-size' => '10px',
        'font-weight' => '800',
        'text-transform' => 'uppercase',
    ]);
    $css->addRule('.live-indicator.active', [
        'background' => 'color-mix(in srgb, var(--good) 16%, Canvas)',
        'color' => 'var(--good)',
    ]);
    $css->addRule('.stats-grid .status-value', [
        'font-size' => '16px',
        'font-variant-numeric' => 'tabular-nums',
    ]);
    $css->addRule('.chat-list', [
        'display' => 'grid',
        'gap' => '6px',
        'margin-top' => '11px',
    ]);
    $css->addRule('.chat-list.empty', ['color' => 'var(--muted)', 'font-size' => '12px']);
    $css->addRule('.chat-line', [
        'margin' => '0',
        'padding' => '7px 8px',
        'border-left' => '3px solid color-mix(in srgb, var(--accent) 45%, var(--border))',
        'border-radius' => '6px',
        'background' => 'Canvas',
        'font-size' => '12px',
        'line-height' => '1.4',
        'overflow-wrap' => 'anywhere',
    ]);
    $css->addRule('.chat-author', ['font-weight' => '800']);
    $css->addRule('.player-controls', [
        'display' => 'grid',
        'grid-template-columns' => 'repeat(2, minmax(0, 1fr))',
        'gap' => '7px',
        'margin-top' => '11px',
    ]);
    $css->addRule('.player-controls button', ['width' => '100%']);
    $css->addRule('.player-time', [
        'font-size' => '13px',
        'font-weight' => '800',
        'font-variant-numeric' => 'tabular-nums',
    ]);
    $css->addRule('.audio-controls', [
        'display' => 'grid',
        'gap' => '7px',
        'margin-top' => '12px',
        'padding-top' => '11px',
        'border-top' => '1px solid var(--border)',
    ]);
    $css->addRule('.control-label, .audio-meter-row', [
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'space-between',
        'gap' => '8px',
        'font-size' => '11px',
    ]);
    $css->addRule('.control-label output, .audio-meter-row strong', [
        'font-variant-numeric' => 'tabular-nums',
    ]);
    $css->addRule('input[type="range"]', ['width' => '100%', 'accent-color' => 'var(--accent)']);
    $css->addRule('.settings-grid', ['display' => 'grid', 'gap' => '7px', 'margin-top' => '10px']);
    $css->addRule('.settings-grid label', [
        'display' => 'grid',
        'gap' => '4px',
        'color' => 'var(--muted)',
        'font-size' => '10px',
    ]);
    $css->addRule('.settings-grid label[hidden]', ['display' => 'none']);
    $css->addRule('input[type="url"], input[type="text"], input[type="password"], input[type="number"], select', [
        'width' => '100%',
        'min-width' => '0',
        'padding' => '7px 8px',
        'border' => '1px solid var(--border)',
        'border-radius' => '7px',
        'background' => 'Canvas',
        'color' => 'CanvasText',
        'font' => 'inherit',
        'font-size' => '11px',
    ]);
    $css->addRule('.top-chatters', ['display' => 'grid', 'gap' => '6px', 'margin-top' => '8px']);
    $css->addRule('.top-chatters.empty', ['color' => 'var(--muted)', 'font-size' => '12px']);
    $css->addRule('.top-chatters-actions', [
        'display' => 'flex',
        'justify-content' => 'flex-end',
        'gap' => '9px',
        'margin-top' => '7px',
    ]);
    $css->addRule('.top-chatters-actions[hidden]', ['display' => 'none']);
    $css->addRule('.top-chatter-link', [
        'padding' => '0',
        'color' => 'var(--accent)',
        'background' => 'transparent',
        'border' => '0',
        'border-radius' => '0',
        'font-weight' => '700',
    ]);
    $css->addRule('.top-chatter-link:hover', ['text-decoration' => 'underline']);
    $css->addRule('.chatter-row', [
        'display' => 'grid',
        'grid-template-columns' => 'minmax(0, 1fr) auto auto',
        'align-items' => 'center',
        'gap' => '7px',
        'padding' => '7px 8px',
        'border' => '1px solid var(--border)',
        'border-radius' => '8px',
        'background' => 'Canvas',
    ]);
    $css->addRule('.chatter-name', [
        'min-width' => '0',
        'overflow' => 'hidden',
        'text-overflow' => 'ellipsis',
        'white-space' => 'nowrap',
        'font-size' => '11px',
        'font-weight' => '800',
    ]);
    $css->addRule('.chatter-metrics', ['color' => 'var(--muted)', 'font-size' => '10px', 'white-space' => 'nowrap']);
    $css->addRule('.mute-toggle', [
        'display' => 'flex',
        'align-items' => 'center',
        'gap' => '4px',
        'color' => 'var(--muted)',
        'font-size' => '10px',
    ]);
    $css->addRule('#recognize-song', ['width' => '100%', 'margin-top' => '10px']);
    $css->addRule('.song-result', [
        'margin-top' => '9px',
        'padding' => '9px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'Canvas',
        'font-size' => '11px',
        'line-height' => '1.45',
    ]);
    $css->addRule('.song-result strong, .song-result span, .song-result a', ['display' => 'block']);
    $css->addRule('.song-result a', ['margin-top' => '4px', 'color' => 'var(--accent)', 'overflow-wrap' => 'anywhere']);
    $css->addRule('.modal-backdrop', [
        'position' => 'fixed',
        'inset' => '0',
        'z-index' => '100',
        'padding' => '14px',
        'background' => 'color-mix(in srgb, CanvasText 42%, transparent)',
        'overflow' => 'auto',
    ]);
    $css->addRule('.modal', [
        'width' => 'min(520px, 100%)',
        'max-height' => 'calc(100vh - 28px)',
        'margin' => '0 auto',
        'overflow' => 'auto',
        'background' => 'Canvas',
    ]);
    $css->addRule('.audience-list, .chat-history-list, .recommendation-list', [
        'display' => 'grid',
        'gap' => '7px',
        'margin-top' => '9px',
    ]);
    $css->addRule('.chat-history-row', [
        'padding' => '8px 9px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'var(--surface)',
        'font-size' => '11px',
        'line-height' => '1.4',
        'overflow-wrap' => 'anywhere',
    ]);
    $css->addRule('.chat-history-meta', [
        'display' => 'block',
        'margin-bottom' => '3px',
        'color' => 'var(--muted)',
        'font-size' => '10px',
    ]);
    $css->addRule('.audience-row', [
        'display' => 'grid',
        'gap' => '6px',
        'padding' => '9px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'var(--surface)',
    ]);
    $css->addRule('.audience-row-head', [
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'space-between',
        'gap' => '8px',
    ]);
    $css->addRule('.audience-row select', ['width' => 'auto', 'max-width' => '170px']);
    $css->addRule('.audience-metrics', ['color' => 'var(--muted)', 'font-size' => '10px', 'line-height' => '1.45']);
    $css->addRule('.option-row', [
        'display' => 'flex',
        'align-items' => 'flex-start',
        'gap' => '7px',
        'margin-top' => '8px',
        'color' => 'var(--muted)',
        'font-size' => '11px',
        'line-height' => '1.35',
    ]);
    $css->addRule('.option-row input', ['margin' => '1px 0 0', 'accent-color' => 'var(--accent)']);
    $css->addRule('.auto-chat-refresh', ['align-items' => 'center']);
    $css->addRule('.external-speech-trigger-row', ['align-items' => 'center']);
    $css->addRule('.external-speech-trigger-row label', ['display' => 'flex', 'align-items' => 'center', 'gap' => '7px']);
    $css->addRule('.external-speech-trigger-row input[type="text"]', [
        'width' => '48px',
        'margin-left' => '3px',
        'padding' => '3px 4px',
        'border' => '1px solid var(--border)',
        'border-radius' => '6px',
        'background' => 'Canvas',
        'color' => 'CanvasText',
        'font' => 'inherit',
        'font-size' => '11px',
    ]);
    $css->addRule('.auto-chat-refresh input[type="number"]', [
        'width' => '48px',
        'margin-left' => '3px',
        'padding' => '3px 4px',
        'border' => '1px solid var(--border)',
        'border-radius' => '6px',
        'background' => 'Canvas',
        'color' => 'CanvasText',
        'font' => 'inherit',
        'font-size' => '11px',
    ]);
    $css->addRule('.quick-recover-setting input[type="number"]', [
        'width' => '48px',
        'margin-left' => '3px',
        'padding' => '3px 4px',
        'border' => '1px solid var(--border)',
        'border-radius' => '6px',
        'background' => 'Canvas',
        'color' => 'CanvasText',
        'font' => 'inherit',
        'font-size' => '11px',
    ]);
    $css->addRule('.audio-note', ['margin' => '1px 0 0']);
    $css->addRule('.profile-info', ['display' => 'grid', 'gap' => '8px', 'margin-top' => '11px']);
    $css->addRule('.profile-heading', ['margin' => '0', 'font-size' => '14px', 'font-weight' => '800']);
    $css->addRule('.profile-handle, .profile-bio', [
        'margin' => '0',
        'color' => 'var(--muted)',
        'font-size' => '11px',
        'line-height' => '1.45',
        'white-space' => 'pre-wrap',
    ]);
    $css->addRule('.profile-stats', [
        'display' => 'grid',
        'grid-template-columns' => 'repeat(3, minmax(0, 1fr))',
        'gap' => '6px',
    ]);
    $css->addRule('.profile-stat', [
        'padding' => '7px',
        'border' => '1px solid var(--border)',
        'border-radius' => '8px',
        'background' => 'Canvas',
    ]);
    $css->addRule('.profile-stat strong, .profile-stat span', ['display' => 'block']);
    $css->addRule('.profile-stat span', [
        'margin-top' => '2px',
        'color' => 'var(--muted)',
        'font-size' => '9px',
        'text-transform' => 'uppercase',
    ]);
    $css->addRule('.summary-info', [
        'margin-top' => '10px',
        'padding-top' => '9px',
        'border-top' => '1px solid var(--border)',
        'font-size' => '11px',
        'line-height' => '1.45',
    ]);
    $css->addRule('.summary-text', ['margin' => '6px 0 0', 'white-space' => 'pre-wrap']);
    $css->addRule('.recommendation-controls', [
        'display' => 'grid',
        'grid-template-columns' => 'minmax(70px, .7fr) minmax(150px, 1.3fr)',
        'gap' => '8px',
        'margin-top' => '10px',
    ]);
    $css->addRule('.recommendation-controls label', [
        'display' => 'grid',
        'gap' => '4px',
        'color' => 'var(--muted)',
        'font-size' => '10px',
    ]);
    $css->addRule('.recommendation-list.empty', ['display' => 'block', 'color' => 'var(--muted)', 'font-size' => '12px']);
    $css->addRule('.recommendation-row', [
        'padding' => '9px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'Canvas',
    ]);
    $css->addRule('.recommendation-head', [
        'display' => 'flex',
        'align-items' => 'flex-start',
        'justify-content' => 'space-between',
        'gap' => '8px',
    ]);
    $css->addRule('.recommendation-name', [
        'min-width' => '0',
        'margin' => '0',
        'font-size' => '11px',
        'font-weight' => '800',
        'overflow-wrap' => 'anywhere',
    ]);
    $css->addRule('.recommendation-viewers', [
        'flex' => '0 0 auto',
        'color' => 'var(--muted)',
        'font-size' => '10px',
        'font-variant-numeric' => 'tabular-nums',
    ]);
    $css->addRule('.recommendation-description', [
        'margin' => '5px 0 0',
        'color' => 'var(--muted)',
        'font-size' => '10px',
        'line-height' => '1.4',
        'overflow-wrap' => 'anywhere',
    ]);
    $css->addRule('.recommendation-link', [
        'display' => 'inline-block',
        'margin-top' => '6px',
        'color' => 'var(--accent)',
        'font-size' => '11px',
        'font-weight' => '700',
    ]);
    $css->addRule('.list', [
        'display' => 'grid',
        'gap' => '8px',
        'margin-top' => '11px',
        'max-height' => '300px',
        'overflow' => 'auto',
    ]);
    $css->addRule('.list.empty', ['display' => 'block', 'color' => 'var(--muted)', 'font-size' => '12px']);
    $css->addRule('.item', [
        'padding' => '10px',
        'border' => '1px solid var(--border)',
        'border-radius' => '9px',
        'background' => 'Canvas',
    ]);
    $css->addRule('.item-head', [
        'display' => 'flex',
        'align-items' => 'center',
        'justify-content' => 'space-between',
        'gap' => '8px',
    ]);
    $css->addRule('.item-title', ['font-size' => '12px', 'font-weight' => '800']);
    $css->addRule('.item-meta, .item-url, .caption-meta', ['color' => 'var(--muted)', 'font-size' => '10px']);
    $css->addRule('.item-url', ['margin-top' => '6px', 'overflow-wrap' => 'anywhere', 'max-height' => '42px', 'overflow' => 'hidden']);
    $css->addRule('.copy', ['flex' => '0 0 auto', 'padding' => '6px 8px']);
    $css->addRule('.caption-text', ['margin' => '5px 0 0', 'white-space' => 'pre-wrap', 'font-size' => '12px', 'line-height' => '1.4']);
    $css->addRule('.inline-status, .notice', ['min-height' => '17px', 'margin' => '9px 0 0', 'color' => 'var(--muted)', 'font-size' => '11px']);
    $css->addRule('.action-status', ['line-height' => '1.4']);
    $css->addRule('.reset-note', ['margin' => '7px 0 0']);
    $css->addRule('.notice', ['margin' => '0 3px 8px', 'color' => 'var(--bad)']);

    $css->addRule('.speech-settings', ['grid-template-columns' => '1fr 1fr'], '(min-width: 430px)');
    $css->addRule('.speech-settings label:first-child', ['grid-column' => '1 / -1'], '(min-width: 430px)');

    $css->addRule('*', ['scroll-behavior' => 'auto !important'], '(prefers-reduced-motion: reduce)');

    $css->addRule('.section-title.header-controls', ['flex-wrap' => 'nowrap', 'align-items' => 'flex-start'], null, 'Header controls remain in one ordered group at the upper right.');
    $css->addRule('.header-controls > .title-actions', ['margin-inline-start' => 'auto', 'flex-wrap' => 'nowrap', 'flex-shrink' => '0']);
    $css->addRule('.header-controls > .title-actions input[type="checkbox"]', ['margin' => '0']);
    $css->addRule('.connection-status', ['display' => 'flex', 'align-items' => 'center', 'gap' => '8px']);

    return $css;
}

$outputFile = $argv[1] ?? 'sidepanel.css';
$css = buildSidepanelCss();
$css->writeToFile($outputFile);
echo "Generated CSS written to {$outputFile}\n";
