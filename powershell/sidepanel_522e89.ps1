#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "7a6d4b021e803350e04ba67bc1bb610fb80bd4a3a0aa267af566a5bad2b3127a", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "powershell"}
# sidepanel.css — portiert nach powershell
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path
)

function Add-CssRule {
    param(
        [System.Collections.Generic.List[object]]$Target,
        [string]$Selector,
        [string[]]$Declarations
    )

    [void]$Target.Add([pscustomobject]@{
        Type         = 'Rule'
        Selector     = $Selector
        Declarations = $Declarations
    })
}

function Add-CssComment {
    param(
        [System.Collections.Generic.List[object]]$Target,
        [string]$Text
    )

    [void]$Target.Add([pscustomobject]@{
        Type = 'Comment'
        Text = $Text
    })
}

function Add-CssMedia {
    param(
        [System.Collections.Generic.List[object]]$Target,
        [string]$Condition,
        [System.Collections.Generic.List[object]]$Children
    )

    [void]$Target.Add([pscustomobject]@{
        Type      = 'Media'
        Condition = $Condition
        Children  = $Children
    })
}

function Write-CssNodes {
    param(
        [System.Collections.Generic.List[object]]$Nodes,
        [int]$Level,
        [System.Collections.Generic.List[string]]$Lines
    )

    $indent = '  ' * $Level

    foreach ($node in $Nodes) {
        switch ($node.Type) {
            'Comment' {
                [void]$Lines.Add("$indent/* $($node.Text) */")
            }
            'Rule' {
                [void]$Lines.Add("$indent$($node.Selector) {")
                foreach ($declaration in $node.Declarations) {
                    [void]$Lines.Add("$indent  $declaration")
                }
                [void]$Lines.Add("$indent}")
            }
            'Media' {
                [void]$Lines.Add("$indent@media $($node.Condition) {")
                Write-CssNodes -Nodes $node.Children -Level ($Level + 1) -Lines $Lines
                [void]$Lines.Add("$indent}")
            }
        }
    }
}

$nodes = [System.Collections.Generic.List[object]]::new()

