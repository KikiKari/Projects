// abstraction-provenance: {"artifact_sha256": "f092b4f7d26e6e7225b0cb96a805b9c024dd4481fe21c6978ab3689d053eeeb9", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "java"}
// status-overview-panel.css — portiert nach java
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

public final class StatusOverviewPanelCss {

    private StatusOverviewPanelCss() {
    }

    /** Eine einzelne CSS-Regel: Selektor plus Deklarationen in Reihenfolge. */
    private static final class Rule {
        private final String selector;
        private final List<String[]> declarations = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule decl(String property, String value) {
            declarations.add(new String[] {property, value});
            return this;
        }

        String render() {
            StringBuilder sb = new StringBuilder();
            sb.append(selector).append(" { ");
            for (int i = 0; i < declarations.size(); i++) {
                String[] declaration = declarations.get(i);
                sb.append(declaration[0]).append(':').append(declaration[1]).append(';');
                if (i < declarations.size() - 1) {
                    sb.append(' ');
                }
            }
            sb.append(" }");
            return sb.toString();
        }
    }

    private static Rule rule(String selector) {
        return new Rule(selector);
    }

    /** Baut das Dokument Zeile fuer Zeile auf; leere Zeilen trennen die Gruppen. */
    private static List<String> buildLines() {
        List<String> lines = new ArrayList<>();

        lines.add(rule(".overview-row")
                .decl("display", "grid")
                .decl("grid-template-columns", "24px minmax(0,1fr) 11px 22px auto")
                .decl("gap", "7px")
                .decl("align-items", "center")
                .decl("margin", "6px 0")
                .render());

        lines.add(rule(".overview-row input")
                .decl("min-width", "0")
                .decl("width", "100%")
                .render());

        lines.add(rule(".overview-state")
                .decl("width", "11px")
                .decl("height", "11px")
                .decl("border-radius", "50%")
                .decl("background", "#888")
                .render());

        lines.add(rule(".overview-state.online")
                .decl("background", "var(--good)")
                .decl("box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)")
                .render());

        lines.add(rule(".overview-state.offline")
                .decl("background", "var(--bad)")
                .decl("box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)")
                .render());

        lines.add(rule(".overview-state.checking")
                .decl("background", "var(--warn)")
                .render());

        lines.add(rule(".overview-state.error")
                .decl("background", "#e6c200")
                .render());

        lines.add(rule(".overview-count")
                .decl("font-size", "11px")
                .decl("text-align", "center")
                .decl("font-variant-numeric", "tabular-nums")
                .render());

        lines.add(rule(".overview-actions")
                .decl("display", "grid")
                .decl("grid-template-columns", "44px repeat(2,minmax(0,1fr))")
                .decl("gap", "6px")
                .decl("align-items", "stretch")
                .render());

        lines.add(rule(".overview-actions button")
                .decl("min-width", "0")
                .decl("padding", "8px 2px")
                .decl("font-size", "11px")
                .decl("white-space", "nowrap")
                .render());

        lines.add("");

        lines.add(rule("#overview-rows")
                .decl("display", "flex")
                .decl("flex-direction", "column")
                .render());

        lines.add(rule(".monitor-settings > label:not(.option-row)")
                .decl("display", "block")
                .decl("margin", "12px 0")
                .render());

        lines.add(rule(".monitor-settings .option-row input")
                .decl("appearance", "auto")
                .decl("width", "13px")
                .decl("height", "13px")
                .decl("min-width", "13px")
                .decl("background", "none")
                .render());

        lines.add(rule(".overview-link")
                .decl("padding", "8px 0")
                .decl("border-bottom", "1px solid #bbb")
                .decl("overflow-wrap", "anywhere")
                .render());

        lines.add(rule(".overview-link p")
                .decl("margin", "4px 0")
                .render());

        lines.add("");

        lines.add(rule(".overview-row .overview-retry")
                .decl("width", "24px")
                .decl("min-width", "24px")
                .decl("height", "26px")
                .decl("min-height", "26px")
                .decl("padding", "0")
                .decl("background-image", "var(--icon-reset)")
                .decl("background-size", "20px")
                .decl("background-position", "center")
                .decl("background-repeat", "no-repeat")
                .render());

        lines.add("");

        lines.add(rule(".top-setting input")
                .decl("appearance", "auto")
                .decl("-webkit-appearance", "checkbox")
                .decl("width", "13px")
                .decl("height", "13px")
                .decl("min-width", "13px")
                .decl("background", "none")
                .render());

        lines.add("");

        lines.add(rule(".overview-visually-hidden")
                .decl("position", "absolute")
                .decl("width", "1px")
                .decl("height", "1px")
                .decl("padding", "0")
                .decl("margin", "-1px")
                .decl("overflow", "hidden")
                .decl("clip", "rect(0,0,0,0)")
                .decl("white-space", "nowrap")
                .decl("border", "0")
                .render());

        lines.add(rule(".overview-row[hidden]")
                .decl("display", "none")
                .render());

        return lines;
    }

    private static String buildCss() {
        StringBuilder sb = new StringBuilder();
        for (String line : buildLines()) {
            sb.append(line).append('\n');
        }
        return sb.toString();
    }

    public static void main(String[] args) {
        if (args.length < 1) {
            System.err.println("Aufruf: java StatusOverviewPanelCss <ausgabedatei>");
            System.exit(1);
            return;
        }
        Path target = Paths.get(args[0]);
        try {
            Files.write(target, buildCss().getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben von " + target + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
