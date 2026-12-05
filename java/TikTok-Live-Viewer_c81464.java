// abstraction-provenance: {"artifact_sha256": "717fd4a00bdf1b3077c093362c90dd6ab1a5e6c126689a58d963351f4a141163", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "java"}
// TikTok-Live-Viewer.css — portiert nach java
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

/**
 * Erzeugt das Stylesheet TikTok-Live-Viewer.css aus einer nachvollziehbaren
 * Struktur (Kommentare, Regeln, Deklarationen, At-Rules) und schreibt es in
 * die als erstes Argument uebergebene Datei.
 */
public final class TikTokLiveViewerCss {

    public static void main(String[] args) throws IOException {
        if (args.length < 1) {
            System.err.println("Aufruf: java TikTokLiveViewerCss <zieldatei.css>");
            System.exit(2);
            return;
        }
        Path target = Paths.get(args[0]);
        Path parent = target.toAbsolutePath().getParent();
        if (parent != null) {
            Files.createDirectories(parent);
        }
        try (Writer writer = Files.newBufferedWriter(target, StandardCharsets.UTF_8)) {
            writer.write(buildDocument().render());
        }
    }

    /* ------------------------------------------------------------------ */
    /* Dokumentaufbau                                                     */
    /* ------------------------------------------------------------------ */