Add-CssRule $nodes ':root' @(
    'color-scheme: light dark;',
    'font-family: Inter, "Segoe UI", system-ui, sans-serif;',
    '--accent: #fe2c55;',
    '--accent-dark: #d91f46;',
    '--surface: color-mix(in srgb, Canvas 94%, CanvasText 6%);',
    '--border: color-mix(in srgb, CanvasText 18%, transparent);',
    '--muted: color-mix(in srgb, CanvasText 65%, transparent);',
    '--good: #147d45;',
    '--warn: #a65f00;',
    '--bad: #b42318;'
)
Add-CssRule $nodes '*' @('box-sizing: border-box;')
Add-CssRule $nodes 'body' @('margin: 0;', 'background: Canvas;', 'color: CanvasText;', 'min-width: 300px;')
Add-CssRule $nodes 'header' @('padding: 11px 18px;', 'background: linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas);', 'border-bottom: 1px solid var(--border);')
Add-CssRule $nodes 'h2' @('margin: 0;', 'font-size: 15px;')
Add-CssRule $nodes 'main' @('padding: 14px;', 'display: grid;', 'grid-template-columns: minmax(0, 1fr);', 'gap: 12px;')
Add-CssRule $nodes 'section' @('min-width: 0;', 'padding: 14px;', 'background: var(--surface);', 'border: 1px solid var(--border);', 'border-radius: 13px;', 'box-shadow: 0 5px 20px color-mix(in srgb, CanvasText 6%, transparent);')
Add-CssRule $nodes '.section-title, .button-row' @('display: flex;', 'align-items: center;', 'justify-content: space-between;', 'gap: 8px;')
Add-CssRule $nodes '.section-title' @('min-width: 0;', 'flex-wrap: wrap;')
Add-CssRule $nodes '.title-actions' @('display: flex;', 'min-width: 0;', 'max-width: 100%;', 'align-items: center;', 'justify-content: flex-end;', 'flex-wrap: wrap;', 'gap: 6px;')
Add-CssRule $nodes '.status-led' @('width: 11px;', 'height: 11px;', 'flex: 0 0 11px;', 'border-radius: 50%;', 'background: var(--bad);', 'box-shadow: 0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent);')
Add-CssRule $nodes '.status-led.on' @('background: var(--good);', 'box-shadow: 0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent);')
Add-CssRule $nodes '.status-led.off' @('background: var(--bad);')
Add-CssRule $nodes '.button-row' @('justify-content: flex-start;', 'flex-wrap: wrap;', 'margin-top: 10px;')
Add-CssRule $nodes 'button' @('border: 0;', 'border-radius: 9px;', 'padding: 9px 11px;', 'font: inherit;', 'font-size: 12px;', 'font-weight: 700;', 'cursor: pointer;')
Add-CssRule $nodes 'button:disabled' @('cursor: not-allowed;', 'opacity: .55;')
Add-CssRule $nodes '.compact' @('padding: 7px 9px;')
Add-CssRule $nodes '.settings-button' @('min-width: 34px;', 'font-size: 17px;', 'line-height: 1;')
Add-CssRule $nodes '.primary' @('color: white;', 'background: var(--accent);')
Add-CssRule $nodes '.primary:hover' @('background: var(--accent-dark);')
Add-CssRule $nodes '.secondary' @('color: CanvasText;', 'background: color-mix(in srgb, CanvasText 9%, Canvas);', 'border: 1px solid var(--border);')
Add-CssRule $nodes '.ghost' @('color: var(--muted);', 'background: transparent;')
Add-CssRule $nodes '.danger-outline' @('color: var(--bad);', 'border-color: color-mix(in srgb, var(--bad) 45%, transparent);')
Add-CssRule $nodes '#enable-captions' @('width: 100%;', 'margin-top: 11px;')
Add-CssRule $nodes '.muted' @('color: var(--muted);')
Add-CssRule $nodes '.small' @('font-size: 12px;', 'line-height: 1.45;')
Add-CssRule $nodes '#page-title' @('margin: 0;', 'font-size: 12px;', 'white-space: nowrap;', 'overflow: hidden;', 'text-overflow: ellipsis;')
Add-CssRule $nodes '.status-grid' @('display: grid;', 'grid-template-columns: 1fr 1fr;', 'gap: 7px;', 'margin-top: 11px;')
Add-CssRule $nodes '.status' @('padding: 9px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: Canvas;')
Add-CssRule $nodes '.status-label' @('display: block;', 'color: var(--muted);', 'font-size: 10px;', 'text-transform: uppercase;', 'letter-spacing: .06em;')
Add-CssRule $nodes '.status-value' @('display: block;', 'margin-top: 3px;', 'font-size: 12px;', 'font-weight: 750;')
Add-CssRule $nodes '.good .status-value' @('color: var(--good);')
Add-CssRule $nodes '.warn .status-value' @('color: var(--warn);')
Add-CssRule $nodes '.bad .status-value' @('color: var(--bad);')
Add-CssRule $nodes '.count' @('min-width: 25px;', 'padding: 3px 7px;', 'border-radius: 999px;', 'background: color-mix(in srgb, var(--accent) 15%, Canvas);', 'color: var(--accent);', 'text-align: center;', 'font-size: 11px;', 'font-weight: 800;')
Add-CssRule $nodes '.count-button' @('border: 1px solid color-mix(in srgb, var(--accent) 30%, transparent);', 'cursor: pointer;')
Add-CssRule $nodes '.count-button:hover, .count-button:focus-visible' @('background: color-mix(in srgb, var(--accent) 25%, Canvas);')
Add-CssRule $nodes '.live-indicator' @('padding: 3px 7px;', 'border-radius: 999px;', 'background: color-mix(in srgb, var(--muted) 15%, Canvas);', 'color: var(--muted);', 'font-size: 10px;', 'font-weight: 800;', 'text-transform: uppercase;')
Add-CssRule $nodes '.live-indicator.active' @('background: color-mix(in srgb, var(--good) 16%, Canvas);', 'color: var(--good);')
Add-CssRule $nodes '.stats-grid .status-value' @('font-size: 16px;', 'font-variant-numeric: tabular-nums;')
Add-CssRule $nodes '.chat-list' @('display: grid;', 'gap: 6px;', 'margin-top: 11px;')
Add-CssRule $nodes '.chat-list.empty' @('color: var(--muted);', 'font-size: 12px;')
Add-CssRule $nodes '.chat-line' @('margin: 0;', 'padding: 7px 8px;', 'border-left: 3px solid color-mix(in srgb, var(--accent) 45%, var(--border));', 'border-radius: 6px;', 'background: Canvas;', 'font-size: 12px;', 'line-height: 1.4;', 'overflow-wrap: anywhere;')
Add-CssRule $nodes '.chat-author' @('font-weight: 800;')
Add-CssRule $nodes '.player-controls' @('display: grid;', 'grid-template-columns: repeat(2, minmax(0, 1fr));', 'gap: 7px;', 'margin-top: 11px;')
Add-CssRule $nodes '.player-controls button' @('width: 100%;')
Add-CssRule $nodes '.player-time' @('font-size: 13px;', 'font-weight: 800;', 'font-variant-numeric: tabular-nums;')
Add-CssRule $nodes '.audio-controls' @('display: grid;', 'gap: 7px;', 'margin-top: 12px;', 'padding-top: 11px;', 'border-top: 1px solid var(--border);')
Add-CssRule $nodes '.control-label, .audio-meter-row' @('display: flex;', 'align-items: center;', 'justify-content: space-between;', 'gap: 8px;', 'font-size: 11px;')
Add-CssRule $nodes '.control-label output, .audio-meter-row strong' @('font-variant-numeric: tabular-nums;')
Add-CssRule $nodes 'input[type="range"]' @('width: 100%;', 'accent-color: var(--accent);')
Add-CssRule $nodes '.settings-grid' @('display: grid;', 'gap: 7px;', 'margin-top: 10px;')
Add-CssRule $nodes '.settings-grid label' @('display: grid;', 'gap: 4px;', 'color: var(--muted);', 'font-size: 10px;')
Add-CssRule $nodes '.settings-grid label[hidden]' @('display: none;')
Add-CssRule $nodes 'input[type="url"], input[type="text"], input[type="password"], input[type="number"], select' @('width: 100%;', 'min-width: 0;', 'padding: 7px 8px;', 'border: 1px solid var(--border);', 'border-radius: 7px;', 'background: Canvas;', 'color: CanvasText;', 'font: inherit;', 'font-size: 11px;')
Add-CssRule $nodes '.top-chatters' @('display: grid;', 'gap: 6px;', 'margin-top: 8px;')
Add-CssRule $nodes '.top-chatters.empty' @('color: var(--muted);', 'font-size: 12px;')
Add-CssRule $nodes '.top-chatters-actions' @('display: flex;', 'justify-content: flex-end;', 'gap: 9px;', 'margin-top: 7px;')
Add-CssRule $nodes '.top-chatters-actions[hidden]' @('display: none;')
Add-CssRule $nodes '.top-chatter-link' @('padding: 0;', 'color: var(--accent);', 'background: transparent;', 'border: 0;', 'border-radius: 0;', 'font-weight: 700;')
Add-CssRule $nodes '.top-chatter-link:hover' @('text-decoration: underline;')
Add-CssRule $nodes '.chatter-row' @('display: grid;', 'grid-template-columns: minmax(0, 1fr) auto auto;', 'align-items: center;', 'gap: 7px;', 'padding: 7px 8px;', 'border: 1px solid var(--border);', 'border-radius: 8px;', 'background: Canvas;')
Add-CssRule $nodes '.chatter-name' @('min-width: 0;', 'overflow: hidden;', 'text-overflow: ellipsis;', 'white-space: nowrap;', 'font-size: 11px;', 'font-weight: 800;')
Add-CssRule $nodes '.chatter-metrics' @('color: var(--muted);', 'font-size: 10px;', 'white-space: nowrap;')
Add-CssRule $nodes '.mute-toggle' @('display: flex;', 'align-items: center;', 'gap: 4px;', 'color: var(--muted);', 'font-size: 10px;')
Add-CssRule $nodes '#recognize-song' @('width: 100%;', 'margin-top: 10px;')
Add-CssRule $nodes '.song-result' @('margin-top: 9px;', 'padding: 9px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: Canvas;', 'font-size: 11px;', 'line-height: 1.45;')
Add-CssRule $nodes '.song-result strong, .song-result span, .song-result a' @('display: block;')
Add-CssRule $nodes '.song-result a' @('margin-top: 4px;', 'color: var(--accent);', 'overflow-wrap: anywhere;')
Add-CssRule $nodes '.modal-backdrop' @('position: fixed;', 'inset: 0;', 'z-index: 100;', 'padding: 14px;', 'background: color-mix(in srgb, CanvasText 42%, transparent);', 'overflow: auto;')
Add-CssRule $nodes '.modal' @('width: min(520px, 100%);', 'max-height: calc(100vh - 28px);', 'margin: 0 auto;', 'overflow: auto;', 'background: Canvas;')
Add-CssRule $nodes '.audience-list, .chat-history-list, .recommendation-list' @('display: grid;', 'gap: 7px;', 'margin-top: 9px;')
Add-CssRule $nodes '.chat-history-row' @('padding: 8px 9px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: var(--surface);', 'font-size: 11px;', 'line-height: 1.4;', 'overflow-wrap: anywhere;')
Add-CssRule $nodes '.chat-history-meta' @('display: block;', 'margin-bottom: 3px;', 'color: var(--muted);', 'font-size: 10px;')
Add-CssRule $nodes '.audience-row' @('display: grid;', 'gap: 6px;', 'padding: 9px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: var(--surface);')
Add-CssRule $nodes '.audience-row-head' @('display: flex;', 'align-items: center;', 'justify-content: space-between;', 'gap: 8px;')
Add-CssRule $nodes '.audience-row select' @('width: auto;', 'max-width: 170px;')
Add-CssRule $nodes '.audience-metrics' @('color: var(--muted);', 'font-size: 10px;', 'line-height: 1.45;')
Add-CssRule $nodes '.option-row' @('display: flex;', 'align-items: flex-start;', 'gap: 7px;', 'margin-top: 8px;', 'color: var(--muted);', 'font-size: 11px;', 'line-height: 1.35;')
Add-CssRule $nodes '.option-row input' @('margin: 1px 0 0;', 'accent-color: var(--accent);')
Add-CssRule $nodes '.auto-chat-refresh' @('align-items: center;')
Add-CssRule $nodes '.external-speech-trigger-row' @('align-items: center;')
Add-CssRule $nodes '.external-speech-trigger-row label' @('display: flex;', 'align-items: center;', 'gap: 7px;')
Add-CssRule $nodes '.external-speech-trigger-row input[type="text"]' @('width: 48px;', 'margin-left: 3px;', 'padding: 3px 4px;', 'border: 1px solid var(--border);', 'border-radius: 6px;', 'background: Canvas;', 'color: CanvasText;', 'font: inherit;', 'font-size: 11px;')
Add-CssRule $nodes '.auto-chat-refresh input[type="number"]' @('width: 48px;', 'margin-left: 3px;', 'padding: 3px 4px;', 'border: 1px solid var(--border);', 'border-radius: 6px;', 'background: Canvas;', 'color: CanvasText;', 'font: inherit;', 'font-size: 11px;')
Add-CssRule $nodes '.quick-recover-setting input[type="number"]' @('width: 48px;', 'margin-left: 3px;', 'padding: 3px 4px;', 'border: 1px solid var(--border);', 'border-radius: 6px;', 'background: Canvas;', 'color: CanvasText;', 'font: inherit;', 'font-size: 11px;')
Add-CssRule $nodes '.audio-note' @('margin: 1px 0 0;')
Add-CssRule $nodes '.profile-info' @('display: grid;', 'gap: 8px;', 'margin-top: 11px;')
Add-CssRule $nodes '.profile-heading' @('margin: 0;', 'font-size: 14px;', 'font-weight: 800;')
Add-CssRule $nodes '.profile-handle, .profile-bio' @('margin: 0;', 'color: var(--muted);', 'font-size: 11px;', 'line-height: 1.45;', 'white-space: pre-wrap;')
Add-CssRule $nodes '.profile-stats' @('display: grid;', 'grid-template-columns: repeat(3, minmax(0, 1fr));', 'gap: 6px;')
Add-CssRule $nodes '.profile-stat' @('padding: 7px;', 'border: 1px solid var(--border);', 'border-radius: 8px;', 'background: Canvas;')
Add-CssRule $nodes '.profile-stat strong, .profile-stat span' @('display: block;')
Add-CssRule $nodes '.profile-stat span' @('margin-top: 2px;', 'color: var(--muted);', 'font-size: 9px;', 'text-transform: uppercase;')
Add-CssRule $nodes '.summary-info' @('margin-top: 10px;', 'padding-top: 9px;', 'border-top: 1px solid var(--border);', 'font-size: 11px;', 'line-height: 1.45;')
Add-CssRule $nodes '.summary-text' @('margin: 6px 0 0;', 'white-space: pre-wrap;')
Add-CssRule $nodes '.recommendation-controls' @('display: grid;', 'grid-template-columns: minmax(70px, .7fr) minmax(150px, 1.3fr);', 'gap: 8px;', 'margin-top: 10px;')
Add-CssRule $nodes '.recommendation-controls label' @('display: grid;', 'gap: 4px;', 'color: var(--muted);', 'font-size: 10px;')
Add-CssRule $nodes '.recommendation-list.empty' @('display: block;', 'color: var(--muted);', 'font-size: 12px;')
Add-CssRule $nodes '.recommendation-row' @('padding: 9px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: Canvas;')
Add-CssRule $nodes '.recommendation-head' @('display: flex;', 'align-items: flex-start;', 'justify-content: space-between;', 'gap: 8px;')
Add-CssRule $nodes '.recommendation-name' @('min-width: 0;', 'margin: 0;', 'font-size: 11px;', 'font-weight: 800;', 'overflow-wrap: anywhere;')
Add-CssRule $nodes '.recommendation-viewers' @('flex: 0 0 auto;', 'color: var(--muted);', 'font-size: 10px;', 'font-variant-numeric: tabular-nums;')
Add-CssRule $nodes '.recommendation-description' @('margin: 5px 0 0;', 'color: var(--muted);', 'font-size: 10px;', 'line-height: 1.4;', 'overflow-wrap: anywhere;')
Add-CssRule $nodes '.recommendation-link' @('display: inline-block;', 'margin-top: 6px;', 'color: var(--accent);', 'font-size: 11px;', 'font-weight: 700;')
Add-CssRule $nodes '.list' @('display: grid;', 'gap: 8px;', 'margin-top: 11px;', 'max-height: 300px;', 'overflow: auto;')
Add-CssRule $nodes '.list.empty' @('display: block;', 'color: var(--muted);', 'font-size: 12px;')
Add-CssRule $nodes '.item' @('padding: 10px;', 'border: 1px solid var(--border);', 'border-radius: 9px;', 'background: Canvas;')
Add-CssRule $nodes '.item-head' @('display: flex;', 'align-items: center;', 'justify-content: space-between;', 'gap: 8px;')
Add-CssRule $nodes '.item-title' @('font-size: 12px;', 'font-weight: 800;')
Add-CssRule $nodes '.item-meta, .item-url, .caption-meta' @('color: var(--muted);', 'font-size: 10px;')
Add-CssRule $nodes '.item-url' @('margin-top: 6px;', 'overflow-wrap: anywhere;', 'max-height: 42px;', 'overflow: hidden;')
Add-CssRule $nodes '.copy' @('flex: 0 0 auto;', 'padding: 6px 8px;')
Add-CssRule $nodes '.caption-text' @('margin: 5px 0 0;', 'white-space: pre-wrap;', 'font-size: 12px;', 'line-height: 1.4;')
Add-CssRule $nodes '.inline-status, .notice' @('min-height: 17px;', 'margin: 9px 0 0;', 'color: var(--muted);', 'font-size: 11px;')
Add-CssRule $nodes '.action-status' @('line-height: 1.4;')
Add-CssRule $nodes '.reset-note' @('margin: 7px 0 0;')
Add-CssRule $nodes '.notice' @('margin: 0 3px 8px;', 'color: var(--bad);')

