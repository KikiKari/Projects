// abstraction-provenance: {"artifact_sha256": "598aeb4958355a67706023a781663b11043c2a170daed82a938f64dd65a0eaca", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "java"}
// 3d_fde092.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Erzeugt das Stylesheet 3d_fde092.css und schreibt es in eine Datei.
 * Aufruf: java CssGenerator &lt;ausgabedatei.css&gt;
 */
public final class CssGenerator {

    /* ---------- CSS-Bausteine ---------- */

    private interface Node {
        void write(StringBuilder out, int depth);
    }

    private static final class Comment implements Node {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void write(StringBuilder out, int depth) {
            indent(out, depth);
            out.append("/* ").append(text).append(" */\n");
        }
    }

    private static final class Declarations {
        private final Map<String, String> values = new LinkedHashMap<>();

        Declarations set(String property, String value) {
            values.put(property, value);
            return this;
        }

        void write(StringBuilder out, int depth) {
            for (Map.Entry<String, String> entry : values.entrySet()) {
                indent(out, depth);
                out.append(entry.getKey()).append(": ").append(entry.getValue()).append(";\n");
            }
        }
    }

    private static final class Rule implements Node {
        private final String selector;
        private final Declarations declarations = new Declarations();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule set(String property, String value) {
            declarations.set(property, value);
            return this;
        }

        @Override
        public void write(StringBuilder out, int depth) {
            indent(out, depth);
            out.append(selector).append(" {\n");
            declarations.write(out, depth + 1);
            indent(out, depth);
            out.append("}\n");
        }
    }

    private static final class Media implements Node {
        private final String query;
        private final List<Node> children = new ArrayList<>();

        Media(String query) {
            this.query = query;
        }

        Media add(Node node) {
            children.add(node);
            return this;
        }

        @Override
        public void write(StringBuilder out, int depth) {
            indent(out, depth);
            out.append("@media ").append(query).append(" {\n");
            for (Node child : children) {
                child.write(out, depth + 1);
            }
            indent(out, depth);
            out.append("}\n");
        }
    }

    private static final class Stylesheet {
        private final List<Node> nodes = new ArrayList<>();

        Stylesheet add(Node node) {
            nodes.add(node);
            return this;
        }

        String render() {
            StringBuilder out = new StringBuilder();
            for (int i = 0; i < nodes.size(); i++) {
                if (i > 0) {
                    out.append('\n');
                }
                nodes.get(i).write(out, 0);
            }
            return out.toString();
        }
    }

    private static void indent(StringBuilder out, int depth) {
        for (int i = 0; i < depth; i++) {
            out.append("  ");
        }
    }

    /* ---------- Aufbau des Dokuments ---------- */

