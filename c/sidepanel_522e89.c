// abstraction-provenance: {"artifact_sha256": "5979d1149bcccd38d20ba7949fbe19d353ce16140e152c153ba26b737f18e018", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "c"}
// sidepanel.css — portiert nach c
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Hilfsfunktion zum Schreiben von CSS-Regeln
static void write_css_rule(FILE *fp, const char *selector, const char *properties) {
    fprintf(fp, "%s {\n%s}\n", selector, properties);
}

// Hilfsfunktion zum Schreiben von CSS-Variablen
static void write_css_variables(FILE *fp) {
    fprintf(fp, ":root {\n");
    fprintf(fp, "  color-scheme: light dark;\n");
    fprintf(fp, "  font-family: Inter, \"Segoe UI\", system-ui, sans-serif;\n");
    fprintf(fp, "  --accent: #fe2c55;\n");
    fprintf(fp, "  --accent-dark: #d91f46;\n");
    fprintf(fp, "  --surface: color-mix(in srgb, Canvas 94%%, CanvasText 6%%);\n");
    fprintf(fp, "  --border: color-mix(in srgb, CanvasText 18%%, transparent);\n");
    fprintf(fp, "  --muted: color-mix(in srgb, CanvasText 65%%, transparent);\n");
    fprintf(fp, "  --good: #147d45;\n");
    fprintf(fp, "  --warn: #a65f00;\n");
    fprintf(fp, "  --bad: #b42318;\n");
    fprintf(fp, "}\n\n");
}

