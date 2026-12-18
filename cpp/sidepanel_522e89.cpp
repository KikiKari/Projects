// abstraction-provenance: {"artifact_sha256": "4bec6464b0712924a74a15d7539f318980e1b0216bf80d6e3f2c6fdcb6dc55fd", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "cpp"}
// sidepanel.css — portiert nach cpp
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <sstream>

void writeCSS(std::ostream& out) {
    out << ":root {\n";
    out << "  color-scheme: light dark;\n";
    out << "  font-family: Inter, \"Segoe UI\", system-ui, sans-serif;\n";
    out << "  --accent: #fe2c55;\n";
    out << "  --accent-dark: #d91f46;\n";
    out << "  --surface: color-mix(in srgb, Canvas 94%, CanvasText 6%);\n";
    out << "  --border: color-mix(in srgb, CanvasText 18%, transparent);\n";
    out << "  --muted: color-mix(in srgb, CanvasText 65%, transparent);\n";
    out << "  --good: #147d45;\n";
    out << "  --warn: #a65f00;\n";
    out << "  --bad: #b42318;\n";
    out << "}\n\n";

    out << "* { box-sizing: border-box; }\n";
    out << "body { margin: 0; background: Canvas; color: CanvasText; min-width: 300px; }\n";
    out << "header { padding: 11px 18px; background: linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas); border-bottom: 1px solid var(--border); }\n";
    out << "h2 { margin: 0; font-size: 15px; }\n";
    out << "main { padding: 14px; display: grid; grid-template-columns: minmax(0, 1fr); gap: 12px; }\n";
    out << "section { min-width: 0; padding: 14px; background: var(--surface); border: 1px solid var(--border); border-radius: 13px; box-shadow: 0 5px 20px color-mix(in srgb, CanvasText 6%, transparent); }\n";
    out << ".section-title, .button-row { display: flex; align-items: center; justify-content: space-between; gap: 8px; }\n";
    out << ".section-title { min-width: 0; flex-wrap: wrap; }\n";
    out << ".title-actions { display: flex; min-width: 0; max-width: 100%; align-items: center; justify-content: flex-end; flex-wrap: wrap; gap: 6px; }\n";
    out << ".status-led { width: 11px; height: 11px; flex: 0 0 11px; border-radius: 50%; background: var(--bad); box-shadow: 0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent); }\n";
    out << ".status-led.on { background: var(--good); box-shadow: 0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent); }\n";
    out << ".status-led.off { background: var(--bad); }\n";
    out << ".button-row { justify-content: flex-start; flex-wrap: wrap; margin-top: 10px; }\n";
    out << "button { border: 0; border-radius: 9px; padding: 9px 11px; font: inherit; font-size: 12px; font-weight: 700; cursor: pointer; }\n";
    out << "button:disabled { cursor: not-allowed; opacity: .55; }\n";
    out << ".compact { padding: 7px 9px; }\n";
    out << ".settings-button { min-width: 34px; font-size: 17px; line-height: 1; }\n";
    out << ".primary { color: white; background: var(--accent); }\n";
    out << ".primary:hover { background: var(--accent-dark); }\n";
    out << ".secondary { color: CanvasText; background: color-mix(in srgb, CanvasText 9%, Canvas); border: 1px solid var(--border); }\n";
    out << ".ghost { color: var(--muted); background: transparent; }\n";
    out << ".danger-outline { color: var(--bad); border-color: color-mix(in srgb, var(--bad) 45%, transparent); }\n";
    out << "#enable-captions { width: 100%; margin-top: 11px; }\n";
    out << ".muted { color: var(--muted); }\n";
    out << ".small { font-size: 12px; line-height: 1.45; }\n";
    out << "#page-title { margin: 0; font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }\n";
    out << ".status-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 7px; margin-top: 11px; }\n";
    out << ".status { padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }\n";
    out << ".status-label { display: block; color: var(--muted); font-size: 10px; text-transform: uppercase; letter-spacing: .06em; }\n";
    out << ".status-value { display: block; margin-top: 3px; font-size: 12px; font-weight: 750; }\n";
    out << ".good .status-value { color: var(--good); }\n";
    out << ".warn .status-value { color: var(--warn); }\n";
    out << ".bad .status-value { color: var(--bad); }\n";
    out << ".count { min-width: 25px; padding: 3px 7px; border-radius: 999px; background: color-mix(in srgb, var(--accent) 15%, Canvas); color: var(--accent); text-align: center; font-size: 11px; font-weight: 800; }\n";
    out << ".count-button { border: 1px solid color-mix(in srgb, var(--accent) 30%, transparent); cursor: pointer; }\n";
    out << ".count-button:hover, .count-button:focus-visible { background: color-mix(in srgb, var(--accent) 25%, Canvas); }\n";
    out << ".live-indicator { padding: 3px 7px; border-radius: 999px; background: color-mix(in srgb, var(--muted) 15%, Canvas); color: var(--muted); font-size: 10px; font-weight: 800; text-transform: uppercase; }\n";
    out << ".live-indicator.active { background: color-mix(in srgb, var(--good) 16%, Canvas); color: var(--good); }\n";
    out << ".stats-grid .status-value { font-size: 16px; font-variant-numeric: tabular-nums; }\n";
    out << ".chat-list { display: grid; gap: 6px; margin-top: 11px; }\n";
    out << ".chat-list.empty { color: var(--muted); font-size: 12px; }\n";
    out << ".chat-line { margin: 0; padding: 7px 8px; border-left: 3px solid color-mix(in srgb, var(--accent) 45%, var(--border)); border-radius: 6px; background: Canvas; font-size: 12px; line-height: 1.4; overflow-wrap: anywhere; }\n";
    out << ".chat-author { font-weight: 800; }\n";
    out << ".player-controls { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 7px; margin-top: 11px; }\n";
    out << ".player-controls button { width: 100%; }\n";
    out << ".player-time { font-size: 13px; font-weight: 800; font-variant-numeric: tabular-nums; }\n";
    out << ".audio-controls { display: grid; gap: 7px; margin-top: 12px; padding-top: 11px; border-top: 1px solid var(--border); }\n";
    out << ".control-label, .audio-meter-row { display: flex; align-items: center; justify-content: space-between; gap: 8px; font-size: 11px; }\n";
    out << ".control-label output, .audio-meter-row strong { font-variant-numeric: tabular-nums; }\n";
    out << "input[type=\"range\"] { width: 100%; accent-color: var(--accent); }\n";
    out << ".settings-grid { display: grid; gap: 7px; margin-top: 10px; }\n";
    out << ".settings-grid label { display: grid; gap: 4px; color: var(--muted); font-size: 10px; }\n";
    out << ".settings-grid label[hidden] { display: none; }\n";
    out << "input[type=\"url\"], input[type=\"text\"], input[type=\"password\"], input[type=\"number\"], select { width: 100%; min-width: 0; padding: 7px 8px; border: 1px solid var(--border); border-radius: 7px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }\n";
    out << ".top-chatters { display: grid; gap: 6px; margin-top: 8px; }\n";
    out << ".top-chatters.empty { color: var(--muted); font-size: 12px; }\n";
    out << ".top-chatters-actions { display: flex; justify-content: flex-end; gap: 9px; margin-top: 7px; }\n";
    out << ".top-chatters-actions[hidden] { display: none; }\n";
    out << ".top-chatter-link { padding: 0; color: var(--accent); background: transparent; border: 0; border-radius: 0; font-weight: 700; }\n";
    out << ".top-chatter-link:hover { text-decoration: underline; }\n";
    out << ".chatter-row { display: grid; grid-template-columns: minmax(0, 1fr) auto auto; align-items: center; gap: 7px; padding: 7px 8px; border: 1px solid var(--border); border-radius: 8px; background: Canvas; }\n";
    out << ".chatter-name { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 11px; font-weight: 800; }\n";
    out << ".chatter-metrics { color: var(--muted); font-size: 10px; white-space: nowrap; }\n";
    out << ".mute-toggle { display: flex; align-items: center; gap: 4px; color: var(--muted); font-size: 10px; }\n";
    out << "#recognize-song { width: 100%; margin-top: 10px; }\n";
    out << ".song-result { margin-top: 9px; padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; font-size: 11px; line-height: 1.45; }\n";
    out << ".song-result strong, .song-result span, .song-result a { display: block; }\n";
    out << ".song-result a { margin-top: 4px; color: var(--accent); overflow-wrap: anywhere; }\n";
    out << ".modal-backdrop { position: fixed; inset: 0; z-index: 100; padding: 14px; background: color-mix(in srgb, CanvasText 42%, transparent); overflow: auto; }\n";
    out << ".modal { width: min(520px, 100%); max-height: calc(100vh - 28px); margin: 0 auto; overflow: auto; background: Canvas; }\n";
    out << ".audience-list, .chat-history-list, .recommendation-list { display: grid; gap: 7px; margin-top: 9px; }\n";
    out << ".chat-history-row { padding: 8px 9px; border: 1px solid var(--border); border-radius: 9px; background: var(--surface); font-size: 11px; line-height: 1.4; overflow-wrap: anywhere; }\n";
    out << ".chat-history-meta { display: block; margin-bottom: 3px; color: var(--muted); font-size: 10px; }\n";
    out << ".audience-row { display: grid; gap: 6px; padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: var(--surface); }\n";
    out << ".audience-row-head { display: flex; align-items: center; justify-content: space-between; gap: 8px; }\n";
    out << ".audience-row select { width: auto; max-width: 170px; }\n";
    out << ".audience-metrics { color: var(--muted); font-size: 10px; line-height: 1.45; }\n";
    out << ".option-row { display: flex; align-items: flex-start; gap: 7px; margin-top: 8px; color: var(--muted); font-size: 11px; line-height: 1.35; }\n";
    out << ".option-row input { margin: 1px 0 0; accent-color: var(--accent); }\n";
    out << ".auto-chat-refresh { align-items: center; }\n";
    out << ".external-speech-trigger-row { align-items: center; }\n";
    out << ".external-speech-trigger-row label { display: flex; align-items: center; gap: 7px; }\n";
    out << ".external-speech-trigger-row input[type=\"text\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }\n";
    out << ".auto-chat-refresh input[type=\"number\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }\n";
    out << ".quick-recover-setting input[type=\"number\"] { width: 48px; margin-left: 3px; padding: 3px 4px; border: 1px solid var(--border); border-radius: 6px; background: Canvas; color: CanvasText; font: inherit; font-size: 11px; }\n";
    out << ".audio-note { margin: 1px 0 0; }\n";
    out << ".profile-info { display: grid; gap: 8px; margin-top: 11px; }\n";
    out << ".profile-heading { margin: 0; font-size: 14px; font-weight: 800; }\n";
    out << ".profile-handle, .profile-bio { margin: 0; color: var(--muted); font-size: 11px; line-height: 1.45; white-space: pre-wrap; }\n";
    out << ".profile-stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 6px; }\n";
    out << ".profile-stat { padding: 7px; border: 1px solid var(--border); border-radius: 8px; background: Canvas; }\n";
    out << ".profile-stat strong, .profile-stat span { display: block; }\n";
    out << ".profile-stat span { margin-top: 2px; color: var(--muted); font-size: 9px; text-transform: uppercase; }\n";
    out << ".summary-info { margin-top: 10px; padding-top: 9px; border-top: 1px solid var(--border); font-size: 11px; line-height: 1.45; }\n";
    out << ".summary-text { margin: 6px 0 0; white-space: pre-wrap; }\n";
    out << ".recommendation-controls { display: grid; grid-template-columns: minmax(70px, .7fr) minmax(150px, 1.3fr); gap: 8px; margin-top: 10px; }\n";
    out << ".recommendation-controls label { display: grid; gap: 4px; color: var(--muted); font-size: 10px; }\n";
    out << ".recommendation-list.empty { display: block; color: var(--muted); font-size: 12px; }\n";
    out << ".recommendation-row { padding: 9px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }\n";
    out << ".recommendation-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 8px; }\n";
    out << ".recommendation-name { min-width: 0; margin: 0; font-size: 11px; font-weight: 800; overflow-wrap: anywhere; }\n";
    out << ".recommendation-viewers { flex: 0 0 auto; color: var(--muted); font-size: 10px; font-variant-numeric: tabular-nums; }\n";
    out << ".recommendation-description { margin: 5px 0 0; color: var(--muted); font-size: 10px; line-height: 1.4; overflow-wrap: anywhere; }\n";
    out << ".recommendation-link { display: inline-block; margin-top: 6px; color: var(--accent); font-size: 11px; font-weight: 700; }\n";
    out << ".list { display: grid; gap: 8px; margin-top: 11px; max-height: 300px; overflow: auto; }\n";
    out << ".list.empty { display: block; color: var(--muted); font-size: 12px; }\n";
    out << ".item { padding: 10px; border: 1px solid var(--border); border-radius: 9px; background: Canvas; }\n";
    out << ".item-head { display: flex; align-items: center; justify-content: space-between; gap: 8px; }\n";
    out << ".item-title { font-size: 12px; font-weight: 800; }\n";
    out << ".item-meta, .item-url, .caption-meta { color: var(--muted); font-size: 10px; }\n";
    out << ".item-url { margin-top: 6px; overflow-wrap: anywhere; max-height: 42px; overflow: hidden; }\n";
    out << ".copy { flex: 0 0 auto; padding: 6px 8px; }\n";
    out << ".caption-text { margin: 5px 0 0; white-space: pre-wrap; font-size: 12px; line-height: 1.4; }\n";
    out << ".inline-status, .notice { min-height: 17px; margin: 9px 0 0; color: var(--muted); font-size: 11px; }\n";
    out << ".action-status { line-height: 1.4; }\n";
    out << ".reset-note { margin: 7px 0 0; }\n";
    out << ".notice { margin: 0 3px 8px; color: var(--bad); }\n";
    out << "@media (min-width: 430px) { .speech-settings { grid-template-columns: 1fr 1fr; } .speech-settings label:first-child { grid-column: 1 / -1; } }\n";
    out << "@media (prefers-reduced-motion: reduce) { * { scroll-behavior: auto !important; } }\n\n";

    out << "/* Header controls remain in one ordered group at the upper right. */\n";
    out << ".section-title.header-controls { flex-wrap: nowrap; align-items: flex-start; }\n";
    out << ".header-controls > .title-actions { margin-inline-start: auto; flex-wrap: nowrap; flex-shrink: 0; }\n";
    out << ".header-controls > .title-actions input[type=\"checkbox\"] { margin: 0; }\n";
    out << ".connection-status { display: flex; align-items: center; gap: 8px; }\n";
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output_file>" << std::endl;
        return 1;
    }

    std::ofstream out(argv[1]);
    if (!out.is_open()) {
        std::cerr << "Error: Cannot open file '" << argv[1] << "' for writing." << std::endl;
        return 2;
    }

    writeCSS(out);
    out.close();

    return 0;
}
