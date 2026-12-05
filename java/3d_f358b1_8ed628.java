// abstraction-provenance: {"artifact_sha256": "62dad3edb0a5c9ced9bb140c7832162dd75c770acf44793fc30236ef03cf775e", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "java"}
// 3d_f358b1.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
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
 * Erzeugt das Stylesheet 3d_f358b1.css (portiert aus 3d.html) und schreibt es
 * in die als erster Parameter uebergebene Datei.
 */
public final class Css3d {

    /* ---------- Bausteine des CSS-Modells ---------- */

    /** Ein Knoten des Stylesheets. */
    interface Node {
        void write(Writer w, int depth) throws IOException;
    }

    /** Eine einzelne Deklaration (Eigenschaft:Wert). */
    static final class Decl {
        final String prop;
        final String value;

        Decl(String prop, String value) {
            this.prop = prop;
            this.value = value;
        }
    }

    /** Eine Regel: Selektor mit Deklarationsblock. */
    static final class Rule implements Node {
        final String selector;
        final List<Decl> decls = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule add(String prop, String value) {
            decls.add(new Decl(prop, value));
            return this;
        }

        @Override
        public void write(Writer w, int depth) throws IOException {
            indent(w, depth);
            w.write(selector);
            w.write("{\n");
            for (Decl d : decls) {
                indent(w, depth + 1);
                w.write(d.prop);
                w.write(":");
                w.write(d.value);
                w.write(";\n");
            }
            indent(w, depth);
            w.write("}\n");
        }
    }

    /** Ein At-Rule-Block, z. B. @media ... { ... }. */
    static final class AtRule implements Node {
        final String head;
        final List<Node> children = new ArrayList<>();

        AtRule(String head) {
            this.head = head;
        }

        AtRule add(Node n) {
            children.add(n);
            return this;
        }

        @Override
        public void write(Writer w, int depth) throws IOException {
            indent(w, depth);
            w.write(head);
            w.write("{\n");
            for (Node n : children) {
                n.write(w, depth + 1);
            }
            indent(w, depth);
            w.write("}\n");
        }
    }

    /** Ein Kommentar im Stylesheet. */
    static final class Comment implements Node {
        final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void write(Writer w, int depth) throws IOException {
            indent(w, depth);
            w.write("/* ");
            w.write(text);
            w.write(" */\n");
        }
    }

    /** Eine Leerzeile zur Gliederung. */
    static final class Blank implements Node {
        @Override
        public void write(Writer w, int depth) throws IOException {
            w.write("\n");
        }
    }

    static void indent(Writer w, int depth) throws IOException {
        for (int i = 0; i < depth; i++) {
            w.write("  ");
        }
    }

    /** Kurzschreibweise: rule(selektor, prop, wert, prop, wert, ...). */
    static Rule rule(String selector, String... pairs) {
        Rule r = new Rule(selector);
        for (int i = 0; i + 1 < pairs.length; i += 2) {
            r.add(pairs[i], pairs[i + 1]);
        }
        return r;
    }

    /* ---------- Aufbau des Dokuments ---------- */

    static List<Node> erzeugeDokument() {
        List<Node> doc = new ArrayList<>();

        doc.add(new Comment("abstraction-provenance: {\"artifact_sha256\": "
                + "\"b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6\", "
                + "\"source_sha256\": "
                + "\"f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9\", "
                + "\"target_language\": \"css\"}"));
        doc.add(new Comment("3d.html \u2014 portiert nach css"));
        doc.add(new Comment("Quelle: html, Projects@Telegram-Monitor:public/3d.html"));
        doc.add(new Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));
        doc.add(new Blank());

        // Farbvariablen fuer den hellen Modus
        doc.add(rule(":root",
                "--bg", "#fbfaf7",
                "--panel", "#fff",
                "--line", "#e6e3dc",
                "--text", "#16191d",
                "--muted", "#5f6773",
                "--ac", "#2481cc",
                "--buehne", "#0e1420",
                "--buehne-line", "#1d2739",
                "color-scheme", "light"));
        doc.add(new Blank());

        // Dunkler Modus ueber die Systemeinstellung
        doc.add(new AtRule("@media (prefers-color-scheme: dark)")
                .add(rule(":root",
                        "--bg", "#0f1115",
                        "--panel", "#171a21",
                        "--line", "#262b36",
                        "--text", "#f2f4f8",
                        "--muted", "#9aa3b2",
                        "color-scheme", "dark")));
        doc.add(new Blank());

        doc.add(rule("*",
                "box-sizing", "border-box"));
        doc.add(new Blank());

        doc.add(rule("body",
                "margin", "0",
                "background", "var(--bg)",
                "color", "var(--text)",
                "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"));
        doc.add(new Blank());

        doc.add(rule(".wrap",
                "max-width", "1240px",
                "margin", "0 auto",
                "padding", "34px 22px 60px"));
        doc.add(new Blank());

        doc.add(rule(".technik",
                "font-size", "12px",
                "font-weight", "700",
                "letter-spacing", ".1em",
                "text-transform", "uppercase",
                "color", "var(--ac)",
                "margin", "0 0 10px"));
        doc.add(new Blank());

        doc.add(rule("h1",
                "font-size", "clamp(30px,5vw,52px)",
                "line-height", "1.05",
                "margin", "0 0 14px",
                "letter-spacing", "-.03em"));
        doc.add(new Blank());

