// abstraction-provenance: {"artifact_sha256": "f26650811c16aa2d7ac36f8f430452d06ddd4e5eac0d8314c0390e47861cca77", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "java"}
// viewer.css — portiert nach java
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

/**
 * Erzeugt das Stylesheet viewer.css und schreibt es in eine Datei.
 * Aufruf: java ViewerCss <ausgabedatei>
 */
public final class ViewerCss {

    /* ---------- kleine CSS-Bausteine ---------- */

    private interface Node {
        void render(StringBuilder sb, int depth);
    }

    private static final class Comment implements Node {
        private final String[] lines;

        Comment(String... lines) {
            this.lines = lines;
        }

        @Override
        public void render(StringBuilder sb, int depth) {
            for (String line : lines) {
                indent(sb, depth);
                sb.append("/* ").append(line).append(" */\n");
            }
        }
    }

    private static final class Decl {
        private final String property;
        private final String value;

        Decl(String property, String value) {
            this.property = property;
            this.value = value;
        }

        void render(StringBuilder sb, int depth) {
            indent(sb, depth);
            sb.append(property).append(": ").append(value).append(";\n");
        }
    }

    private static final class Rule implements Node {
        private final String selector;
        private final List<Decl> declarations = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule set(String property, String value) {
            declarations.add(new Decl(property, value));
            return this;
        }

        @Override
        public void render(StringBuilder sb, int depth) {
            indent(sb, depth);
            sb.append(selector).append(" {\n");
            for (Decl d : declarations) {
                d.render(sb, depth + 1);
            }
            indent(sb, depth);
            sb.append("}\n");
        }
    }

    private static final class AtRule implements Node {
        private final String name;
        private final String prelude;
        private final List<Node> children = new ArrayList<>();

        AtRule(String name, String prelude) {
            this.name = name;
            this.prelude = prelude;
        }

        AtRule add(Node child) {
            children.add(child);
            return this;
        }

        @Override
        public void render(StringBuilder sb, int depth) {
            indent(sb, depth);
            sb.append('@').append(name);
            if (prelude != null && !prelude.isEmpty()) {
                sb.append(' ').append(prelude);
            }
            sb.append(" {\n");
            for (Node child : children) {
                child.render(sb, depth + 1);
            }
            indent(sb, depth);
            sb.append("}\n");
        }
    }

    private static final class Stylesheet {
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

    private static void indent(StringBuilder sb, int depth) {
        for (int i = 0; i < depth; i++) {
            sb.append("  ");
        }
    }

    /* ---------- Aufbau des Dokuments ---------- */