$wideScreenRules = [System.Collections.Generic.List[object]]::new()
Add-CssRule $wideScreenRules '.speech-settings' @('grid-template-columns: 1fr 1fr;')
Add-CssRule $wideScreenRules '.speech-settings label:first-child' @('grid-column: 1 / -1;')
Add-CssMedia $nodes '(min-width: 430px)' $wideScreenRules

$reducedMotionRules = [System.Collections.Generic.List[object]]::new()
Add-CssRule $reducedMotionRules '*' @('scroll-behavior: auto !important;')
Add-CssMedia $nodes '(prefers-reduced-motion: reduce)' $reducedMotionRules

Add-CssComment $nodes 'Header controls remain in one ordered group at the upper right.'
Add-CssRule $nodes '.section-title.header-controls' @('flex-wrap: nowrap;', 'align-items: flex-start;')
Add-CssRule $nodes '.header-controls > .title-actions' @('margin-inline-start: auto;', 'flex-wrap: nowrap;', 'flex-shrink: 0;')
Add-CssRule $nodes '.header-controls > .title-actions input[type="checkbox"]' @('margin: 0;')
Add-CssRule $nodes '.connection-status' @('display: flex;', 'align-items: center;', 'gap: 8px;')

$lines = [System.Collections.Generic.List[string]]::new()
Write-CssNodes -Nodes $nodes -Level 0 -Lines $lines
$content = [string]::Join("`n", $lines) + "`n"
Set-Content -LiteralPath $Path -Value $content -Encoding utf8NoBOM -NoNewline
