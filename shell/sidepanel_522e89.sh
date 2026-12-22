#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "e3c98c6b3a29e3391095504da651ed44d34341c58e3558727c17b655a7001eab", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "shell"}
# sidepanel.css — portiert nach shell
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# sidepanel.css generator
# Usage: ./generate_sidepanel_css.sh <output-file>

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <output-file>" >&2
    exit 1
fi

OUTPUT_FILE="$1"

# Color palette variables
ACCENT="#fe2c55"
ACCENT_DARK="#d91f46"
GOOD="#147d45"
WARN="#a65f00"
BAD="#b42318"

# Helper function to write a line
write() {
    printf '%s\n' "$1"
}

# Helper function to write a block with indentation
write_block() {
    local indent="$1"
    shift
    for line in "$@"; do
        write "${indent}${line}"
    done
}

# Start building CSS
{
    # :root block
    write ":root {"
    write_block "  " \
        "color-scheme: light dark;" \
        "font-family: Inter, \"Segoe UI\", system-ui, sans-serif;" \
        "--accent: ${ACCENT};" \
        "--accent-dark: ${ACCENT_DARK};" \
        "--surface: color-mix(in srgb, Canvas 94%, CanvasText 6%);" \
        "--border: color-mix(in srgb, CanvasText 18%, transparent);" \
        "--muted: color-mix(in srgb, CanvasText 65%, transparent);" \
        "--good: ${GOOD};" \
        "--warn: ${WARN};" \
        "--bad: ${BAD};"
    write "}"
    write ""

    # Universal box-sizing
    write "* { box-sizing: border-box; }"
    write ""

    # body
    write "body { margin: 0; background: Canvas; color: CanvasText; min-width: 300px; }"
    write ""

    # header
    write "header { padding: 11px 18px; background: linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas); border-bottom: 1px solid var(--border); }"
    write ""

    # h2
    write "h2 { margin: 0; font-size: 15px; }"
    write ""

    # main
    write "main { padding: 14px; display: grid; grid-template-columns: minmax(0, 1fr); gap: 12px; }"
    write ""

    # section
    write "section { min-width: 0; padding: 14px; background: var(--surface); border: 1px solid var(--border); border-radius: 13px; box-shadow: 0 5px 20px color-mix(in srgb, CanvasText 6%, transparent); }"
    write ""

    # .section-title, .button-row
    write ".section-title, .button-row { display: flex; align-items: center; justify-content: space-between; gap: 8px; }"
    write ""

    # .section-title
    write ".section-title { min-width: 0; flex-wrap: wrap; }"
    write ""

    # .title-actions
    write ".title-actions { display: flex; min-width: 0; max-width: 100%; align-items: center; justify-content: flex-end; flex-wrap: wrap; gap: 6px; }"
    write ""

    # .status-led
    write ".status-led { width: 11px; height: 11px; flex: 0 0 11px; border-radius: 50%; background: var(--bad); box-shadow: 0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent); }"
    write ""

    # .status-led.on
    write ".status-led.on { background: var(--good); box-shadow: 0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent); }"
    write ""

    # .status-led.off
    write ".status-led.off { background: var(--bad); }"
    write ""

    # .button-row
    write ".button-row { justify-content: flex-start; flex-wrap: wrap; margin-top: 10px; }"
    write ""

    # button base
    write "button { border: 0; border-radius: 9px; padding: 9px 11px; font: inherit; font-size: 12px; font-weight: 700; cursor: pointer; }"
    write ""

    # button:disabled
    write "button:disabled { cursor: not-allowed; opacity: .55; }"
    write ""

    # .compact
    write ".compact { padding: 7px 9px; }"
    write ""

    # .settings-button
    write ".settings-button { min-width: 34px; font-size: 17px; line-height: 1; }"
    write ""

    # .primary
    write ".primary { color: white; background: var(--accent); }"
    write ""

    # .primary:hover
    write ".primary:hover { background: var(--accent-dark); }"
    write ""

    # .secondary
    write ".secondary { color: CanvasText; background: color-mix(in srgb, CanvasText 9%, Canvas); border: 1px solid var(--border); }"
    write ""

    # .ghost
    write ".ghost { color: var(--muted); background: transparent; }"
    write ""

    # .danger-outline
    write ".danger-outline { color: var(--bad); border-color: color-mix(in srgb, var(--bad) 45%, transparent); }"
    write ""

    # #enable-captions
    write "#enable-captions { width: 100%; margin-top: 11px; }"
    write ""

    # .muted
    write ".muted { color: var(--muted); }"
    write ""

    # .small
    write ".small { font-size: 12px; line-height: 1.45; }"
    write ""

    # #page-title
    write "#page-title { margin: 0; font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }"
    write ""

    # .status-grid
    write ".status-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 7px; margin-top: 11px; }"
    write ""

    # .status
    write ".status { padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }"
    write ""

    # .status-label
    write ".status-label { display: block; color: var(--muted); font-size: 10px; text-transform: uppercase; letter-spacing: .06em; }"
    write ""

    # .status-value
    write ".status-value { display: block; margin-top: 3px; font-size: 12px; font-weight: 750; }"
    write ""

    # .good .status-value
    write ".good .status-value { color: var(--good); }"
    write ""

    # .warn .status-value
    write ".warn .status-value { color: var(--warn); }"
    write ""

    # .bad .status-value
    write ".bad .status-value { color: var(--bad); }"
    write ""

    # .count
    write ".count { min-width: 25px; padding: 3px 7px; border-radius: 999px; background: color-mix(in srgb, var(--accent) 15%, Canvas); color: var(--accent); text-align: center; font-size: 11px; font-weight: 800; }"
    write ""

    # .count-button
    write ".count-button { border: 1px solid color-mix(in srgb, var(--accent) 30%, transparent); cursor: pointer; }"
    write ""

    # .count-button:hover, .count-button:focus-visible
    write ".count-button:hover, .count-button:focus-visible { background: color-mix(in srgb, var(--accent) 25%, Canvas); }"
    write ""

    # .live-indicator
    write ".live-indicator { padding: 3px 7px; border-radius: 999px; background: color-mix(in srgb, var(--muted) 15%, Canvas); color: var(--muted); font-size: 10px; font-weight: 800; text-transform: uppercase; }"
    write ""

    # .live-indicator.active
    write ".live-indicator.active { background: color-mix(in srgb, var(--good) 16%, Canvas); color: var(--good); }"
    write ""

    # .stats-grid .status-value
    write ".stats-grid .status-value { font-size: 16px; font-variant-numeric: tabular-nums; }"
    write ""

    # .chat-list
    write ".chat-list { display: grid; gap: 6px; margin-top: 11px; }"
    write ""

    # .chat-list.empty
    write ".chat-list.empty { color: var(--muted); font-size: 12px; }"
    write ""

    # .chat-line
    write ".chat-line { margin: 0; padding: 7px 8px; border-left: 3px solid color-mix(in srgb, var(--accent) 45%, var(--border)); border-radius: 6px; background: Canvas; font-size: 12px; line-height: 1.4; overflow-wrap: anywhere; }"
    write ""

    # .chat-author
    write ".chat-author { font-weight: 800; }"
    write ""

    # .player-controls
    write ".player-controls { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 7px; margin-top: 11px; }"
    write ""

    # .player-controls button
    write ".player-controls button { width: 100%; }"
    write ""

    # .player-time
    write ".player-time { font-size: 13px; font-weight: 800; font-variant-numeric: tabular-nums; }"
    write ""

    # .audio-controls
    write ".audio-controls { display: grid; gap: 7px; margin-top: 12px; padding-top: 11px; border-top: 1px solid var(--border); }"
    write ""

    # .control-label, .audio-meter-row
    write ".control-label, .audio-meter-row { display: flex; align-items: center; justify-content: space-between; gap: 8px; font-size: 11px; }"
    write ""

    # .control-label output, .audio-meter-row strong
    write ".control-label output, .audio-meter-row strong { font-variant-numeric: tabular-nums; }"
    write ""

    # input[type="range"]
    write "input[type=\"range\"] { width: 100%; accent-color: var(--accent); }"
    write ""

    # .settings-grid
    write ".settings-grid { display: grid; gap: 7px; margin-top: 10px; }"
    write ""

    # .settings-grid label
    write ".settings-grid label { display: grid; gap: 4px; color: var(--muted); font-size: 10px; }"
    write ""

    # .settings-grid label[hidden]
    write ".settings-grid label[hidden] { display: none; }"
    write ""

    # input[type="url"], input[type="text"], input[type="password"], input[type="number"], select
    write "input[type=\"url\"], input[type=\"text\"], input[type=\"password\"], input[type=\"number\"], select { width: 100%; min-width: 0; padding: 7px 8px; border: 1px solid var(--border); border-radius: 7px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }"
    write ""

    # .top-chatters
    write ".top-chatters { display: grid; gap: 6px; margin-top: 8px; }"
    write ""

    # .top-chatters.empty
    write ".top-chatters.empty { color: var(--muted); font-size: 12px; }"
    write ""

    # .top-chatters-actions
    write ".top-chatters-actions { display: flex; justify-content: flex-end; gap: 9px; margin-top: 7px; }"
    write ""

    # .top-chatters-actions[hidden]
    write ".top-chatters-actions[hidden] { display: none; }"
    write ""

    # .top-chatter-link
    write ".top-chatter-link { padding: 0; color: var(--accent); background: transparent; border: 0; border-radius: 0; font-weight: 700; }"
    write ""

    # .top-chatter-link:hover
    write ".top-chatter-link:hover { text-decoration: underline; }"
    write ""

    # .chatter-row
    write ".chatter-row { display: grid; grid-template-columns: minmax(0, 1fr) auto auto; align-items: center; gap: 7px; padding: 7px 8px; border: 1px solid var(--border); border-radius: 8px; background: Canvas; }"
    write ""

    # .chatter-name
    write ".chatter-name { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 11px; font-weight: 800; }"
    write ""

    # .chatter-metrics
    write ".chatter-metrics { color: var(--muted); font-size: 10px; white-space: nowrap; }"
    write ""

    # .mute-toggle
    write ".mute-toggle { display: flex; align-items: center; gap: 4px; color: var(--muted); font-size: 10px; }"
    write ""

    # #recognize-song
    write "#recognize-song { width: 100%; margin-top: 10px; }"
    write ""

    # .song-result
    write ".song-result { margin-top: 9px; padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; font-size: 11px; line-height: 1.45; }"
    write ""

    # .song-result strong, .song-result span, .song-result a
    write ".song-result strong, .song-result span, .song-result a { display: block; }"
    write ""

    # .song-result a
    write ".song-result a { margin-top: 4px; color: var(--accent); overflow-wrap: anywhere; }"
    write ""

    # .modal-backdrop
    write ".modal-backdrop { position: fixed; inset: 0; z-index: 100; padding: 14px; background: color-mix(in srgb, CanvasText 42%, transparent); overflow: auto; }"
    write ""

    # .modal
    write ".modal { width: min(520px, 100%); max-height: calc(100vh - 28px); margin: 0 auto; overflow: auto; background: Canvas; }"
    write ""

    # .audience-list, .chat-history-list, .recommendation-list
    write ".audience-list, .chat-history-list, .recommendation-list { display: grid; gap: 7px; margin-top: 9px; }"
    write ""

    # .chat-history-row
    write ".chat-history-row { padding: 8px 9px; border: 1px solid var(--border); border-radius: 9px; background: var(--surface); font-size: 11px; line-height: 1.4; overflow-wrap: anywhere; }"
    write ""

    # .chat-history-meta
    write ".chat-history-meta { display: block; margin-bottom: 3px; color: var(--muted); font-size: 10px; }"
    write ""

    # .audience-row
    write ".audience-row { display: grid; gap: 6px; padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: var(--surface); }"
    write ""

    # .audience-row-head
    write ".audience-row-head { display: flex; align-items: center; justify-content: space-between; gap: 8px; }"
    write ""

    # .audience-row select
    write ".audience-row select { width: auto; max-width: 170px; }"
    write ""

    # .audience-metrics
    write ".audience-metrics { color: var(--muted); font-size: 10px; line-height: 1.45; }"
    write ""

    # .option-row
    write ".option-row { display: flex; align-items: flex-start; gap: 7px; margin-top: 8px; color: var(--muted); font-size: 11px; line-height: 1.35; }"
    write ""

    # .option-row input
    write ".option-row input { margin: 1px 0 0; accent-color: var(--accent); }"
    write ""

    # .auto-chat-refresh
    write ".auto-chat-refresh { align-items: center; }"
    write ""

    # .external-speech-trigger-row
    write ".external-speech-trigger-row { align-items: center; }"
    write ""

    # .external-speech-trigger-row label
    write ".external-speech-trigger-row label { display: flex; align-items: center; gap: 7px; }"
    write ""

    # .external-speech-trigger-row input[type="text"]
    write ".external-speech-trigger-row input[type=\"text\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }"
    write ""

    # .auto-chat-refresh input[type="number"]
    write ".auto-chat-refresh input[type=\"number\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }"
    write ""

    # .quick-recover-setting input[type="number"]
    write ".quick-recover-setting input[type=\"number\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }"
    write ""

    # .audio-note
    write ".audio-note { margin: 1px 0 0; }"
    write ""

    # .profile-info
    write ".profile-info { display: grid; gap: 8px; margin-top: 11px; }"
    write ""

    # .profile-heading
    write ".profile-heading { margin: 0; font-size: 14px; font-weight: 800; }"
    write ""

    # .profile-handle, .profile-bio
    write ".profile-handle, .profile-bio { margin: 0; color: var(--muted); font-size: 11px; line-height: 1.45; white-space: pre-wrap; }"
    write ""

    # .profile-stats
    write ".profile-stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 6px; }"
    write ""

    # .profile-stat
    write ".profile-stat { padding: 7px; border: 1px solid var(--border); border-radius: 8px; background: Canvas; }"
    write ""

    # .profile-stat strong, .profile-stat span
    write ".profile-stat strong, .profile-stat span { display: block; }"
    write ""

    # .profile-stat span
    write ".profile-stat span { margin-top: 2px; color: var(--muted); font-size: 9px; text-transform: uppercase; }"
    write ""

    # .summary-info
    write ".summary-info { margin-top: 10px; padding-top: 9px; border-top: 1px solid var(--border); font-size: 11px; line-height: 1.45; }"
    write ""

    # .summary-text
    write ".summary-text { margin: 6px 0 0; white-space: pre-wrap; }"
    write ""

    # .recommendation-controls
    write ".recommendation-controls { display: grid; grid-template-columns: minmax(70px, .7fr) minmax(150px, 1.3fr); gap: 8px; margin-top: 10px; }"
    write ""

    # .recommendation-controls label
    write ".recommendation-controls label { display: grid; gap: 4px; color: var(--muted); font-size: 10px; }"
    write ""

    # .recommendation-list.empty
    write ".recommendation-list.empty { display: block; color: var(--muted); font-size: 12px; }"
    write ""

    # .recommendation-row
    write ".recommendation-row { padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }"
    write ""

    # .recommendation-head
    write ".recommendation-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 8px; }"
    write ""

    # .recommendation-name
    write ".recommendation-name { min-width: 0; margin: 0; font-size: 11px; font-weight: 800; overflow-wrap: anywhere; }"
    write ""

    # .recommendation-viewers
    write ".recommendation-viewers { flex: 0 0 auto; color: var(--muted); font-size: 10px; font-variant-numeric: tabular-nums; }"
    write ""

    # .recommendation-description
    write ".recommendation-description { margin: 5px 0 0; color: var(--muted); font-size: 10px; line-height: 1.4; overflow-wrap: anywhere; }"
    write ""

    # .recommendation-link
    write ".recommendation-link { display: inline-block; margin-top: 6px; color: var(--accent); font-size: 11px; font-weight: 700; }"
    write ""

    # .list
    write ".list { display: grid; gap: 8px; margin-top: 11px; max-height: 300px; overflow: auto; }"
    write ""

    # .list.empty
    write ".list.empty { display: block; color: var(--muted); font-size: 12px; }"
    write ""

    # .item
    write ".item { padding: 10px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }"
    write ""

    # .item-head
    write ".item-head { display: flex; align-items: center; justify-content: space-between; gap: 8px; }"
    write ""

    # .item-title
    write ".item-title { font-size: 12px; font-weight: 800; }"
    write ""

    # .item-meta, .item-url, .caption-meta
    write ".item-meta, .item-url, .caption-meta { color: var(--muted); font-size: 10px; }"
    write ""

    # .item-url
    write ".item-url { margin-top: 6px; overflow-wrap: anywhere; max-height: 42px; overflow: hidden; }"
    write ""

    # .copy
    write ".copy { flex: 0 0 auto; padding: 6px 8px; }"
    write ""

    # .caption-text
    write ".caption-text { margin: 5px 0 0; white-space: pre-wrap; font-size: 12px; line-height: 1.4; }"
    write ""

    # .inline-status, .notice
    write ".inline-status, .notice { min-height: 17px; margin: 9px 0 0; color: var(--muted); font-size: 11px; }"
    write ""

    # .action-status
    write ".action-status { line-height: 1.4; }"
    write ""

    # .reset-note
    write ".reset-note { margin: 7px 0 0; }"
    write ""

    # .notice
    write ".notice { margin: 0 3px 8px; color: var(--bad); }"
    write ""

    # Media queries
    write "@media (min-width: 430px) { .speech-settings { grid-template-columns: 1fr 1fr; } .speech-settings label:first-child { grid-column: 1 / -1; } }"
    write ""

    write "@media (prefers-reduced-motion: reduce) { * { scroll-behavior: auto !important; } }"
    write ""

    # Comment
    write "/* Header controls remain in one ordered group at the upper right. */"
    write ""

    # .section-title.header-controls
    write ".section-title.header-controls { flex-wrap: nowrap; align-items: flex-start; }"
    write ""

    # .header-controls > .title-actions
    write ".header-controls > .title-actions { margin-inline-start: auto; flex-wrap: nowrap; flex-shrink: 0; }"
    write ""

    # .header-controls > .title-actions input[type="checkbox"]
    write ".header-controls > .title-actions input[type=\"checkbox\"] { margin: 0; }"
    write ""

    # .connection-status
    write ".connection-status { display: flex; align-items: center; gap: 8px; }"

} > "$OUTPUT_FILE"
