// abstraction-provenance: {"artifact_sha256": "977e91a262d59cd113ed370e67230c6b8fb9617603167a3be3aad74f2c0c236d", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "java"}
// sidepanel.css — portiert nach java
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.OutputStream;
import java.io.PrintWriter;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;

public final class SidepanelCssGenerator {

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            System.err.println("Usage: java SidepanelCssGenerator <output-file>");
            System.exit(1);
        }
        Path output = Path.of(args[0]);
        try (OutputStream os = Files.newOutputStream(output);
             PrintWriter pw = new PrintWriter(os)) {
            new StylesheetBuilder().build().write(pw);
        }
    }

    /* ---------- CSS object model ---------- */

    interface CssNode {
        void write(PrintWriter pw, int indent);
    }

    static final class Stylesheet implements CssNode {
        private final List<CssNode> nodes = new ArrayList<>();

        void add(CssNode node) { nodes.add(node); }

        @Override
        public void write(PrintWriter pw, int indent) {
            for (CssNode n : nodes) {
                n.write(pw, indent);
                pw.println();
            }
        }
    }

    static final class Rule implements CssNode {
        private final String selector;
        private final Map<String, String> declarations = new LinkedHashMap<>();

        Rule(String selector) { this.selector = selector; }

        Rule decl(String prop, String value) {
            declarations.put(prop, value);
            return this;
        }

        @Override
        public void write(PrintWriter pw, int indent) {
            String ind = "  ".repeat(indent);
            pw.print(ind);
            pw.print(selector);
            pw.println(" {");
            for (Map.Entry<String, String> e : declarations.entrySet()) {
                pw.print(ind);
                pw.print("  ");
                pw.print(e.getKey());
                pw.print(": ");
                pw.print(e.getValue());
                pw.println(";");
            }
            pw.print(ind);
            pw.print("}");
        }
    }

    static final class MediaQuery implements CssNode {
        private final String condition;
        private final List<Rule> rules = new ArrayList<>();

        MediaQuery(String condition) { this.condition = condition; }

        MediaQuery add(Rule r) { rules.add(r); return this; }

        @Override
        public void write(PrintWriter pw, int indent) {
            String ind = "  ".repeat(indent);
            pw.print(ind);
            pw.print("@media ");
            pw.print(condition);
            pw.println(" {");
            for (Rule r : rules) {
                r.write(pw, indent + 1);
                pw.println();
            }
            pw.print(ind);
            pw.print("}");
        }
    }

    static final class Comment implements CssNode {
        private final String text;
        Comment(String text) { this.text = text; }
        @Override public void write(PrintWriter pw, int indent) {
            String ind = "  ".repeat(indent);
            pw.print(ind);
            pw.print("/* ");
            pw.print(text);
            pw.print(" */");
        }
    }

    /* ---------- Builder ---------- */

    static final class StylesheetBuilder {
        Stylesheet build() {
            Stylesheet ss = new Stylesheet();

            // :root variables
            ss.add(root());

            // Base rules
            ss.add(rule("*").decl("box-sizing", "border-box"));
            ss.add(rule("body")
                .decl("margin", "0")
                .decl("background", "Canvas")
                .decl("color", "CanvasText")
                .decl("min-width", "300px"));
            ss.add(rule("header")
                .decl("padding", "11px 18px")
                .decl("background", "linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)")
                .decl("border-bottom", "1px solid var(--border)"));
            ss.add(rule("h2").decl("margin", "0").decl("font-size", "15px"));
            ss.add(rule("main")
                .decl("padding", "14px")
                .decl("display", "grid")
                .decl("grid-template-columns", "minmax(0, 1fr)")
                .decl("gap", "12px"));
            ss.add(rule("section")
                .decl("min-width", "0")
                .decl("padding", "14px")
                .decl("background", "var(--surface)")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "13px")
                .decl("box-shadow", "0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)"));

            // .section-title, .button-row
            ss.add(rule(".section-title, .button-row")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("justify-content", "space-between")
                .decl("gap", "8px"));
            ss.add(rule(".section-title")
                .decl("min-width", "0")
                .decl("flex-wrap", "wrap"));
            ss.add(rule(".title-actions")
                .decl("display", "flex")
                .decl("min-width", "0")
                .decl("max-width", "100%")
                .decl("align-items", "center")
                .decl("justify-content", "flex-end")
                .decl("flex-wrap", "wrap")
                .decl("gap", "6px"));

            // .status-led
            ss.add(rule(".status-led")
                .decl("width", "11px")
                .decl("height", "11px")
                .decl("flex", "0 0 11px")
                .decl("border-radius", "50%")
                .decl("background", "var(--bad)")
                .decl("box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"));
            ss.add(rule(".status-led.on")
                .decl("background", "var(--good)")
                .decl("box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)"));
            ss.add(rule(".status-led.off").decl("background", "var(--bad)"));

            // .button-row
            ss.add(rule(".button-row")
                .decl("justify-content", "flex-start")
                .decl("flex-wrap", "wrap")
                .decl("margin-top", "10px"));

            // button base
            ss.add(rule("button")
                .decl("border", "0")
                .decl("border-radius", "9px")
                .decl("padding", "9px 11px")
                .decl("font", "inherit")
                .decl("font-size", "12px")
                .decl("font-weight", "700")
                .decl("cursor", "pointer"));
            ss.add(rule("button:disabled")
                .decl("cursor", "not-allowed")
                .decl("opacity", ".55"));
            ss.add(rule(".compact").decl("padding", "7px 9px"));
            ss.add(rule(".settings-button")
                .decl("min-width", "34px")
                .decl("font-size", "17px")
                .decl("line-height", "1"));

            // button variants
            ss.add(rule(".primary")
                .decl("color", "white")
                .decl("background", "var(--accent)"));
            ss.add(rule(".primary:hover").decl("background", "var(--accent-dark)"));
            ss.add(rule(".secondary")
                .decl("color", "CanvasText")
                .decl("background", "color-mix(in srgb, CanvasText 9%, Canvas)")
                .decl("border", "1px solid var(--border)"));
            ss.add(rule(".ghost")
                .decl("color", "var(--muted)")
                .decl("background", "transparent"));
            ss.add(rule(".danger-outline")
                .decl("color", "var(--bad)")
                .decl("border-color", "color-mix(in srgb, var(--bad) 45%, transparent)"));

            // specific IDs / classes
            ss.add(rule("#enable-captions").decl("width", "100%").decl("margin-top", "11px"));
            ss.add(rule(".muted").decl("color", "var(--muted)"));
            ss.add(rule(".small").decl("font-size", "12px").decl("line-height", "1.45"));
            ss.add(rule("#page-title")
                .decl("margin", "0")
                .decl("font-size", "12px")
                .decl("white-space", "nowrap")
                .decl("overflow", "hidden")
                .decl("text-overflow", "ellipsis"));

            // .status-grid
            ss.add(rule(".status-grid")
                .decl("display", "grid")
                .decl("grid-template-columns", "1fr 1fr")
                .decl("gap", "7px")
                .decl("margin-top", "11px"));
            ss.add(rule(".status")
                .decl("padding", "9px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "Canvas"));
            ss.add(rule(".status-label")
                .decl("display", "block")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("text-transform", "uppercase")
                .decl("letter-spacing", ".06em"));
            ss.add(rule(".status-value")
                .decl("display", "block")
                .decl("margin-top", "3px")
                .decl("font-size", "12px")
                .decl("font-weight", "750"));
            ss.add(rule(".good .status-value").decl("color", "var(--good)"));
            ss.add(rule(".warn .status-value").decl("color", "var(--warn)"));
            ss.add(rule(".bad .status-value").decl("color", "var(--bad)"));

            // .count
            ss.add(rule(".count")
                .decl("min-width", "25px")
                .decl("padding", "3px 7px")
                .decl("border-radius", "999px")
                .decl("background", "color-mix(in srgb, var(--accent) 15%, Canvas)")
                .decl("color", "var(--accent)")
                .decl("text-align", "center")
                .decl("font-size", "11px")
                .decl("font-weight", "800"));
            ss.add(rule(".count-button")
                .decl("border", "1px solid color-mix(in srgb, var(--accent) 30%, transparent)")
                .decl("cursor", "pointer"));
            ss.add(rule(".count-button:hover, .count-button:focus-visible")
                .decl("background", "color-mix(in srgb, var(--accent) 25%, Canvas)"));

            // .live-indicator
            ss.add(rule(".live-indicator")
                .decl("padding", "3px 7px")
                .decl("border-radius", "999px")
                .decl("background", "color-mix(in srgb, var(--muted) 15%, Canvas)")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("font-weight", "800")
                .decl("text-transform", "uppercase"));
            ss.add(rule(".live-indicator.active")
                .decl("background", "color-mix(in srgb, var(--good) 16%, Canvas)")
                .decl("color", "var(--good)"));

            // .stats-grid .status-value
            ss.add(rule(".stats-grid .status-value")
                .decl("font-size", "16px")
                .decl("font-variant-numeric", "tabular-nums"));

            // .chat-list
            ss.add(rule(".chat-list")
                .decl("display", "grid")
                .decl("gap", "6px")
                .decl("margin-top", "11px"));
            ss.add(rule(".chat-list.empty")
                .decl("color", "var(--muted)")
                .decl("font-size", "12px"));
            ss.add(rule(".chat-line")
                .decl("margin", "0")
                .decl("padding", "7px 8px")
                .decl("border-left", "3px solid color-mix(in srgb, var(--accent) 45%, var(--border))")
                .decl("border-radius", "6px")
                .decl("background", "Canvas")
                .decl("font-size", "12px")
                .decl("line-height", "1.4")
                .decl("overflow-wrap", "anywhere"));
            ss.add(rule(".chat-author").decl("font-weight", "800"));

            // .player-controls
            ss.add(rule(".player-controls")
                .decl("display", "grid")
                .decl("grid-template-columns", "repeat(2, minmax(0, 1fr))")
                .decl("gap", "7px")
                .decl("margin-top", "11px"));
            ss.add(rule(".player-controls button").decl("width", "100%"));
            ss.add(rule(".player-time")
                .decl("font-size", "13px")
                .decl("font-weight", "800")
                .decl("font-variant-numeric", "tabular-nums"));

            // .audio-controls
            ss.add(rule(".audio-controls")
                .decl("display", "grid")
                .decl("gap", "7px")
                .decl("margin-top", "12px")
                .decl("padding-top", "11px")
                .decl("border-top", "1px solid var(--border)"));
            ss.add(rule(".control-label, .audio-meter-row")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("justify-content", "space-between")
                .decl("gap", "8px")
                .decl("font-size", "11px"));
            ss.add(rule(".control-label output, .audio-meter-row strong")
                .decl("font-variant-numeric", "tabular-nums"));
            ss.add(rule("input[type=\"range\"]")
                .decl("width", "100%")
                .decl("accent-color", "var(--accent)"));

            // .settings-grid
            ss.add(rule(".settings-grid")
                .decl("display", "grid")
                .decl("gap", "7px")
                .decl("margin-top", "10px"));
            ss.add(rule(".settings-grid label")
                .decl("display", "grid")
                .decl("gap", "4px")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px"));
            ss.add(rule(".settings-grid label[hidden]").decl("display", "none"));
            ss.add(rule("input[type=\"url\"], input[type=\"text\"], input[type=\"password\"], input[type=\"number\"], select")
                .decl("width", "100%")
                .decl("min-width", "0")
                .decl("padding", "7px 8px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "7px")
                .decl("background", "Canvas")
                .decl("color", "CanvasText")
                .decl("font", "inherit")
                .decl("font-size", "11px"));

            // .top-chatters
            ss.add(rule(".top-chatters")
                .decl("display", "grid")
                .decl("gap", "6px")
                .decl("margin-top", "8px"));
            ss.add(rule(".top-chatters.empty")
                .decl("color", "var(--muted)")
                .decl("font-size", "12px"));
            ss.add(rule(".top-chatters-actions")
                .decl("display", "flex")
                .decl("justify-content", "flex-end")
                .decl("gap", "9px")
                .decl("margin-top", "7px"));
            ss.add(rule(".top-chatters-actions[hidden]").decl("display", "none"));
            ss.add(rule(".top-chatter-link")
                .decl("padding", "0")
                .decl("color", "var(--accent)")
                .decl("background", "transparent")
                .decl("border", "0")
                .decl("border-radius", "0")
                .decl("font-weight", "700"));
            ss.add(rule(".top-chatter-link:hover").decl("text-decoration", "underline"));
            ss.add(rule(".chatter-row")
                .decl("display", "grid")
                .decl("grid-template-columns", "minmax(0, 1fr) auto auto")
                .decl("align-items", "center")
                .decl("gap", "7px")
                .decl("padding", "7px 8px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "8px")
                .decl("background", "Canvas"));
            ss.add(rule(".chatter-name")
                .decl("min-width", "0")
                .decl("overflow", "hidden")
                .decl("text-overflow", "ellipsis")
                .decl("white-space", "nowrap")
                .decl("font-size", "11px")
                .decl("font-weight", "800"));
            ss.add(rule(".chatter-metrics")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("white-space", "nowrap"));
            ss.add(rule(".mute-toggle")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("gap", "4px")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px"));

            ss.add(rule("#recognize-song").decl("width", "100%").decl("margin-top", "10px"));

            // .song-result
            ss.add(rule(".song-result")
                .decl("margin-top", "9px")
                .decl("padding", "9px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "Canvas")
                .decl("font-size", "11px")
                .decl("line-height", "1.45"));
            ss.add(rule(".song-result strong, .song-result span, .song-result a")
                .decl("display", "block"));
            ss.add(rule(".song-result a")
                .decl("margin-top", "4px")
                .decl("color", "var(--accent)")
                .decl("overflow-wrap", "anywhere"));

            // .modal-backdrop, .modal
            ss.add(rule(".modal-backdrop")
                .decl("position", "fixed")
                .decl("inset", "0")
                .decl("z-index", "100")
                .decl("padding", "14px")
                .decl("background", "color-mix(in srgb, CanvasText 42%, transparent)")
                .decl("overflow", "auto"));
            ss.add(rule(".modal")
                .decl("width", "min(520px, 100%)")
                .decl("max-height", "calc(100vh - 28px)")
                .decl("margin", "0 auto")
                .decl("overflow", "auto")
                .decl("background", "Canvas"));

            // lists
            ss.add(rule(".audience-list, .chat-history-list, .recommendation-list")
                .decl("display", "grid")
                .decl("gap", "7px")
                .decl("margin-top", "9px"));
            ss.add(rule(".chat-history-row")
                .decl("padding", "8px 9px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "var(--surface)")
                .decl("font-size", "11px")
                .decl("line-height", "1.4")
                .decl("overflow-wrap", "anywhere"));
            ss.add(rule(".chat-history-meta")
                .decl("display", "block")
                .decl("margin-bottom", "3px")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px"));
            ss.add(rule(".audience-row")
                .decl("display", "grid")
                .decl("gap", "6px")
                .decl("padding", "9px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "var(--surface)"));
            ss.add(rule(".audience-row-head")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("justify-content", "space-between")
                .decl("gap", "8px"));
            ss.add(rule(".audience-row select")
                .decl("width", "auto")
                .decl("max-width", "170px"));
            ss.add(rule(".audience-metrics")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("line-height", "1.45"));

            // .option-row
            ss.add(rule(".option-row")
                .decl("display", "flex")
                .decl("align-items", "flex-start")
                .decl("gap", "7px")
                .decl("margin-top", "8px")
                .decl("color", "var(--muted)")
                .decl("font-size", "11px")
                .decl("line-height", "1.35"));
            ss.add(rule(".option-row input")
                .decl("margin", "1px 0 0")
                .decl("accent-color", "var(--accent)"));

            // specific option rows
            ss.add(rule(".auto-chat-refresh").decl("align-items", "center"));
            ss.add(rule(".external-speech-trigger-row").decl("align-items", "center"));
            ss.add(rule(".external-speech-trigger-row label")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("gap", "7px"));
            ss.add(rule(".external-speech-trigger-row input[type=\"text\"]")
                .decl("width", "48px")
                .decl("margin-left", "3px")
                .decl("padding", "3px 4px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "6px")
                .decl("background", "Canvas")
                .decl("color", "CanvasText")
                .decl("font", "inherit")
                .decl("font-size", "11px"));
            ss.add(rule(".auto-chat-refresh input[type=\"number\"]")
                .decl("width", "48px")
                .decl("margin-left", "3px")
                .decl("padding", "3px 4px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "6px")
                .decl("background", "Canvas")
                .decl("color", "CanvasText")
                .decl("font", "inherit")
                .decl("font-size", "11px"));
            ss.add(rule(".quick-recover-setting input[type=\"number\"]")
                .decl("width", "48px")
                .decl("margin-left", "3px")
                .decl("padding", "3px 4px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "6px")
                .decl("background", "Canvas")
                .decl("color", "CanvasText")
                .decl("font", "inherit")
                .decl("font-size", "11px"));

            ss.add(rule(".audio-note").decl("margin", "1px 0 0"));

            // .profile-info
            ss.add(rule(".profile-info")
                .decl("display", "grid")
                .decl("gap", "8px")
                .decl("margin-top", "11px"));
            ss.add(rule(".profile-heading")
                .decl("margin", "0")
                .decl("font-size", "14px")
                .decl("font-weight", "800"));
            ss.add(rule(".profile-handle, .profile-bio")
                .decl("margin", "0")
                .decl("color", "var(--muted)")
                .decl("font-size", "11px")
                .decl("line-height", "1.45")
                .decl("white-space", "pre-wrap"));
            ss.add(rule(".profile-stats")
                .decl("display", "grid")
                .decl("grid-template-columns", "repeat(3, minmax(0, 1fr))")
                .decl("gap", "6px"));
            ss.add(rule(".profile-stat")
                .decl("padding", "7px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "8px")
                .decl("background", "Canvas"));
            ss.add(rule(".profile-stat strong, .profile-stat span").decl("display", "block"));
            ss.add(rule(".profile-stat span")
                .decl("margin-top", "2px")
                .decl("color", "var(--muted)")
                .decl("font-size", "9px")
                .decl("text-transform", "uppercase"));

            // .summary-info
            ss.add(rule(".summary-info")
                .decl("margin-top", "10px")
                .decl("padding-top", "9px")
                .decl("border-top", "1px solid var(--border)")
                .decl("font-size", "11px")
                .decl("line-height", "1.45"));
            ss.add(rule(".summary-text").decl("margin", "6px 0 0").decl("white-space", "pre-wrap"));

            // .recommendation-controls
            ss.add(rule(".recommendation-controls")
                .decl("display", "grid")
                .decl("grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)")
                .decl("gap", "8px")
                .decl("margin-top", "10px"));
            ss.add(rule(".recommendation-controls label")
                .decl("display", "grid")
                .decl("gap", "4px")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px"));
            ss.add(rule(".recommendation-list.empty")
                .decl("display", "block")
                .decl("color", "var(--muted)")
                .decl("font-size", "12px"));
            ss.add(rule(".recommendation-row")
                .decl("padding", "9px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "Canvas"));
            ss.add(rule(".recommendation-head")
                .decl("display", "flex")
                .decl("align-items", "flex-start")
                .decl("justify-content", "space-between")
                .decl("gap", "8px"));
            ss.add(rule(".recommendation-name")
                .decl("min-width", "0")
                .decl("margin", "0")
                .decl("font-size", "11px")
                .decl("font-weight", "800")
                .decl("overflow-wrap", "anywhere"));
            ss.add(rule(".recommendation-viewers")
                .decl("flex", "0 0 auto")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("font-variant-numeric", "tabular-nums"));
            ss.add(rule(".recommendation-description")
                .decl("margin", "5px 0 0")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px")
                .decl("line-height", "1.4")
                .decl("overflow-wrap", "anywhere"));
            ss.add(rule(".recommendation-link")
                .decl("display", "inline-block")
                .decl("margin-top", "6px")
                .decl("color", "var(--accent)")
                .decl("font-size", "11px")
                .decl("font-weight", "700"));

            // .list
            ss.add(rule(".list")
                .decl("display", "grid")
                .decl("gap", "8px")
                .decl("margin-top", "11px")
                .decl("max-height", "300px")
                .decl("overflow", "auto"));
            ss.add(rule(".list.empty")
                .decl("display", "block")
                .decl("color", "var(--muted)")
                .decl("font-size", "12px"));
            ss.add(rule(".item")
                .decl("padding", "10px")
                .decl("border", "1px solid var(--border)")
                .decl("border-radius", "9px")
                .decl("background", "Canvas"));
            ss.add(rule(".item-head")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("justify-content", "space-between")
                .decl("gap", "8px"));
            ss.add(rule(".item-title").decl("font-size", "12px").decl("font-weight", "800"));
            ss.add(rule(".item-meta, .item-url, .caption-meta")
                .decl("color", "var(--muted)")
                .decl("font-size", "10px"));
            ss.add(rule(".item-url")
                .decl("margin-top", "6px")
                .decl("overflow-wrap", "anywhere")
                .decl("max-height", "42px")
                .decl("overflow", "hidden"));
            ss.add(rule(".copy").decl("flex", "0 0 auto").decl("padding", "6px 8px"));
            ss.add(rule(".caption-text")
                .decl("margin", "5px 0 0")
                .decl("white-space", "pre-wrap")
                .decl("font-size", "12px")
                .decl("line-height", "1.4"));

            // .inline-status, .notice
            ss.add(rule(".inline-status, .notice")
                .decl("min-height", "17px")
                .decl("margin", "9px 0 0")
                .decl("color", "var(--muted)")
                .decl("font-size", "11px"));
            ss.add(rule(".action-status").decl("line-height", "1.4"));
            ss.add(rule(".reset-note").decl("margin", "7px 0 0"));
            ss.add(rule(".notice")
                .decl("margin", "0 3px 8px")
                .decl("color", "var(--bad)"));

            // Media queries
            MediaQuery mq1 = new MediaQuery("(min-width: 430px)");
            mq1.add(rule(".speech-settings")
                .decl("grid-template-columns", "1fr 1fr"));
            mq1.add(rule(".speech-settings label:first-child")
                .decl("grid-column", "1 / -1"));
            ss.add(mq1);

            MediaQuery mq2 = new MediaQuery("(prefers-reduced-motion: reduce)");
            mq2.add(rule("*").decl("scroll-behavior", "auto !important"));
            ss.add(mq2);

            // Comment + header controls
            ss.add(new Comment("Header controls remain in one ordered group at the upper right."));
            ss.add(rule(".section-title.header-controls")
                .decl("flex-wrap", "nowrap")
                .decl("align-items", "flex-start"));
            ss.add(rule(".header-controls > .title-actions")
                .decl("margin-inline-start", "auto")
                .decl("flex-wrap", "nowrap")
                .decl("flex-shrink", "0"));
            ss.add(rule(".header-controls > .title-actions input[type=\"checkbox\"]")
                .decl("margin", "0"));
            ss.add(rule(".connection-status")
                .decl("display", "flex")
                .decl("align-items", "center")
                .decl("gap", "8px"));

            return ss;
        }

        private Rule rule(String selector) { return new Rule(selector); }

        private Rule root() {
            Rule r = new Rule(":root");
            r.decl("color-scheme", "light dark");
            r.decl("font-family", "Inter, \"Segoe UI\", system-ui, sans-serif");
            r.decl("--accent", "#fe2c55");
            r.decl("--accent-dark", "#d91f46");
            r.decl("--surface", "color-mix(in srgb, Canvas 94%, CanvasText 6%)");
            r.decl("--border", "color-mix(in srgb, CanvasText 18%, transparent)");
            r.decl("--muted", "color-mix(in srgb, CanvasText 65%, transparent)");
            r.decl("--good", "#147d45");
            r.decl("--warn", "#a65f00");
            r.decl("--bad", "#b42318");
            return r;
        }
    }
}
