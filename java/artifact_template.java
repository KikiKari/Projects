// abstraction-provenance: {"artifact_sha256": "c9a42db05ef25f1319888d3b8277509fb3fe01d2271042c22f7b38021adb8fcd", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "java"}
// artifact_template.css — portiert nach java
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class ArtifactTemplate {
    private interface CssNode {
        void render(StringBuilder output, int indent);
    }

    private static final class Declaration {
        private final String property;
        private final String value;

        Declaration(String property, String value) {
            this.property = property;
            this.value = value;
        }
    }

    private static final class Rule implements CssNode {
        private final String selector;
        private final List<Declaration> declarations = new ArrayList<>();

        Rule(String selector, String... propertyValues) {
            this.selector = selector;
            if (propertyValues.length % 2 != 0) {
                throw new IllegalArgumentException("Property/value pairs must be complete.");
            }
            for (int i = 0; i < propertyValues.length; i += 2) {
                declarations.add(new Declaration(propertyValues[i], propertyValues[i + 1]));
            }
        }

        @Override
        public void render(StringBuilder output, int indent) {
            appendIndent(output, indent);
            output.append(selector).append("{\n");
            for (Declaration declaration : declarations) {
                appendIndent(output, indent + 2);
                output.append(declaration.property).append(':')
                        .append(declaration.value).append(";\n");
            }
            appendIndent(output, indent);
            output.append("}\n");
        }
    }

    private static final class AtRule implements CssNode {
        private final String header;
        private final List<CssNode> children = new ArrayList<>();

        AtRule(String header, CssNode... children) {
            this.header = header;
            this.children.addAll(Arrays.asList(children));
        }

        @Override
        public void render(StringBuilder output, int indent) {
            appendIndent(output, indent);
            output.append(header).append("{\n");
            for (CssNode child : children) {
                child.render(output, indent + 2);
            }
            appendIndent(output, indent);
            output.append("}\n");
        }
    }

    private static final class Comment implements CssNode {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void render(StringBuilder output, int indent) {
            appendIndent(output, indent);
            output.append("/* ").append(text).append(" */\n");
        }
    }

    private static final class StyleSheet {
        private final List<CssNode> nodes = new ArrayList<>();

        StyleSheet add(CssNode... additions) {
            nodes.addAll(Arrays.asList(additions));
            return this;
        }

        String render() {
            StringBuilder output = new StringBuilder();
            for (CssNode node : nodes) {
                node.render(output, 0);
            }
            return output.toString();
        }
    }

    private static void appendIndent(StringBuilder output, int indent) {
        output.append(" ".repeat(indent));
    }

    private static Rule rule(String selector, String... propertyValues) {
        return new Rule(selector, propertyValues);
    }

    private static StyleSheet buildStyleSheet() {
        StyleSheet sheet = new StyleSheet();

        sheet.add(
                new Comment("abstraction-provenance: {\"artifact_sha256\": \"52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba\", \"source_sha256\": \"16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0\", \"target_language\": \"css\"}"),
                new Comment("artifact_template.html — portiert nach css"),
                new Comment("Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html"),
                new Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),
                rule(":root",
                        "--bg", "#ffffff",
                        "--soft", "#f6f7f9",
                        "--line", "#e3e6ea",
                        "--text", "#16191d",
                        "--muted", "#6b7280",
                        "--accent", "#2481cc",
                        "--accent-soft", "#e8f2fb",
                        "--discord", "#5865f2",
                        "--discord-soft", "#eceefe",
                        "--ok", "#15803d",
                        "--ok-soft", "#e7f6ec",
                        "--err", "#b91c1c",
                        "--err-soft", "#fdeceb",
                        "--warn", "#b45309",
                        "--warn-soft", "#fdf3e3",
                        "color-scheme", "light"),
                rule("*", "box-sizing", "border-box"),
                rule("body",
                        "margin", "0",
                        "background", "var(--bg)",
                        "color", "var(--text)",
                        "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"),
                rule(".wrap",
                        "max-width", "940px",
                        "margin", "0 auto",
                        "padding", "4px 2px 40px"),
                rule("h1",
                        "font-size", "20px",
                        "margin", "0 0 4px"),
                rule("h2",
                        "font-size", "14px",
                        "margin", "26px 0 10px",
                        "text-transform", "uppercase",
                        "letter-spacing", ".05em",
                        "color", "var(--muted)",
                        "font-weight", "650"),
                rule(".sub",
                        "color", "var(--muted)",
                        "font-size", "13px",
                        "margin", "0 0 12px"),
                rule(".bar",
                        "display", "flex",
                        "gap", "8px",
                        "flex-wrap", "wrap",
                        "align-items", "center",
                        "margin", "12px 0 6px"),
                rule("select,input",
                        "font", "inherit",
                        "border", "1px solid var(--line)",
                        "border-radius", "8px",
                        "padding", "7px 10px",
                        "background", "var(--bg)",
                        "color", "var(--text)"),
                rule("button",
                        "font", "inherit",
                        "font-weight", "600",
                        "border", "1px solid var(--line)",
                        "background", "var(--bg)",
                        "color", "var(--text)",
                        "border-radius", "8px",
                        "padding", "7px 13px",
                        "cursor", "pointer"),
                rule("button.primary",
                        "background", "var(--accent)",
                        "border-color", "var(--accent)",
                        "color", "#fff"),
                rule("button:disabled",
                        "opacity", ".55",
                        "cursor", "default"),
                rule(".live",
                        "display", "inline-flex",
                        "align-items", "center",
                        "gap", "7px",
                        "font-size", "12.5px",
                        "color", "var(--muted)",
                        "font-weight", "600"),
                rule(".dot",
                        "width", "9px",
                        "height", "9px",
                        "border-radius", "50%",
                        "background", "var(--ok)",
                        "animation", "pulse 1.8s infinite"),
                rule(".dot.paused",
                        "background", "var(--muted)",
                        "animation", "none"),
                rule(".dot.err",
                        "background", "var(--err)",
                        "animation", "none"),
                new AtRule("@keyframes pulse",
                        rule("0%,100%", "opacity", "1"),
                        rule("50%", "opacity", ".3")),
                rule(".chips",
                        "display", "flex",
                        "gap", "6px",
                        "flex-wrap", "wrap",
                        "margin", "8px 0 4px"),
                rule(".chip",
                        "font-size", "11.5px",
                        "padding", "3px 9px",
                        "border-radius", "99px",
                        "background", "var(--ok-soft)",
                        "color", "var(--ok)",
                        "font-weight", "650"),
                rule(".chip.off",
                        "background", "var(--soft)",
                        "color", "var(--muted)"),
                rule(".chip.mode",
                        "background", "var(--accent-soft)",
                        "color", "var(--accent)"),
                rule(".chip.warn",
                        "background", "var(--warn-soft)",
                        "color", "var(--warn)"),
                rule(".card",
                        "border", "1px solid var(--line)",
                        "border-radius", "12px",
                        "padding", "14px 16px",
                        "margin-bottom", "10px"),
                rule(".head",
                        "display", "flex",
                        "gap", "11px",
                        "align-items", "flex-start"),
                rule(".avatar",
                        "width", "38px",
                        "height", "38px",
                        "border-radius", "50%",
                        "object-fit", "cover",
                        "background", "var(--soft)",
                        "flex", "none"),
                rule(".title",
                        "font-weight", "650",
                        "font-size", "15px",
                        "display", "flex",
                        "gap", "7px",
                        "align-items", "center",
                        "flex-wrap", "wrap"),
                rule(".meta",
                        "color", "var(--muted)",
                        "font-size", "12.5px",
                        "margin-top", "2px"),
                rule(".desc",
                        "font-size", "13.5px",
                        "margin-top", "7px",
                        "white-space", "pre-wrap"),
                rule(".tag",
                        "font-size", "11px",
                        "padding", "2px 7px",
                        "border-radius", "5px",
                        "background", "var(--soft)",
                        "color", "var(--muted)",
                        "font-weight", "650"),
                rule(".tag.tg",
                        "background", "var(--accent-soft)",
                        "color", "var(--accent)"),
                rule(".tag.dc",
                        "background", "var(--discord-soft)",
                        "color", "var(--discord)"),
                rule(".tag.ok",
                        "background", "var(--ok-soft)",
                        "color", "var(--ok)"),
                rule(".tag.no",
                        "background", "var(--err-soft)",
                        "color", "var(--err)"),
                rule(".score",
                        "font-variant-numeric", "tabular-nums",
                        "font-size", "11.5px",
                        "color", "var(--muted)",
                        "border", "1px solid var(--line)",
                        "border-radius", "5px",
                        "padding", "1px 6px"),
                rule(".stream",
                        "max-height", "430px",
                        "overflow", "auto",
                        "border", "1px solid var(--line)",
                        "border-radius", "10px",
                        "padding", "4px 12px",
                        "margin-top", "11px",
                        "background", "var(--soft)"),
                rule(".post",
                        "border-left", "3px solid var(--accent-soft)",
                        "padding", "6px 0 6px 11px",
                        "margin", "9px 0",
                        "background", "var(--bg)",
                        "border-radius", "0 6px 6px 0",
                        "padding-right", "8px"),
                rule(".post.fresh",
                        "border-left-color", "var(--ok)",
                        "background", "#f3fbf5"),
                rule(".when",
                        "color", "var(--muted)",
                        "font-size", "12px"),
                rule(".txt",
                        "font-size", "13.5px",
                        "white-space", "pre-wrap",
                        "margin-top", "3px",
                        "word-break", "break-word"),
                rule(".reac",
                        "font-size", "12px",
                        "color", "var(--muted)",
                        "margin-top", "4px"),
                rule(".new-badge",
                        "background", "var(--ok)",
                        "color", "#fff",
                        "font-size", "10.5px",
                        "font-weight", "700",
                        "padding", "1px 6px",
                        "border-radius", "4px",
                        "margin-left", "6px"),
                rule(".empty",
                        "color", "var(--muted)",
                        "border", "1px dashed var(--line)",
                        "border-radius", "10px",
                        "padding", "16px",
                        "text-align", "center",
                        "font-size", "13.5px"),
                rule(".errbox",
                        "background", "var(--err-soft)",
                        "border", "1px solid #f5c6c2",
                        "color", "var(--err)",
                        "padding", "9px 12px",
                        "border-radius", "8px",
                        "font-size", "13px",
                        "margin-top", "8px"),
                rule(".note",
                        "background", "var(--soft)",
                        "border", "1px solid var(--line)",
                        "border-radius", "10px",
                        "padding", "12px 14px",
                        "font-size", "13.5px",
                        "color", "var(--muted)",
                        "margin-top", "18px"),
                rule(".note b", "color", "var(--text)"),
                rule("code",
                        "background", "var(--soft)",
                        "padding", "1px 5px",
                        "border-radius", "4px",
                        "font-size", "12.5px",
                        "font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
                rule("a", "color", "var(--accent)", "text-decoration", "none"),
                rule("a:hover", "text-decoration", "underline"),
                rule("details",
                        "margin-top", "20px",
                        "border", "1px solid var(--line)",
                        "border-radius", "12px",
                        "padding", "12px 14px"),
                rule("summary",
                        "cursor", "pointer",
                        "font-weight", "650",
                        "font-size", "14px")
        );

        return sheet;
    }

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            throw new IllegalArgumentException("Usage: java ArtifactTemplate <output-file>");
        }
        Files.writeString(Path.of(args[0]), buildStyleSheet().render(), StandardCharsets.UTF_8);
    }
}