    static Document buildDocument() {
        Document doc = new Document();

        doc.add(new Comment("abstraction-provenance: {\"artifact_sha256\": "
                + "\"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf\", "
                + "\"source_sha256\": "
                + "\"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a\", "
                + "\"target_language\": \"css\"}"));
        doc.add(new Comment("TikTok-Live-Viewer.html \u2014 portiert nach css"));
        doc.add(new Comment("Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html"));
        doc.add(new Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

        doc.add(rule(":root",
                "--bg", "#0f1115",
                "--card", "#171a21",
                "--line", "#262b36",
                "--text", "#f2f4f8",
                "--muted", "#9aa3b2",
                "--tt", "#fe2c55",
                "--ok", "#22c55e",
                "--warn", "#f59e0b",
                "color-scheme", "dark"));

        doc.add(new AtRule("@media (prefers-color-scheme: light)")
                .add(rule(":root",
                        "--bg", "#f6f7f9",
                        "--card", "#fff",
                        "--line", "#e3e6ea",
                        "--text", "#16191d",
                        "--muted", "#6b7280")));

        doc.add(rule("*",
                "box-sizing", "border-box"));

        doc.add(rule("body",
                "margin", "0",
                "background", "var(--bg)",
                "color", "var(--text)",
                "font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"));

        doc.add(rule(".wrap",
                "max-width", "1180px",
                "margin", "0 auto",
                "padding", "16px"));

        doc.add(rule("header",
                "display", "flex",
                "gap", "12px",
                "align-items", "center",
                "flex-wrap", "wrap",
                "margin-bottom", "12px"));

        doc.add(rule("h1",
                "font-size", "17px",
                "margin", "0",
                "font-weight", "650"));

        doc.add(rule(".badge",
                "display", "inline-flex",
                "align-items", "center",
                "gap", "6px",
                "font-size", "11.5px",
                "font-weight", "700",
                "padding", "3px 10px",
                "border-radius", "99px",
                "background", "#2a2f3a",
                "color", "var(--muted)"));

        doc.add(rule(".badge.live",
                "background", "var(--tt)",
                "color", "#fff"));

        doc.add(rule(".badge .dot",
                "width", "6px",
                "height", "6px",
                "border-radius", "50%",
                "background", "currentColor"));

        doc.add(rule(".badge.live .dot",
                "animation", "pulse 1.6s infinite"));

        doc.add(new AtRule("@keyframes pulse")
                .add(rule("0%, 100%",
                        "opacity", "1"))
                .add(rule("50%",
                        "opacity", ".25")));

        doc.add(rule("input, select, button",
                "font", "inherit",
                "border-radius", "8px",
                "border", "1px solid var(--line)",
                "background", "var(--card)",
                "color", "var(--text)",
                "padding", "9px 12px"));

        doc.add(rule("input",
                "min-width", "220px"));

        doc.add(rule("button",
                "cursor", "pointer",
                "font-weight", "600"));

        doc.add(rule("button.primary",
                "background", "var(--tt)",
                "border-color", "var(--tt)",
                "color", "#fff"));

        doc.add(rule(".row",
                "display", "flex",
                "gap", "8px",
                "flex-wrap", "wrap",
                "align-items", "center",
                "margin-bottom", "10px"));

        doc.add(rule(".grid",
                "display", "grid",
                "grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)",
                "gap", "14px"));

        doc.add(new AtRule("@media (max-width: 900px)")
                .add(rule(".grid",
                        "grid-template-columns", "1fr")));

        doc.add(rule(".card",
                "background", "var(--card)",
                "border", "1px solid var(--line)",
                "border-radius", "12px",
                "padding", "14px"));

        doc.add(rule(".player",
                "position", "relative",
                "width", "100%",
                "aspect-ratio", "9/16",
                "max-height", "80vh",
                "background", "#000",
                "border-radius", "12px",
                "overflow", "hidden",
                "border", "1px solid var(--line)"));

        doc.add(rule(".player iframe",
                "position", "absolute",
                "inset", "0",
                "width", "100%",
                "height", "100%",
                "border", "0"));

        doc.add(rule(".ph",
                "position", "absolute",
                "inset", "0",
                "display", "flex",
                "flex-direction", "column",
                "gap", "10px",
                "align-items", "center",
                "justify-content", "center",
                "color", "var(--muted)",
                "text-align", "center",
                "padding", "26px"));

        doc.add(rule("h2",
                "font-size", "11.5px",
                "text-transform", "uppercase",
                "letter-spacing", ".05em",
                "color", "var(--muted)",
                "margin", "0 0 8px",
                "font-weight", "650"));

        doc.add(rule(".meta",
                "color", "var(--muted)",
                "font-size", "13px"));

        doc.add(rule(".strong",
                "color", "var(--text)",
                "font-weight", "600"));

        doc.add(rule(".stream",
                "display", "flex",
                "gap", "10px",
                "padding", "6px 0",
                "border-bottom", "1px solid var(--line)",
                "font-size", "13px"));

        doc.add(rule(".stream:last-child",
                "border-bottom", "0"));

        doc.add(rule(".stream .when",
                "color", "var(--muted)",
                "white-space", "nowrap",
                "font-variant-numeric", "tabular-nums"));

        doc.add(rule(".stream .t",
                "flex", "1",
                "min-width", "0",
                "overflow", "hidden",
                "text-overflow", "ellipsis",
                "white-space", "nowrap"));

        doc.add(rule(".stream.now",
                "color", "var(--tt)",
                "font-weight", "650"));

        doc.add(rule(".hint",
                "font-size", "12.5px",
                "color", "var(--muted)",
                "line-height", "1.45",
                "margin-top", "10px"));

        doc.add(rule("a",
                "color", "var(--tt)"));

        doc.add(rule("a:hover",
                "text-decoration", "underline"));

        doc.add(rule("code",
                "background", "rgba(127, 127, 127, .15)",
                "padding", "1px 5px",
                "border-radius", "4px",
                "font-size", "12.5px",
                "font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"));

        return doc;
    }

    static Rule rule(String selector, String... propertyValuePairs) {
        Rule r = new Rule(selector);
        for (int i = 0; i + 1 < propertyValuePairs.length; i += 2) {
            r.decl(propertyValuePairs[i], propertyValuePairs[i + 1]);
        }
        return r;
    }

    /* ------------------------------------------------------------------ */
    /* CSS-Modell                                                         */
    /* ------------------------------------------------------------------ */

    interface Node {
        void render(StringBuilder out, int depth);
    }

    static void indent(StringBuilder out, int depth) {
        for (int i = 0; i < depth; i++) {
            out.append("  ");
        }
    }

    static final class Comment implements Node {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void render(StringBuilder out, int depth) {
            indent(out, depth);
            out.append("/* ").append(text).append(" */\n");
        }
    }

    static final class Declaration {
        final String property;
        final String value;

        Declaration(String property, String value) {
            this.property = property;
            this.value = value;
        }
    }

    static final class Rule implements Node {
        private final String selector;
        private final List<Declaration> declarations = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule decl(String property, String value) {
            declarations.add(new Declaration(property, value));
            return this;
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
            out.append("}\n");
        }
    }

    static final class AtRule implements Node {
        private final String prelude;
        private final List<Node> children = new ArrayList<>();

        AtRule(String prelude) {
            this.prelude = prelude;
        }

        AtRule add(Node child) {
            children.add(child);
            return this;
        }

        @Override
        public void render(StringBuilder out, int depth) {
            indent(out, depth);
            out.append(prelude).append(" {\n");
            for (Node child : children) {
                child.render(out, depth + 1);
            }
            indent(out, depth);
            out.append("}\n");
        }
    }

    static final class Document {
        private final List<Node> nodes = new ArrayList<>();

        Document add(Node node) {
            nodes.add(node);
            return this;
        }

        String render() {
            StringBuilder out = new StringBuilder();
            Node previous = null;
            for (Node node : nodes) {
                boolean bothComments = previous instanceof Comment && node instanceof Comment;
                if (previous != null && !bothComments) {
                    out.append('\n');
                }
                node.render(out, 0);
                previous = node;
            }
            return out.toString();
        }
    }
}