        doc.add(rule(".lede",
                "font-size", "16.5px",
                "color", "var(--muted)",
                "max-width", "62ch",
                "margin", "0 0 26px"));
        doc.add(new Blank());

        doc.add(rule(".raster",
                "display", "grid",
                "grid-template-columns", "minmax(0,1fr) 288px",
                "gap", "18px",
                "align-items", "start"));
        doc.add(new Blank());

        // Einspaltig auf schmalen Anzeigen
        doc.add(new AtRule("@media (max-width:880px)")
                .add(rule(".raster",
                        "grid-template-columns", "1fr")));
        doc.add(new Blank());

        doc.add(rule(".buehne",
                "position", "relative",
                "background", "var(--buehne)",
                "border-radius", "14px",
                "overflow", "hidden",
                "min-height", "520px",
                "aspect-ratio", "16/11"));
        doc.add(new Blank());

        doc.add(rule(".buehne canvas",
                "display", "block",
                "width", "100%",
                "height", "100%"));
        doc.add(new Blank());

        doc.add(rule(".knoepfe",
                "position", "absolute",
                "top", "14px",
                "right", "14px",
                "display", "flex",
                "gap", "8px",
                "z-index", "2"));
        doc.add(new Blank());

        doc.add(rule("button",
                "font", "inherit",
                "font-size", "14px",
                "font-weight", "650",
                "padding", "9px 14px",
                "border-radius", "9px",
                "border", "1px solid var(--line)",
                "background", "var(--panel)",
                "color", "var(--text)",
                "cursor", "pointer"));
        doc.add(new Blank());

        doc.add(rule("button:hover",
                "border-color", "var(--ac)"));
        doc.add(new Blank());

        doc.add(rule("button[aria-pressed=\"true\"]",
                "background", "var(--ac)",
                "border-color", "var(--ac)",
                "color", "#fff"));
        doc.add(new Blank());

        doc.add(rule(".karte",
                "background", "var(--panel)",
                "border", "1px solid var(--line)",
                "border-radius", "14px",
                "padding", "20px"));
        doc.add(new Blank());

        doc.add(rule(".karte h2",
                "font-size", "11px",
                "font-weight", "700",
                "letter-spacing", ".09em",
                "text-transform", "uppercase",
                "color", "var(--muted)",
                "margin", "0 0 12px"));
        doc.add(new Blank());

        doc.add(rule(".karte h3",
                "font-size", "23px",
                "margin", "0 0 4px",
                "letter-spacing", "-.02em"));
        doc.add(new Blank());

        doc.add(rule(".karte .sub",
                "color", "var(--muted)",
                "margin", "0 0 18px",
                "font-size", "14.5px"));
        doc.add(new Blank());

        doc.add(rule(".feld",
                "border-top", "1px solid var(--line)",
                "padding", "12px 0 0",
                "margin", "0 0 12px"));
        doc.add(new Blank());

        doc.add(rule(".feld dt",
                "font-size", "11px",
                "font-weight", "700",
                "letter-spacing", ".08em",
                "text-transform", "uppercase",
                "color", "var(--muted)",
                "margin", "0 0 3px"));
        doc.add(new Blank());

        doc.add(rule(".feld dd",
                "margin", "0",
                "font-weight", "650"));
        doc.add(new Blank());

        doc.add(rule(".blaettern",
                "display", "flex",
                "gap", "8px",
                "margin-top", "16px"));
        doc.add(new Blank());

        doc.add(rule(".blaettern button",
                "flex", "1",
                "text-align", "center",
                "line-height", "1.25",
                "padding", "11px 8px"));
        doc.add(new Blank());

        doc.add(rule(".legende",
                "display", "flex",
                "gap", "22px",
                "flex-wrap", "wrap",
                "margin", "16px 0 0",
                "font-size", "13.5px",
                "color", "var(--muted)"));
        doc.add(new Blank());

        doc.add(rule(".legende span",
                "display", "inline-flex",
                "align-items", "center",
                "gap", "9px"));
        doc.add(new Blank());

        doc.add(rule(".strich",
                "width", "30px",
                "height", "0",
                "border-top-width", "3px",
                "border-top-style", "solid",
                "display", "inline-block"));
        doc.add(new Blank());

        doc.add(rule(".fuss",
                "margin", "14px 0 0",
                "font-size", "13px",
                "color", "var(--muted)",
                "max-width", "80ch"));
        doc.add(new Blank());

        doc.add(rule(".fehler",
                "padding", "40px",
                "text-align", "center",
                "color", "var(--muted)"));
        doc.add(new Blank());

        doc.add(rule("a",
                "color", "var(--ac)"));

        return doc;
    }

    /* ---------- Einstiegspunkt ---------- */

    public static void main(String[] args) throws IOException {
        if (args.length < 1) {
            System.err.println("Aufruf: java Css3d <zieldatei.css>");
            System.exit(2);
            return;
        }

        Path ziel = Paths.get(args[0]);
        Path eltern = ziel.toAbsolutePath().getParent();
        if (eltern != null) {
            Files.createDirectories(eltern);
        }

        List<Node> doc = erzeugeDokument();
        try (Writer w = Files.newBufferedWriter(ziel, StandardCharsets.UTF_8)) {
            for (Node n : doc) {
                n.write(w, 0);
            }
        }
    }

    private Css3d() {
    }
}
