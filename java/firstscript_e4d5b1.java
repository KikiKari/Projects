// abstraction-provenance: {"artifact_sha256": "9e6e76627376e564d1f816532857037499e524f65aa72298c16c28ee445759a4", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "java"}
// firstscript.css — portiert nach java
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

public final class FirstScriptCss {

    /* Eine einzelne CSS-Deklaration: Eigenschaft und Wert. */
    private static final class Declaration {
        private final String property;
        private final String value;

        Declaration(String property, String value) {
            this.property = property;
            this.value = value;
        }

        String render() {
            return property + ": " + value + ";";
        }
    }

    /* Ein Regelblock: Selektor plus Deklarationen. */
    private static final class Rule {
        private final String selector;
        private final List<Declaration> declarations = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule set(String property, String value) {
            declarations.add(new Declaration(property, value));
            return this;
        }

        void render(StringBuilder out) {
            out.append(selector).append(" {\n");
            for (Declaration declaration : declarations) {
                out.append("  ").append(declaration.render()).append('\n');
            }
            out.append("}\n");
        }
    }

    /* Das gesamte Stylesheet: Kopfkommentare und Regelbloecke. */
    private static final class Stylesheet {
        private final List<String> comments = new ArrayList<>();
        private final List<Rule> rules = new ArrayList<>();

        Stylesheet comment(String text) {
            comments.add(text);
            return this;
        }

        Rule rule(String selector) {
            Rule rule = new Rule(selector);
            rules.add(rule);
            return rule;
        }

        String render() {
            StringBuilder out = new StringBuilder();
            for (String comment : comments) {
                out.append("/* ").append(comment).append(" */\n");
            }
            if (!comments.isEmpty()) {
                out.append('\n');
            }
            for (int i = 0; i < rules.size(); i++) {
                rules.get(i).render(out);
                if (i < rules.size() - 1) {
                    out.append('\n');
                }
            }
            return out.toString();
        }
    }

    private static Stylesheet build() {
        Stylesheet css = new Stylesheet();

        css.comment("abstraction-provenance: {\"artifact_sha256\": \"96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db\", \"source_sha256\": \"4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2\", \"target_language\": \"css\"}");
        css.comment("firstscript.html \u2014 portiert nach css");
        css.comment("Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html");
        css.comment("auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html");
        css.comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py");

        css.rule("body")
                .set("margin", "0")
                .set("padding", "0")
                .set("font-family", "sans-serif");

        css.rule(".header-wrapper")
                .set("role", "banner");

        css.rule(".header")
                .set("display", "flex")
                .set("justify-content", "space-between")
                .set("align-items", "center")
                .set("padding", "10px");

        css.rule(".headertitle a")
                .set("text-decoration", "none")
                .set("color", "inherit");

        css.rule(".rel")
                .set("role", "navigation")
                .set("aria-label", "related navigation");

        css.rule(".content-wrapper")
                .set("display", "flex");

        css.rule(".content")
                .set("display", "flex");

        css.rule(".sidebar")
                .set("width", "250px")
                .set("padding", "20px");

        css.rule(".sidebar h3")
                .set("margin-top", "1.5em");

        css.rule(".sidebar ul")
                .set("list-style-type", "none")
                .set("padding-left", "0");

        css.rule(".sidebar li")
                .set("margin-bottom", "5px");

        css.rule(".sidebar .toctree-l1 a")
                .set("text-decoration", "none");

        css.rule(".sidebar .toctree-l1.current a")
                .set("font-weight", "bold");

        css.rule(".sidebar .caption")
                .set("role", "heading")
                .set("font-weight", "bold")
                .set("margin-top", "20px");

        css.rule(".search")
                .set("margin-top", "10px");

        css.rule(".search input[type=\"text\"]")
                .set("width", "100%")
                .set("box-sizing", "border-box");

        css.rule(".document")
                .set("flex-grow", "1")
                .set("padding", "20px");

        css.rule(".documentwrapper")
                .set("display", "flex");

        css.rule(".bodywrapper")
                .set("flex-grow", "1");

        css.rule(".body")
                .set("role", "main");

        css.rule(".section")
                .set("margin-bottom", "30px");

        css.rule(".section h1")
                .set("border-bottom", "1px solid #ccc")
                .set("padding-bottom", "10px");

        css.rule(".highlight-default")
                .set("background-color", "#f5f5f5")
                .set("padding", "10px")
                .set("overflow-x", "auto");

        css.rule(".highlight pre")
                .set("margin", "0")
                .set("white-space", "pre");

        css.rule(".footer-wrapper")
                .set("clear", "both");

        css.rule(".footer")
                .set("display", "flex")
                .set("justify-content", "space-between")
                .set("align-items", "center")
                .set("padding", "10px")
                .set("border-top", "1px solid #ccc");

        css.rule(".footer .left")
                .set("flex", "1");

        css.rule(".footer .right")
                .set("flex", "1")
                .set("text-align", "right");

        css.rule(".clearer")
                .set("clear", "both");

        return css;
    }

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: java FirstScriptCss <ausgabedatei>");
            System.exit(1);
        }

        Path target = Paths.get(args[0]);
        String css = build().render();

        try {
            Files.write(target, css.getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben von " + target + ": " + e.getMessage());
            System.exit(2);
        }
    }
}