    private static Stylesheet buildStylesheet() {
        Stylesheet css = new Stylesheet();

        css.add(new Comment("abstraction-provenance: {\"artifact_sha256\": "
                + "\"2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057\", "
                + "\"source_sha256\": "
                + "\"fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4\", "
                + "\"target_language\": \"css\"}"));
        css.add(new Comment("3d.html \u2014 portiert nach css"));
        css.add(new Comment("Quelle: html, Projects@secret-vault-public:public/3d.html"));
        css.add(new Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

        css.add(new Rule(":root")
                .set("--bg", "#fbfaf7")
                .set("--panel", "#fff")
                .set("--line", "#e6e3dc")
                .set("--text", "#16191d")
                .set("--muted", "#5f6773")
                .set("--ac", "#5b5bd6")
                .set("--buehne", "#0e1420")
                .set("--buehne-line", "#1d2739")
                .set("color-scheme", "light"));

        css.add(new Media("(prefers-color-scheme: dark)")
                .add(new Rule(":root")
                        .set("--bg", "#0f1115")
                        .set("--panel", "#171a21")
                        .set("--line", "#262b36")
                        .set("--text", "#f2f4f8")
                        .set("--muted", "#9aa3b2")
                        .set("color-scheme", "dark")));

        css.add(new Rule("*")
                .set("box-sizing", "border-box"));

        css.add(new Rule("body")
                .set("margin", "0")
                .set("background", "var(--bg)")
                .set("color", "var(--text)")
                .set("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"));

        css.add(new Rule(".wrap")
                .set("max-width", "1240px")
                .set("margin", "0 auto")
                .set("padding", "34px 22px 60px"));

        css.add(new Rule(".technik")
                .set("font-size", "12px")
                .set("font-weight", "700")
                .set("letter-spacing", ".1em")
                .set("text-transform", "uppercase")
                .set("color", "var(--ac)")
                .set("margin", "0 0 10px"));

        css.add(new Rule("h1")
                .set("font-size", "clamp(30px,5vw,52px)")
                .set("line-height", "1.05")
                .set("margin", "0 0 14px")
                .set("letter-spacing", "-.03em"));

        css.add(new Rule(".lede")
                .set("font-size", "16.5px")
                .set("color", "var(--muted)")
                .set("max-width", "62ch")
                .set("margin", "0 0 26px"));

        css.add(new Rule(".raster")
                .set("display", "grid")
                .set("grid-template-columns", "minmax(0,1fr) 288px")
                .set("gap", "18px")
                .set("align-items", "start"));

        css.add(new Media("(max-width:880px)")
                .add(new Rule(".raster")
                        .set("grid-template-columns", "1fr")));

        css.add(new Rule(".buehne")
                .set("position", "relative")
                .set("background", "var(--buehne)")
                .set("border-radius", "14px")
                .set("overflow", "hidden")
                .set("min-height", "520px")
                .set("aspect-ratio", "16/11"));

        css.add(new Rule(".buehne canvas")
                .set("display", "block")
                .set("width", "100%")
                .set("height", "100%"));

        css.add(new Rule(".knoepfe")
                .set("position", "absolute")
                .set("top", "14px")
                .set("right", "14px")
                .set("display", "flex")
                .set("gap", "8px")
                .set("z-index", "2"));

        css.add(new Rule("button")
                .set("font", "inherit")
                .set("font-size", "14px")
                .set("font-weight", "650")
                .set("padding", "9px 14px")
                .set("border-radius", "9px")
                .set("border", "1px solid var(--line)")
                .set("background", "var(--panel)")
                .set("color", "var(--text)")
                .set("cursor", "pointer"));

        css.add(new Rule("button:hover")
                .set("border-color", "var(--ac)"));

        css.add(new Rule("button[aria-pressed=\"true\"]")
                .set("background", "var(--ac)")
                .set("border-color", "var(--ac)")
                .set("color", "#fff"));

        css.add(new Rule(".karte")
                .set("background", "var(--panel)")
                .set("border", "1px solid var(--line)")
                .set("border-radius", "14px")
                .set("padding", "20px"));

        css.add(new Rule(".karte h2")
                .set("font-size", "11px")
                .set("font-weight", "700")
                .set("letter-spacing", ".09em")
                .set("text-transform", "uppercase")
                .set("color", "var(--muted)")
                .set("margin", "0 0 12px"));

        css.add(new Rule(".karte h3")
                .set("font-size", "23px")
                .set("margin", "0 0 4px")
                .set("letter-spacing", "-.02em"));

        css.add(new Rule(".karte .sub")
                .set("color", "var(--muted)")
                .set("margin", "0 0 18px")
                .set("font-size", "14.5px"));

        css.add(new Rule(".feld")
                .set("border-top", "1px solid var(--line)")
                .set("padding", "12px 0 0")
                .set("margin", "0 0 12px"));

        css.add(new Rule(".feld dt")
                .set("font-size", "11px")
                .set("font-weight", "700")
                .set("letter-spacing", ".08em")
                .set("text-transform", "uppercase")
                .set("color", "var(--muted)")
                .set("margin", "0 0 3px"));

        css.add(new Rule(".feld dd")
                .set("margin", "0")
                .set("font-weight", "650"));

        css.add(new Rule(".blaettern")
                .set("display", "flex")
                .set("gap", "8px")
                .set("margin-top", "16px"));

        css.add(new Rule(".blaettern button")
                .set("flex", "1")
                .set("text-align", "center")
                .set("line-height", "1.25")
                .set("padding", "11px 8px"));

        css.add(new Rule(".legende")
                .set("display", "flex")
                .set("gap", "22px")
                .set("flex-wrap", "wrap")
                .set("margin", "16px 0 0")
                .set("font-size", "13.5px")
                .set("color", "var(--muted)"));

        css.add(new Rule(".legende span")
                .set("display", "inline-flex")
                .set("align-items", "center")
                .set("gap", "9px"));

        css.add(new Rule(".strich")
                .set("width", "30px")
                .set("height", "0")
                .set("border-top-width", "3px")
                .set("border-top-style", "solid")
                .set("display", "inline-block"));

        css.add(new Rule(".fuss")
                .set("margin", "14px 0 0")
                .set("font-size", "13px")
                .set("color", "var(--muted)")
                .set("max-width", "80ch"));

        css.add(new Rule(".fehler")
                .set("padding", "40px")
                .set("text-align", "center")
                .set("color", "var(--muted)"));

        css.add(new Rule("a")
                .set("color", "var(--ac)"));

        return css;
    }

    /* ---------- Einstiegspunkt ---------- */

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: java CssGenerator <ausgabedatei.css>");
            System.exit(2);
            return;
        }

        Path ziel = Paths.get(args[0]);
        String css = buildStylesheet().render();

        try {
            Path verzeichnis = ziel.toAbsolutePath().getParent();
            if (verzeichnis != null) {
                Files.createDirectories(verzeichnis);
            }
            try (Writer writer = Files.newBufferedWriter(ziel, StandardCharsets.UTF_8)) {
                writer.write(css);
            }
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben von " + ziel + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
