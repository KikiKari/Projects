// abstraction-provenance: {"artifact_sha256": "8f952a8f771c3714a420aa54162654207467eb26406b43416ca0553e48916a5e", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "java"}
// tiktok-embed-viewer.css — portiert nach java
// Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

public final class TiktokEmbedViewerCss {

    /* ---------- CSS-Modell ---------- */

    interface Node {
        void render(StringBuilder out, int indent);
    }

    static final class Comment implements Node {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void render(StringBuilder out, int indent) {
            writeIndent(out, indent);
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
        public void render(StringBuilder out, int indent) {
            writeIndent(out, indent);
            out.append(selector).append(" {\n");
            for (Declaration d : declarations) {
                writeIndent(out, indent + 1);
                out.append(d.property).append(": ").append(d.value).append(";\n");
            }
            writeIndent(out, indent);
            out.append("}\n");
        }
    }

    static final class AtRule implements Node {
        private final String prelude;
        private final List<Node> body = new ArrayList<>();

        AtRule(String prelude) {
            this.prelude = prelude;
        }

        AtRule add(Node node) {
            body.add(node);
            return this;
        }

        @Override
        public void render(StringBuilder out, int indent) {
            writeIndent(out, indent);
            out.append(prelude).append(" {\n");
            for (Node n : body) {
                n.render(out, indent + 1);
            }
            writeIndent(out, indent);
            out.append("}\n");
        }
    }

    static final class Stylesheet {
        private final List<Node> nodes = new ArrayList<>();

        Stylesheet add(Node node) {
            nodes.add(node);
            return this;
        }

        String render() {
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < nodes.size(); i++) {
                if (i > 0) {
                    sb.append('\n');
                }
                nodes.get(i).render(sb, 0);
            }
            return sb.toString();
        }
    }

    private static void writeIndent(StringBuilder out, int level) {
        for (int i = 0; i < level; i++) {
            out.append("  ");
        }
    }

    /* ---------- Aufbau des Dokuments ---------- */

