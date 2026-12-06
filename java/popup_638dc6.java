// abstraction-provenance: {"artifact_sha256": "41c609f9f44ceb63abb4274400cf84d7d085f4415891cbb705fc608a6a715ac3", "source_sha256": "638dc60323e7b18098ef0f5b3cef4b90dd9bb4ffeca2fdedb49c5b2aebbe59c3", "target_language": "java"}
// popup.css — portiert nach java
// Quelle: css, Projects@abstractions:css/popup.css
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/**
 * Erzeugt das Stylesheet popup.css (Herkunft: popup.html) und schreibt es in
 * die als Argument uebergebene Datei.
 */
public final class PopupCss {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: java PopupCss <ausgabedatei>");
            System.exit(2);
            return;
        }
        String css = buildStylesheet().render();
        Path ziel = Paths.get(args[0]);
        try {
            Files.write(ziel, css.getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben von " + ziel + ": " + e.getMessage());
            System.exit(1);
        }
    }

    /* ---------------------------------------------------------------- */
    /* Modell des Stylesheets                                            */
    /* ---------------------------------------------------------------- */

    /** Ein Knoten im Stylesheet: Kommentar, Regel oder At-Rule. */
    interface Node {
        void render(StringBuilder out, int depth);

        default boolean isComment() {
            return false;
        }
    }

    /** Eine einzelne Deklaration "eigenschaft: wert". */
    static final class Declaration {
        private final String property;
        private final String value;

        Declaration(String property, String value) {
            this.property = property;
            this.value = value;
        }
    }

    /** Ein Kommentar im Stylesheet. */
    static final class Comment implements Node {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public boolean isComment() {
            return true;
        }

        @Override
        public void render(StringBuilder out, int depth) {
            indent(out, depth);
            out.append("/* ").append(text).append(" */");
        }
    }

    /** Eine Regel: Selektor mit Deklarationsblock. */
    static final class Rule implements Node {
        private final String selector;
        private final List<Declaration> declarations;

        Rule(String selector, List<Declaration> declarations) {
            this.selector = selector;
            this.declarations = declarations;
        }

        @Override
        public void render(StringBuilder out, int depth) {
            indent(out, depth);
            out.append(selector).append(" {\n");
            for (Declaration d : declarations) {
                indent(out, depth + 1);
                out.append(d.property).append(": ").append(d.value).append(";\n");
            }
            indent(out, depth);
            out.append('}');
        }
    }

    /** Eine At-Rule mit verschachtelten Knoten (@media, @keyframes, ...). */
    static final class AtRule implements Node {
        private final String prelude;
        private final List<Node> children;

        AtRule(String prelude, Node... children) {
            this.prelude = prelude;
            this.children = new ArrayList<>(Arrays.asList(children));
        }

        @Override
        public void render(StringBuilder out, int depth) {
            indent(out, depth);
            out.append(prelude).append(" {\n");
            for (Node child : children) {
                child.render(out, depth + 1);
                out.append('\n');
            }
            indent(out, depth);
            out.append('}');
        }
    }

    /** Das gesamte Stylesheet: eine Folge von Knoten auf oberster Ebene. */
    static final class Stylesheet {
        private final List<Node> nodes = new ArrayList<>();

        Stylesheet add(Node node) {
            nodes.add(node);
            return this;
        }

        String render() {
            StringBuilder out = new StringBuilder();
            for (int i = 0; i < nodes.size(); i++) {
                if (i > 0) {
                    Node prev = nodes.get(i - 1);
                    Node cur = nodes.get(i);
                    // Aufeinanderfolgende Kommentare stehen ohne Leerzeile zusammen.
                    if (!(prev.isComment() && cur.isComment())) {
                        out.append('\n');
                    }
                }
                nodes.get(i).render(out, 0);
                out.append('\n');
            }
            return out.toString();
        }
    }

    private static void indent(StringBuilder out, int depth) {
        for (int i = 0; i < depth; i++) {
            out.append("  ");
        }
    }

    /** Baut eine Regel aus Paaren von Eigenschaft und Wert. */
    private static Rule rule(String selector, String... propertyValuePairs) {
        if (propertyValuePairs.length % 2 != 0) {
            throw new IllegalArgumentException("Deklarationen muessen Paare sein: " + selector);
        }
        List<Declaration> declarations = new ArrayList<>();
        for (int i = 0; i < propertyValuePairs.length; i += 2) {
            declarations.add(new Declaration(propertyValuePairs[i], propertyValuePairs[i + 1]));
        }
        return new Rule(selector, declarations);
    }

    /* ---------------------------------------------------------------- */
    /* Aufbau des Dokuments                                              */
    /* ---------------------------------------------------------------- */

    private static Stylesheet buildStylesheet() {
        Stylesheet sheet = new Stylesheet();

        sheet.add(new Comment("abstraction-provenance: {\"artifact_sha256\": "
                + "\"9a98ca6b7904c136087b8d4d69db570323e127c17f3231983fad5ab0ede46fb9\", "
                + "\"source_sha256\": "
                + "\"460df65e46318ad1986c44053aeaeda0d4be58e1787c4233154a42f92badec94\", "
                + "\"target_language\": \"css\"}"));
        sheet.add(new Comment("popup.html \u2014 portiert nach css"));
        sheet.add(new Comment("Quelle: html, Projects@Telegram-Monitor:plugin/extension/popup.html"));
        sheet.add(new Comment("Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py"));

        sheet.add(rule(":root",
                "--bg", "#0f1115",
                "--card", "#171a21",
                "--line", "#262b36",
                "--text", "#f2f4f8",
                "--muted", "#9aa3b2",
                "--accent", "#fe2c55",
                "--ok", "#22c55e",
                "color-scheme", "dark"));

        sheet.add(new AtRule("@media (prefers-color-scheme: light)",
                rule(":root",
                        "--bg", "#fff",
                        "--card", "#f6f7f9",
                        "--line", "#e3e6ea",
                        "--text", "#16191d",
                        "--muted", "#6b7280")));

        sheet.add(rule("*",
                "box-sizing", "border-box"));

        sheet.add(rule("body",
                "margin", "0",
                "width", "420px",
                "max-height", "600px",
                "overflow", "auto",
                "background", "var(--bg)",
                "color", "var(--text)",
                "font", "14px/1.45 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"));

        sheet.add(rule(".wrap",
                "padding", "12px"));

        sheet.add(rule("header",
                "display", "flex",
                "gap", "8px",
                "align-items", "center",
                "margin-bottom", "10px"));

        sheet.add(rule("h1",
                "font-size", "14px",
                "margin", "0",
                "font-weight", "650",
                "flex", "1"));

        sheet.add(rule(".badge",
                "font-size", "11px",
                "font-weight", "700",
                "padding", "3px 9px",
                "border-radius", "99px",
                "background", "#2a2f3a",
                "color", "var(--muted)",
                "display", "inline-flex",
                "align-items", "center",
                "gap", "5px"));

        sheet.add(rule(".badge.live",
                "background", "var(--accent)",
                "color", "#fff"));

        sheet.add(rule(".badge .dot",
                "width", "6px",
                "height", "6px",
                "border-radius", "50%",
                "background", "currentColor"));

        sheet.add(rule(".badge.live .dot",
                "animation", "pulse 1.6s infinite"));

        sheet.add(new AtRule("@keyframes pulse",
                rule("0%, 100%",
                        "opacity", "1"),
                rule("50%",
                        "opacity", ".25")));

        sheet.add(rule(".row",
                "display", "flex",
                "gap", "6px",
                "flex-wrap", "wrap",
                "align-items", "center",
                "margin-bottom", "8px"));

        sheet.add(rule("input, select, button",
                "font", "inherit",
                "border-radius", "7px",
                "border", "1px solid var(--line)",
                "background", "var(--card)",
                "color", "var(--text)",
                "padding", "6px 9px"));

        sheet.add(rule("button",
                "cursor", "pointer",
                "font-weight", "600"));

        sheet.add(rule("button.primary",
                "background", "var(--accent)",
                "border-color", "var(--accent)",
                "color", "#fff"));

        sheet.add(rule(".player",
                "position", "relative",
                "width", "100%",
                "aspect-ratio", "9/16",
                "max-height", "360px",
                "background", "#000",
                "border-radius", "10px",
                "overflow", "hidden",
                "border", "1px solid var(--line)",
                "margin", "8px 0"));

        sheet.add(rule(".player iframe",
                "position", "absolute",
                "inset", "0",
                "width", "100%",
                "height", "100%",
                "border", "0"));

        sheet.add(rule(".placeholder",
                "position", "absolute",
                "inset", "0",
                "display", "flex",
                "flex-direction", "column",
                "gap", "6px",
                "align-items", "center",
                "justify-content", "center",
                "color", "var(--muted)",
                "text-align", "center",
                "padding", "16px",
                "font-size", "13px"));

        sheet.add(rule(".card",
                "background", "var(--card)",
                "border", "1px solid var(--line)",
                "border-radius", "10px",
                "padding", "10px 12px",
                "margin-bottom", "8px"));

        sheet.add(rule("h2",
                "font-size", "11px",
                "text-transform", "uppercase",
                "letter-spacing", ".05em",
                "color", "var(--muted)",
                "margin", "0 0 6px",
                "font-weight", "650"));

        sheet.add(rule(".meta",
                "color", "var(--muted)",
                "font-size", "12.5px"));

        sheet.add(rule(".strong",
                "color", "var(--text)",
                "font-weight", "600"));

        sheet.add(rule(".stream",
                "display", "flex",
                "gap", "8px",
                "padding", "5px 0",
                "border-bottom", "1px solid var(--line)",
                "font-size", "12.5px"));

        sheet.add(rule(".stream:last-child",
                "border-bottom", "0"));

        sheet.add(rule(".stream .when",
                "color", "var(--muted)",
                "white-space", "nowrap",
                "font-variant-numeric", "tabular-nums"));

        sheet.add(rule(".stream .t",
                "flex", "1",
                "min-width", "0",
                "overflow", "hidden",
                "text-overflow", "ellipsis",
                "white-space", "nowrap"));

        sheet.add(rule(".stream.now",
                "color", "var(--accent)",
                "font-weight", "650"));

        sheet.add(rule(".err",
                "background", "#3a1d22",
                "border", "1px solid #5c2a33",
                "color", "#ffb4c0",
                "padding", "8px 10px",
                "border-radius", "8px",
                "font-size", "12.5px",
                "margin-bottom", "8px"));

        sheet.add(new AtRule("@media (prefers-color-scheme: light)",
                rule(".err",
                        "background", "#fdeceb",
                        "border-color", "#f5c6c2",
                        "color", "#b91c1c")));

        sheet.add(rule(".note",
                "font-size", "11.5px",
                "color", "var(--muted)",
                "line-height", "1.4",
                "margin-top", "8px"));

        sheet.add(rule("a",
                "color", "var(--accent)"));

        return sheet;
    }
}