// Hilfsfunktion zum Schreiben von Media Queries
static void write_media_query(FILE *fp, const char *condition, const char *rules) {
    fprintf(fp, "@media %s {\n%s}\n", condition, rules);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <output.css>\n", argv[0]);
        return 1;
    }

    FILE *fp = fopen(argv[1], "w");
    if (!fp) {
        perror("Fehler beim Öffnen der Datei");
        return 1;
    }

    // CSS-Variablen
    write_css_variables(fp);

    // Basisregeln
    write_css_rule(fp, "*", "  box-sizing: border-box;\n");
    write_css_rule(fp, "body", "  margin: 0;\n  background: Canvas;\n  color: CanvasText;\n  min-width: 300px;\n");
    write_css_rule(fp, "header", "  padding: 11px 18px;\n  background: linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%%, Canvas), Canvas);\n  border-bottom: 1px solid var(--border);\n");
    write_css_rule(fp, "h2", "  margin: 0;\n  font-size: 15px;\n");
    write_css_rule(fp, "main", "  padding: 14px;\n  display: grid;\n  grid-template-columns: minmax(0, 1fr);\n  gap: 12px;\n");

    // Section
    write_css_rule(fp, "section", "  min-width: 0;\n  padding: 14px;\n  background: var(--surface);\n  border: 1px solid var(--border);\n  border-radius: 13px;\n  box-shadow: 0 5px 20px color-mix(in srgb, CanvasText 6%%, transparent);\n");

    // Flexbox-Klassen
    write_css_rule(fp, ".section-title, .button-row", "  display: flex;\n  align-items: center;\n  justify-content: space-between;\n  gap: 8px;\n");
    write_css_rule(fp, ".section-title", "  min-width: 0;\n  flex-wrap: wrap;\n");
    write_css_rule(fp, ".title-actions", "  display: flex;\n  min-width: 0;\n  max-width: 100%%;\n  align-items: center;\n  justify-content: flex-end;\n  flex-wrap: wrap;\n  gap: 6px;\n");

    // Status-LED
    write_css_rule(fp, ".status-led", "  width: 11px;\n  height: 11px;\n  flex: 0 0 11px;\n  border-radius: 50%%;\n  background: var(--bad);\n  box-shadow: 0 0 0 3px color-mix(in srgb, var(--bad) 15%%, transparent);\n");
    write_css_rule(fp, ".status-led.on", "  background: var(--good);\n  box-shadow: 0 0 0 3px color-mix(in srgb, var(--good) 17%%, transparent);\n");
    write_css_rule(fp, ".status-led.off", "  background: var(--bad);\n");

    // Button-Reihen
    write_css_rule(fp, ".button-row", "  justify-content: flex-start;\n  flex-wrap: wrap;\n  margin-top: 10px;\n");

    // Buttons
    write_css_rule(fp, "button", "  border: 0;\n  border-radius: 9px;\n  padding: 9px 11px;\n  font: inherit;\n  font-size: 12px;\n  font-weight: 700;\n  cursor: pointer;\n");
    write_css_rule(fp, "button:disabled", "  cursor: not-allowed;\n  opacity: .55;\n");
    write_css_rule(fp, ".compact", "  padding: 7px 9px;\n");
    write_css_rule(fp, ".settings-button", "  min-width: 34px;\n  font-size: 17px;\n  line-height: 1;\n");
    write_css_rule(fp, ".primary", "  color: white;\n  background: var(--accent);\n");
    write_css_rule(fp, ".primary:hover", "  background: var(--accent-dark);\n");
    write_css_rule(fp, ".secondary", "  color: CanvasText;\n  background: color-mix(in srgb, CanvasText 9%%, Canvas);\n  border: 1px solid var(--border);\n");
    write_css_rule(fp, ".ghost", "  color: var(--muted);\n  background: transparent;\n");
    write_css_rule(fp, ".danger-outline", "  color: var(--bad);\n  border-color: color-mix(in srgb, var(--bad) 45%%, transparent);\n");

    // Enable-Captions
    write_css_rule(fp, "#enable-captions", "  width: 100%%;\n  margin-top: 11px;\n");

    // Weitere Klassen
    write_css_rule(fp, ".muted", "  color: var(--muted);\n");
    write_css_rule(fp, ".small", "  font-size: 12px;\n  line-height: 1.45;\n");
    write_css_rule(fp, "#page-title", "  margin: 0;\n  font-size: 12px;\n  white-space: nowrap;\n  overflow: hidden;\n  text-overflow: ellipsis;\n");

    // Status-Grid
    write_css_rule(fp, ".status-grid", "  display: grid;\n  grid-template-columns: 1fr 1fr;\n  gap: 7px;\n  margin-top: 11px;\n");
    write_css_rule(fp, ".status", "  padding: 9px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: Canvas;\n");
    write_css_rule(fp, ".status-label", "  display: block;\n  color: var(--muted);\n  font-size: 10px;\n  text-transform: uppercase;\n  letter-spacing: .06em;\n");
    write_css_rule(fp, ".status-value", "  display: block;\n  margin-top: 3px;\n  font-size: 12px;\n  font-weight: 750;\n");
    write_css_rule(fp, ".good .status-value", "  color: var(--good);\n");
    write_css_rule(fp, ".warn .status-value", "  color: var(--warn);\n");
    write_css_rule(fp, ".bad .status-value", "  color: var(--bad);\n");

    // Count
    write_css_rule(fp, ".count", "  min-width: 25px;\n  padding: 3px 7px;\n  border-radius: 999px;\n  background: color-mix(in srgb, var(--accent) 15%%, Canvas);\n  color: var(--accent);\n  text-align: center;\n  font-size: 11px;\n  font-weight: 800;\n");
    write_css_rule(fp, ".count-button", "  border: 1px solid color-mix(in srgb, var(--accent) 30%%, transparent);\n  cursor: pointer;\n");
    write_css_rule(fp, ".count-button:hover, .count-button:focus-visible", "  background: color-mix(in srgb, var(--accent) 25%%, Canvas);\n");

    // Live-Indicator
    write_css_rule(fp, ".live-indicator", "  padding: 3px 7px;\n  border-radius: 999px;\n  background: color-mix(in srgb, var(--muted) 15%%, Canvas);\n  color: var(--muted);\n  font-size: 10px;\n  font-weight: 800;\n  text-transform: uppercase;\n");
    write_css_rule(fp, ".live-indicator.active", "  background: color-mix(in srgb, var(--good) 16%%, Canvas);\n  color: var(--good);\n");

    // Stats-Grid
    write_css_rule(fp, ".stats-grid .status-value", "  font-size: 16px;\n  font-variant-numeric: tabular-nums;\n");

    // Chat-List
    write_css_rule(fp, ".chat-list", "  display: grid;\n  gap: 6px;\n  margin-top: 11px;\n");
    write_css_rule(fp, ".chat-list.empty", "  color: var(--muted);\n  font-size: 12px;\n");
    write_css_rule(fp, ".chat-line", "  margin: 0;\n  padding: 7px 8px;\n  border-left: 3px solid color-mix(in srgb, var(--accent) 45%%, var(--border));\n  border-radius: 6px;\n  background: Canvas;\n  font-size: 12px;\n  line-height: 1.4;\n  overflow-wrap: anywhere;\n");
    write_css_rule(fp, ".chat-author", "  font-weight: 800;\n");

    // Player-Controls
    write_css_rule(fp, ".player-controls", "  display: grid;\n  grid-template-columns: repeat(2, minmax(0, 1fr));\n  gap: 7px;\n  margin-top: 11px;\n");
    write_css_rule(fp, ".player-controls button", "  width: 100%%;\n");
    write_css_rule(fp, ".player-time", "  font-size: 13px;\n  font-weight: 800;\n  font-variant-numeric: tabular-nums;\n");

    // Audio-Controls
    write_css_rule(fp, ".audio-controls", "  display: grid;\n  gap: 7px;\n  margin-top: 12px;\n  padding-top: 11px;\n  border-top: 1px solid var(--border);\n");
    write_css_rule(fp, ".control-label, .audio-meter-row", "  display: flex;\n  align-items: center;\n  justify-content: space-between;\n  gap: 8px;\n  font-size: 11px;\n");
    write_css_rule(fp, ".control-label output, .audio-meter-row strong", "  font-variant-numeric: tabular-nums;\n");
    write_css_rule(fp, "input[type=\"range\"]", "  width: 100%%;\n  accent-color: var(--accent);\n");

    // Settings-Grid
    write_css_rule(fp, ".settings-grid", "  display: grid;\n  gap: 7px;\n  margin-top: 10px;\n");
    write_css_rule(fp, ".settings-grid label", "  display: grid;\n  gap: 4px;\n  color: var(--muted);\n  font-size: 10px;\n");
    write_css_rule(fp, ".settings-grid label[hidden]", "  display: none;\n");

    // Formularelemente
    write_css_rule(fp, "input[type=\"url\"], input[type=\"text\"], input[type=\"password\"], input[type=\"number\"], select", "  width: 100%%;\n  min-width: 0;\n  padding: 7px 8px;\n  border: 1px solid var(--border);\n  border-radius: 7px;\n  background: Canvas;\n  color: CanvasText;\n  font: inherit;\n  font-size: 11px;\n");

    // Top-Chatters
    write_css_rule(fp, ".top-chatters", "  display: grid;\n  gap: 6px;\n  margin-top: 8px;\n");
    write_css_rule(fp, ".top-chatters.empty", "  color: var(--muted);\n  font-size: 12px;\n");
    write_css_rule(fp, ".top-chatters-actions", "  display: flex;\n  justify-content: flex-end;\n  gap: 9px;\n  margin-top: 7px;\n");
    write_css_rule(fp, ".top-chatters-actions[hidden]", "  display: none;\n");
    write_css_rule(fp, ".top-chatter-link", "  padding: 0;\n  color: var(--accent);\n  background: transparent;\n  border: 0;\n  border-radius: 0;\n  font-weight: 700;\n");
    write_css_rule(fp, ".top-chatter-link:hover", "  text-decoration: underline;\n");
    write_css_rule(fp, ".chatter-row", "  display: grid;\n  grid-template-columns: minmax(0, 1fr) auto auto;\n  align-items: center;\n  gap: 7px;\n  padding: 7px 8px;\n  border: 1px solid var(--border);\n  border-radius: 8px;\n  background: Canvas;\n");
    write_css_rule(fp, ".chatter-name", "  min-width: 0;\n  overflow: hidden;\n  text-overflow: ellipsis;\n  white-space: nowrap;\n  font-size: 11px;\n  font-weight: 800;\n");
    write_css_rule(fp, ".chatter-metrics", "  color: var(--muted);\n  font-size: 10px;\n  white-space: nowrap;\n");
    write_css_rule(fp, ".mute-toggle", "  display: flex;\n  align-items: center;\n  gap: 4px;\n  color: var(--muted);\n  font-size: 10px;\n");

    // Song-Erkennung
    write_css_rule(fp, "#recognize-song", "  width: 100%%;\n  margin-top: 10px;\n");
    write_css_rule(fp, ".song-result", "  margin-top: 9px;\n  padding: 9px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: Canvas;\n  font-size: 11px;\n  line-height: 1.45;\n");
    write_css_rule(fp, ".song-result strong, .song-result span, .song-result a", "  display: block;\n");
    write_css_rule(fp, ".song-result a", "  margin-top: 4px;\n  color: var(--accent);\n  overflow-wrap: anywhere;\n");

    // Modal
    write_css_rule(fp, ".modal-backdrop", "  position: fixed;\n  inset: 0;\n  z-index: 100;\n  padding: 14px;\n  background: color-mix(in srgb, CanvasText 42%%, transparent);\n  overflow: auto;\n");
    write_css_rule(fp, ".modal", "  width: min(520px, 100%%);\n  max-height: calc(100vh - 28px);\n  margin: 0 auto;\n  overflow: auto;\n  background: Canvas;\n");

    // Listen
    write_css_rule(fp, ".audience-list, .chat-history-list, .recommendation-list", "  display: grid;\n  gap: 7px;\n  margin-top: 9px;\n");
    write_css_rule(fp, ".chat-history-row", "  padding: 8px 9px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: var(--surface);\n  font-size: 11px;\n  line-height: 1.4;\n  overflow-wrap: anywhere;\n");
    write_css_rule(fp, ".chat-history-meta", "  display: block;\n  margin-bottom: 3px;\n  color: var(--muted);\n  font-size: 10px;\n");
    write_css_rule(fp, ".audience-row", "  display: grid;\n  gap: 6px;\n  padding: 9px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: var(--surface);\n");
    write_css_rule(fp, ".audience-row-head", "  display: flex;\n  align-items: center;\n  justify-content: space-between;\n  gap: 8px;\n");
    write_css_rule(fp, ".audience-row select", "  width: auto;\n  max-width: 170px;\n");
    write_css_rule(fp, ".audience-metrics", "  color: var(--muted);\n  font-size: 10px;\n  line-height: 1.45;\n");

    // Optionen
    write_css_rule(fp, ".option-row", "  display: flex;\n  align-items: flex-start;\n  gap: 7px;\n  margin-top: 8px;\n  color: var(--muted);\n  font-size: 11px;\n  line-height: 1.35;\n");
    write_css_rule(fp, ".option-row input", "  margin: 1px 0 0;\n  accent-color: var(--accent);\n");
    write_css_rule(fp, ".auto-chat-refresh", "  align-items: center;\n");
    write_css_rule(fp, ".external-speech-trigger-row", "  align-items: center;\n");
    write_css_rule(fp, ".external-speech-trigger-row label", "  display: flex;\n  align-items: center;\n  gap: 7px;\n");
    write_css_rule(fp, ".external-speech-trigger-row input[type=\"text\"]", "  width: 48px;\n  margin-left: 3px;\n  padding: 3px 4px;\n  border: 1px solid var(--border);\n  border-radius: 6px;\n  background: Canvas;\n  color: CanvasText;\n  font: inherit;\n  font-size: 11px;\n");
    write_css_rule(fp, ".auto-chat-refresh input[type=\"number\"]", "  width: 48px;\n  margin-left: 3px;\n  padding: 3px 4px;\n  border: 1px solid var(--border);\n  border-radius: 6px;\n  background: Canvas;\n  color: CanvasText;\n  font: inherit;\n  font-size: 11px;\n");
    write_css_rule(fp, ".quick-recover-setting input[type=\"number\"]", "  width: 48px;\n  margin-left: 3px;\n  padding: 3px 4px;\n  border: 1px solid var(--border);\n  border-radius: 6px;\n  background: Canvas;\n  color: CanvasText;\n  font: inherit;\n  font-size: 11px;\n");
    write_css_rule(fp, ".audio-note", "  margin: 1px 0 0;\n");

    // Profil-Info
    write_css_rule(fp, ".profile-info", "  display: grid;\n  gap: 8px;\n  margin-top: 11px;\n");
    write_css_rule(fp, ".profile-heading", "  margin: 0;\n  font-size: 14px;\n  font-weight: 800;\n");
    write_css_rule(fp, ".profile-handle, .profile-bio", "  margin: 0;\n  color: var(--muted);\n  font-size: 11px;\n  line-height: 1.45;\n  white-space: pre-wrap;\n");
    write_css_rule(fp, ".profile-stats", "  display: grid;\n  grid-template-columns: repeat(3, minmax(0, 1fr));\n  gap: 6px;\n");
    write_css_rule(fp, ".profile-stat", "  padding: 7px;\n  border: 1px solid var(--border);\n  border-radius: 8px;\n  background: Canvas;\n");
    write_css_rule(fp, ".profile-stat strong, .profile-stat span", "  display: block;\n");
    write_css_rule(fp, ".profile-stat span", "  margin-top: 2px;\n  color: var(--muted);\n  font-size: 9px;\n  text-transform: uppercase;\n");

    // Zusammenfassung
    write_css_rule(fp, ".summary-info", "  margin-top: 10px;\n  padding-top: 9px;\n  border-top: 1px solid var(--border);\n  font-size: 11px;\n  line-height: 1.45;\n");
    write_css_rule(fp, ".summary-text", "  margin: 6px 0 0;\n  white-space: pre-wrap;\n");

    // Empfehlungen
    write_css_rule(fp, ".recommendation-controls", "  display: grid;\n  grid-template-columns: minmax(70px, .7fr) minmax(150px, 1.3fr);\n  gap: 8px;\n  margin-top: 10px;\n");
    write_css_rule(fp, ".recommendation-controls label", "  display: grid;\n  gap: 4px;\n  color: var(--muted);\n  font-size: 10px;\n");
    write_css_rule(fp, ".recommendation-list.empty", "  display: block;\n  color: var(--muted);\n  font-size: 12px;\n");
    write_css_rule(fp, ".recommendation-row", "  padding: 9px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: Canvas;\n");
    write_css_rule(fp, ".recommendation-head", "  display: flex;\n  align-items: flex-start;\n  justify-content: space-between;\n  gap: 8px;\n");
    write_css_rule(fp, ".recommendation-name", "  min-width: 0;\n  margin: 0;\n  font-size: 11px;\n  font-weight: 800;\n  overflow-wrap: anywhere;\n");
    write_css_rule(fp, ".recommendation-viewers", "  flex: 0 0 auto;\n  color: var(--muted);\n  font-size: 10px;\n  font-variant-numeric: tabular-nums;\n");
    write_css_rule(fp, ".recommendation-description", "  margin: 5px 0 0;\n  color: var(--muted);\n  font-size: 10px;\n  line-height: 1.4;\n  overflow-wrap: anywhere;\n");
    write_css_rule(fp, ".recommendation-link", "  display: inline-block;\n  margin-top: 6px;\n  color: var(--accent);\n  font-size: 11px;\n  font-weight: 700;\n");

    // Listen
    write_css_rule(fp, ".list", "  display: grid;\n  gap: 8px;\n  margin-top: 11px;\n  max-height: 300px;\n  overflow: auto;\n");
    write_css_rule(fp, ".list.empty", "  display: block;\n  color: var(--muted);\n  font-size: 12px;\n");
    write_css_rule(fp, ".item", "  padding: 10px;\n  border: 1px solid var(--border);\n  border-radius: 9px;\n  background: Canvas;\n");
    write_css_rule(fp, ".item-head", "  display: flex;\n  align-items: center;\n  justify-content: space-between;\n  gap: 8px;\n");
    write_css_rule(fp, ".item-title", "  font-size: 12px;\n  font-weight: 800;\n");
    write_css_rule(fp, ".item-meta, .item-url, .caption-meta", "  color: var(--muted);\n  font-size: 10px;\n");
    write_css_rule(fp, ".item-url", "  margin-top: 6px;\n  overflow-wrap: anywhere;\n  max-height: 42px;\n  overflow: hidden;\n");
    write_css_rule(fp, ".copy", "  flex: 0 0 auto;\n  padding: 6px 8px;\n");
    write_css_rule(fp, ".caption-text", "  margin: 5px 0 0;\n  white-space: pre-wrap;\n  font-size: 12px;\n  line-height: 1.4;\n");
    write_css_rule(fp, ".inline-status, .notice", "  min-height: 17px;\n  margin: 9px 0 0;\n  color: var(--muted);\n  font-size: 11px;\n");
    write_css_rule(fp, ".action-status", "  line-height: 1.4;\n");
    write_css_rule(fp, ".reset-note", "  margin: 7px 0 0;\n");
    write_css_rule(fp, ".notice", "  margin: 0 3px 8px;\n  color: var(--bad);\n");

    // Media Queries
    write_media_query(fp, "(min-width: 430px)", "  .speech-settings { grid-template-columns: 1fr 1fr; }\n  .speech-settings label:first-child { grid-column: 1 / -1; }\n");

    write_media_query(fp, "(prefers-reduced-motion: reduce)", "  * { scroll-behavior: auto !important; }\n");

    // Header-Controls
    write_css_rule(fp, ".section-title.header-controls", "  flex-wrap: nowrap;\n  align-items: flex-start;\n");
    write_css_rule(fp, ".header-controls > .title-actions", "  margin-inline-start: auto;\n  flex-wrap: nowrap;\n  flex-shrink: 0;\n");
    write_css_rule(fp, ".header-controls > .title-actions input[type=\"checkbox\"]", "  margin: 0;\n");
    write_css_rule(fp, ".connection-status", "  display: flex;\n  align-items: center;\n  gap: 8px;\n");

    fclose(fp);
    return 0;
}