    static Stylesheet build() {
        Stylesheet css = new Stylesheet();

        css.add(new Comment("abstraction-provenance: {\"artifact_sha256\": "
                + "\"bfde9f0eb82297708981cc80ed4b76c79832035e1a0b424619cf99b89f43d7a3\", "
                + "\"source_sha256\": "
                + "\"acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3\", "
                + "\"target_language\": \"css\"}"));
        css.add(new Comment("tiktok-embed-viewer.html \u2014 portiert nach css"));
        css.add(new Comment("Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html"));
        css.add(new Comment("Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py"));

        css.add(new Rule(":root")
                .decl("--bg", "#0f1115")
                .decl("--card", "#171a21")
                .decl("--line", "#262b36")
                .decl("--text", "#f2f4f8")
                .decl("--muted", "#9aa3b2")
                .decl("--accent", "#25f4ee")
                .decl("--accent2", "#fe2c55")
                .decl("--ok", "#22c55e")
                .decl("--off", "#6b7280")
                .decl("color-scheme", "dark"));

        css.add(new AtRule("@media (prefers-color-scheme: light)")
                .add(new Rule(":root")
                        .decl("--bg", "#f6f7f9")
                        .decl("--card", "#fff")
                        .decl("--line", "#e3e6ea")
                        .decl("--text", "#16191d")
                        .decl("--muted", "#6b7280")));

        css.add(new Rule("*")
                .decl("box-sizing", "border-box"));

        css.add(new Rule("body")
                .decl("margin", "0")
                .decl("background", "var(--bg)")
                .decl("color", "var(--text)")
                .decl("font", "15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"));

        css.add(new Rule(".wrap")
                .decl("max-width", "1120px")
                .decl("margin", "0 auto")
                .decl("padding", "16px"));

        css.add(new Rule("header")
                .decl("display", "flex")
                .decl("gap", "12px")
                .decl("align-items", "center")
                .decl("flex-wrap", "wrap")
                .decl("margin-bottom", "14px"));

        css.add(new Rule("h1")
                .decl("font-size", "17px")
                .decl("margin", "0")
                .decl("font-weight", "650"));

        css.add(new Rule(".badge")
                .decl("display", "inline-flex")
                .decl("align-items", "center")
                .decl("gap", "6px")
                .decl("font-size", "12px")
                .decl("font-weight", "700")
                .decl("padding", "3px 10px")
                .decl("border-radius", "99px")
                .decl("background", "#2a2f3a")
                .decl("color", "var(--muted)"));

        css.add(new Rule(".badge.live")
                .decl("background", "var(--accent2)")
                .decl("color", "#fff"));

        css.add(new Rule(".badge .dot")
                .decl("width", "7px")
                .decl("height", "7px")
                .decl("border-radius", "50%")
                .decl("background", "currentColor"));

        css.add(new Rule(".badge.live .dot")
                .decl("animation", "pulse 1.6s infinite"));

        css.add(new AtRule("@keyframes pulse")
                .add(new Rule("0%,100%")
                        .decl("opacity", "1"))
                .add(new Rule("50%")
                        .decl("opacity", ".25")));

        css.add(new Rule("input,select,button")
                .decl("font", "inherit")
                .decl("border-radius", "8px")
                .decl("border", "1px solid var(--line)")
                .decl("background", "var(--card)")
                .decl("color", "var(--text)")
                .decl("padding", "8px 11px"));

        css.add(new Rule("button")
                .decl("cursor", "pointer")
                .decl("font-weight", "600"));

        css.add(new Rule("button.primary")
                .decl("background", "var(--accent2)")
                .decl("border-color", "var(--accent2)")
                .decl("color", "#fff"));

        css.add(new Rule(".row")
                .decl("display", "flex")
                .decl("gap", "8px")
                .decl("flex-wrap", "wrap")
                .decl("align-items", "center")
                .decl("margin-bottom", "12px"));

        css.add(new Rule(".grid")
                .decl("display", "grid")
                .decl("grid-template-columns", "minmax(0,2fr) minmax(260px,1fr)")
                .decl("gap", "14px"));

        css.add(new AtRule("@media (max-width:860px)")
                .add(new Rule(".grid")
                        .decl("grid-template-columns", "1fr")));

        css.add(new Rule(".card")
                .decl("background", "var(--card)")
                .decl("border", "1px solid var(--line)")
                .decl("border-radius", "12px")
                .decl("padding", "14px"));

        css.add(new Rule(".player")
                .decl("position", "relative")
                .decl("width", "100%")
                .decl("aspect-ratio", "9/16")
                .decl("max-height", "78vh")
                .decl("background", "#000")
                .decl("border-radius", "12px")
                .decl("overflow", "hidden")
                .decl("border", "1px solid var(--line)"));

        css.add(new Rule(".player iframe")
                .decl("position", "absolute")
                .decl("inset", "0")
                .decl("width", "100%")
                .decl("height", "100%")
                .decl("border", "0"));

        css.add(new Rule(".placeholder")
                .decl("position", "absolute")
                .decl("inset", "0")
                .decl("display", "flex")
                .decl("flex-direction", "column")
                .decl("gap", "8px")
                .decl("align-items", "center")
                .decl("justify-content", "center")
                .decl("color", "var(--muted)")
                .decl("text-align", "center")
                .decl("padding", "24px"));

        css.add(new Rule("h2")
                .decl("font-size", "12px")
                .decl("text-transform", "uppercase")
                .decl("letter-spacing", ".05em")
                .decl("color", "var(--muted)")
                .decl("margin", "0 0 8px")
                .decl("font-weight", "600"));

        css.add(new Rule(".meta")
                .decl("color", "var(--muted)")
                .decl("font-size", "13px"));

        css.add(new Rule(".stream")
                .decl("display", "flex")
                .decl("gap", "10px")
                .decl("padding", "7px 0")
                .decl("border-bottom", "1px solid var(--line)")
                .decl("font-size", "13.5px"));

        css.add(new Rule(".stream:last-child")
                .decl("border-bottom", "0"));

        css.add(new Rule(".stream .when")
                .decl("color", "var(--muted)")
                .decl("white-space", "nowrap")
                .decl("font-variant-numeric", "tabular-nums"));

        css.add(new Rule(".stream .t")
                .decl("flex", "1")
                .decl("min-width", "0")
                .decl("overflow", "hidden")
                .decl("text-overflow", "ellipsis")
                .decl("white-space", "nowrap"));

        css.add(new Rule(".stream.now")
                .decl("color", "var(--accent2)")
                .decl("font-weight", "600"));

        css.add(new Rule(".note")
                .decl("font-size", "12.5px")
                .decl("color", "var(--muted)")
                .decl("margin-top", "10px")
                .decl("line-height", "1.45"));

        css.add(new Rule("a")
                .decl("color", "var(--accent2)"));

        css.add(new Rule("a:hover")
                .decl("text-decoration", "underline"));

        css.add(new Rule(".err")
                .decl("background", "#3a1d22")
                .decl("border", "1px solid #5c2a33")
                .decl("color", "#ffb4c0")
                .decl("padding", "9px 12px")
                .decl("border-radius", "8px")
                .decl("font-size", "13px")
                .decl("margin-bottom", "10px"));

        css.add(new AtRule("@media (prefers-color-scheme: light)")
                .add(new Rule(".err")
                        .decl("background", "#fdeceb")
                        .decl("border-color", "#f5c6c2")
                        .decl("color", "#b91c1c")));

        return css;
    }

    /* ---------- Einstiegspunkt ---------- */

    public static void main(String[] args) {
        if (args.length < 1) {
            System.err.println("Aufruf: java TiktokEmbedViewerCss <ausgabedatei.css>");
            System.exit(1);
            return;
        }

        Path target = Paths.get(args[0]);
        String css = build().render();

        try {
            Path parent = target.toAbsolutePath().getParent();
            if (parent != null) {
                Files.createDirectories(parent);
            }
            Files.write(target, css.getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben von " + target + ": " + e.getMessage());
            System.exit(2);
        }
    }
}