    private static Stylesheet buildStylesheet() {
        Stylesheet css = new Stylesheet();

        css.add(new Comment(
                "abstraction-provenance: {\"artifact_sha256\": \"3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45\", \"source_sha256\": \"0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d\", \"target_language\": \"css\"}",
                "viewer.html — portiert nach css",
                "Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html",
                "Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py"));

        css.add(new Rule(":root")
                .set("--bg", "#0f1115")
                .set("--card", "#171a21")
                .set("--line", "#262b36")
                .set("--text", "#f2f4f8")
                .set("--muted", "#9aa3b2")
                .set("--tt", "#fe2c55")
                .set("--ok", "#22c55e")
                .set("--warn", "#f59e0b")
                .set("color-scheme", "dark"));

        css.add(new AtRule("media", "(prefers-color-scheme: light)")
                .add(new Rule(":root")
                        .set("--bg", "#f6f7f9")
                        .set("--card", "#fff")
                        .set("--line", "#e3e6ea")
                        .set("--text", "#16191d")
                        .set("--muted", "#6b7280")));

        css.add(new Rule("*")
                .set("box-sizing", "border-box"));

        css.add(new Rule("body")
                .set("margin", "0")
                .set("background", "var(--bg)")
                .set("color", "var(--text)")
                .set("font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"));

        css.add(new Rule(".wrap")
                .set("max-width", "1180px")
                .set("margin", "0 auto")
                .set("padding", "16px"));

        css.add(new Rule("header")
                .set("display", "flex")
                .set("gap", "12px")
                .set("align-items", "center")
                .set("flex-wrap", "wrap")
                .set("margin-bottom", "12px"));

        css.add(new Rule("h1")
                .set("font-size", "17px")
                .set("margin", "0")
                .set("font-weight", "650"));

        css.add(new Rule(".badge")
                .set("display", "inline-flex")
                .set("align-items", "center")
                .set("gap", "6px")
                .set("font-size", "11.5px")
                .set("font-weight", "700")
                .set("padding", "3px 10px")
                .set("border-radius", "99px")
                .set("background", "#2a2f3a")
                .set("color", "var(--muted)"));

        css.add(new Rule(".badge.live")
                .set("background", "var(--tt)")
                .set("color", "#fff"));

        css.add(new Rule(".badge .dot")
                .set("width", "6px")
                .set("height", "6px")
                .set("border-radius", "50%")
                .set("background", "currentColor"));

        css.add(new Rule(".badge.live .dot")
                .set("animation", "pulse 1.6s infinite"));

        css.add(new AtRule("keyframes", "pulse")
                .add(new Rule("0%, 100%")
                        .set("opacity", "1"))
                .add(new Rule("50%")
                        .set("opacity", ".25")));

        css.add(new Rule("input, select, button")
                .set("font", "inherit")
                .set("border-radius", "8px")
                .set("border", "1px solid var(--line)")
                .set("background", "var(--card)")
                .set("color", "var(--text)")
                .set("padding", "9px 12px"));

        css.add(new Rule("input")
                .set("min-width", "220px"));

        css.add(new Rule("button")
                .set("cursor", "pointer")
                .set("font-weight", "600"));

        css.add(new Rule("button.primary")
                .set("background", "var(--tt)")
                .set("border-color", "var(--tt)")
                .set("color", "#fff"));

        css.add(new Rule(".row")
                .set("display", "flex")
                .set("gap", "8px")
                .set("flex-wrap", "wrap")
                .set("align-items", "center")
                .set("margin-bottom", "10px"));

        css.add(new Rule(".grid")
                .set("display", "grid")
                .set("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)")
                .set("gap", "14px"));

        css.add(new AtRule("media", "(max-width: 900px)")
                .add(new Rule(".grid")
                        .set("grid-template-columns", "1fr")));

        css.add(new Rule(".card")
                .set("background", "var(--card)")
                .set("border", "1px solid var(--line)")
                .set("border-radius", "12px")
                .set("padding", "14px"));

        css.add(new Rule(".player")
                .set("position", "relative")
                .set("width", "100%")
                .set("aspect-ratio", "9/16")
                .set("max-height", "80vh")
                .set("background", "#000")
                .set("border-radius", "12px")
                .set("overflow", "hidden")
                .set("border", "1px solid var(--line)"));

        css.add(new Rule(".player iframe")
                .set("position", "absolute")
                .set("inset", "0")
                .set("width", "100%")
                .set("height", "100%")
                .set("border", "0"));

        css.add(new Rule(".ph")
                .set("position", "absolute")
                .set("inset", "0")
                .set("display", "flex")
                .set("flex-direction", "column")
                .set("gap", "10px")
                .set("align-items", "center")
                .set("justify-content", "center")
                .set("color", "var(--muted)")
                .set("text-align", "center")
                .set("padding", "26px"));

        css.add(new Rule("h2")
                .set("font-size", "11.5px")
                .set("text-transform", "uppercase")
                .set("letter-spacing", ".05em")
                .set("color", "var(--muted)")
                .set("margin", "0 0 8px")
                .set("font-weight", "650"));

        css.add(new Rule(".meta")
                .set("color", "var(--muted)")
                .set("font-size", "13px"));

        css.add(new Rule(".strong")
                .set("color", "var(--text)")
                .set("font-weight", "600"));

        css.add(new Rule(".stream")
                .set("display", "flex")
                .set("gap", "10px")
                .set("padding", "6px 0")
                .set("border-bottom", "1px solid var(--line)")
                .set("font-size", "13px"));

        css.add(new Rule(".stream:last-child")
                .set("border-bottom", "0"));

        css.add(new Rule(".stream .when")
                .set("color", "var(--muted)")
                .set("white-space", "nowrap")
                .set("font-variant-numeric", "tabular-nums"));

        css.add(new Rule(".stream .t")
                .set("flex", "1")
                .set("min-width", "0")
                .set("overflow", "hidden")
                .set("text-overflow", "ellipsis")
                .set("white-space", "nowrap"));

        css.add(new Rule(".stream.now")
                .set("color", "var(--tt)")
                .set("font-weight", "650"));

        css.add(new Rule(".hint")
                .set("font-size", "12.5px")
                .set("color", "var(--muted)")
                .set("line-height", "1.45")
                .set("margin-top", "10px"));

        css.add(new Rule("a")
                .set("color", "var(--tt)"));

        css.add(new Rule("a:hover")
                .set("text-decoration", "underline"));

        css.add(new Rule("code")
                .set("background", "rgba(127, 127, 127, .15)")
                .set("padding", "1px 5px")
                .set("border-radius", "4px")
                .set("font-size", "12.5px")
                .set("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"));

        return css;
    }

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            System.err.println("Aufruf: java ViewerCss <ausgabedatei>");
            System.exit(1);
        }
        String css = buildStylesheet().render();
        Files.writeString(Path.of(args[0]), css, StandardCharsets.UTF_8);
    }
}
