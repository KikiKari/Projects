// abstraction-provenance: {"artifact_sha256": "0d9abe7ace8763329e6da0e33191266322ae790f73a40395fc7342076e3966ef", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "java"}
// index.css — portiert nach java
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public class CssGenerator {

    interface Node {
        void write(StringBuilder sb, int indent);
    }

    static class Comment implements Node {
        private final String text;

        Comment(String text) {
            this.text = text;
        }

        @Override
        public void write(StringBuilder sb, int indent) {
            String pad = "  ".repeat(indent);
            sb.append(pad).append("/* ").append(text).append(" */\n");
        }
    }

    static class Declaration {
        private final String property;
        private final String value;

        Declaration(String property, String value) {
            this.property = property;
            this.value = value;
        }
    }

    static class Rule implements Node {
        private final String selector;
        private final List<Declaration> declarations = new ArrayList<>();

        Rule(String selector) {
            this.selector = selector;
        }

        Rule add(String property, String value) {
            declarations.add(new Declaration(property, value));
            return this;
        }

        @Override
        public void write(StringBuilder sb, int indent) {
            String pad = "  ".repeat(indent);
            sb.append(pad).append(selector).append(" {\n");
            for (Declaration d : declarations) {
                sb.append(pad).append("  ").append(d.property).append(": ").append(d.value).append(";\n");
            }
            sb.append(pad).append("}\n");
        }
    }

    static class MediaQuery implements Node {
        private final String condition;
        private final List<Node> children = new ArrayList<>();

        MediaQuery(String condition) {
            this.condition = condition;
        }

        MediaQuery add(Node node) {
            children.add(node);
            return this;
        }

        @Override
        public void write(StringBuilder sb, int indent) {
            String pad = "  ".repeat(indent);
            sb.append(pad).append("@media ").append(condition).append(" {\n");
            for (Node child : children) {
                child.write(sb, indent + 1);
            }
            sb.append(pad).append("}\n");
        }
    }

    static class CssDocument {
        private final List<Node> nodes = new ArrayList<>();

        void add(Node node) {
            nodes.add(node);
        }

        String render() {
            StringBuilder sb = new StringBuilder();
            for (Node node : nodes) {
                node.write(sb, 0);
                sb.append("\n");
            }
            return sb.toString();
        }
    }

    static CssDocument build() {
        CssDocument doc = new CssDocument();

        doc.add(new Comment("abstraction-provenance: {\"artifact_sha256\": \"1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257\", \"source_sha256\": \"e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613\", \"target_language\": \"css\"}"));
        doc.add(new Comment("index.html — portiert nach css"));
        doc.add(new Comment("Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html"));
        doc.add(new Comment("auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html"));
        doc.add(new Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

        doc.add(new Comment("Allgemeine Stilrichtlinien"));
        doc.add(new Rule("body")
                .add("font-family", "Arial, sans-serif")
                .add("margin", "0")
                .add("padding", "0")
                .add("background-color", "#f8f8f8")
                .add("color", "#333"));

        doc.add(new Comment("Header-Bereich"));
        doc.add(new Rule(".header-wrapper")
                .add("background-color", "#333")
                .add("color", "white")
                .add("padding", "10px 20px")
                .add("box-shadow", "0 2px 4px rgba(0,0,0,0.1)"));

        doc.add(new Rule(".header")
                .add("display", "flex")
                .add("justify-content", "space-between")
                .add("align-items", "center")
                .add("max-width", "1200px")
                .add("margin", "0 auto"));

        doc.add(new Rule(".headertitle a")
                .add("color", "white")
                .add("text-decoration", "none")
                .add("font-size", "1.5em")
                .add("font-weight", "bold"));

        doc.add(new Rule(".rel a")
                .add("color", "white")
                .add("text-decoration", "none")
                .add("padding", "5px 10px")
                .add("border", "1px solid #555")
                .add("border-radius", "3px")
                .add("transition", "background-color 0.3s"));

        doc.add(new Rule(".rel a:hover")
                .add("background-color", "#555"));

        doc.add(new Comment("Hauptinhalt"));
        doc.add(new Rule(".content-wrapper")
                .add("max-width", "1200px")
                .add("margin", "20px auto")
                .add("padding", "0 20px")
                .add("display", "flex")
                .add("gap", "20px"));

        doc.add(new Comment("Sidebar"));
        doc.add(new Rule(".sidebar")
                .add("width", "250px")
                .add("background-color", "#fff")
                .add("padding", "15px")
                .add("border-radius", "5px")
                .add("box-shadow", "0 1px 3px rgba(0,0,0,0.1)")
                .add("height", "fit-content"));

        doc.add(new Rule(".sidebar h3")
                .add("margin-top", "0")
                .add("color", "#333")
                .add("border-bottom", "1px solid #eee")
                .add("padding-bottom", "5px"));

        doc.add(new Rule(".sidebar ul")
                .add("list-style-type", "none")
                .add("padding-left", "0"));

        doc.add(new Rule(".sidebar li")
                .add("margin", "5px 0"));

        doc.add(new Rule(".sidebar a")
                .add("text-decoration", "none")
                .add("color", "#0066cc"));

        doc.add(new Rule(".sidebar a:hover")
                .add("text-decoration", "underline"));

        doc.add(new Rule(".sidebar .caption")
                .add("font-weight", "bold")
                .add("margin-top", "20px"));

        doc.add(new Comment("Dokumentenbereich"));
        doc.add(new Rule(".document")
                .add("flex", "1")
                .add("background-color", "#fff")
                .add("padding", "20px")
                .add("border-radius", "5px")
                .add("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"));

        doc.add(new Rule(".document h1, .document h2, .document h3")
                .add("color", "#333"));

        doc.add(new Rule(".document p")
                .add("line-height", "1.6"));

        doc.add(new Rule(".document ul")
                .add("line-height", "1.6"));

        doc.add(new Rule(".document a")
                .add("color", "#0066cc")
                .add("text-decoration", "none"));

        doc.add(new Rule(".document a:hover")
                .add("text-decoration", "underline"));

        doc.add(new Rule(".document .headerlink")
                .add("visibility", "hidden")
                .add("font-size", "0.8em")
                .add("margin-left", "5px"));

        doc.add(new Rule(".document h1:hover .headerlink, .document h2:hover .headerlink, .document h3:hover .headerlink")
                .add("visibility", "visible"));

        doc.add(new Comment("Suchbereich in der Sidebar"));
        doc.add(new Rule(".sidebar .search")
                .add("margin-top", "20px"));

        doc.add(new Rule(".sidebar .search input[type=\"text\"]")
                .add("width", "100%")
                .add("padding", "8px")
                .add("margin-top", "5px")
                .add("box-sizing", "border-box")
                .add("border", "1px solid #ccc")
                .add("border-radius", "3px"));

        doc.add(new Rule(".sidebar .search input[type=\"submit\"]")
                .add("width", "100%")
                .add("padding", "8px")
                .add("margin-top", "10px")
                .add("background-color", "#0066cc")
                .add("color", "white")
                .add("border", "none")
                .add("border-radius", "3px")
                .add("cursor", "pointer"));

        doc.add(new Rule(".sidebar .search input[type=\"submit\"]:hover")
                .add("background-color", "#0052a3"));

        doc.add(new Comment("Footer-Bereich"));
        doc.add(new Rule(".footer-wrapper")
                .add("background-color", "#333")
                .add("color", "white")
                .add("padding", "20px 0")
                .add("margin-top", "40px"));

        doc.add(new Rule(".footer")
                .add("max-width", "1200px")
                .add("margin", "0 auto")
                .add("padding", "0 20px")
                .add("display", "flex")
                .add("justify-content", "space-between")
                .add("align-items", "center"));

        doc.add(new Rule(".footer a")
                .add("color", "white")
                .add("text-decoration", "none"));

        doc.add(new Rule(".footer a:hover")
                .add("text-decoration", "underline"));

        doc.add(new Comment("Responsive Design"));
        MediaQuery media = new MediaQuery("(max-width: 768px)");
        media.add(new Rule(".content-wrapper").add("flex-direction", "column"));
        media.add(new Rule(".sidebar").add("width", "100%"));
        media.add(new Rule(".header").add("flex-direction", "column").add("text-align", "center"));
        media.add(new Rule(".rel").add("margin-top", "10px"));
        doc.add(media);

        return doc;
    }

    public static void main(String[] args) throws IOException {
        String outputPath = args.length > 0 ? args[0] : "index.css";
        CssDocument doc = build();
        Files.writeString(Path.of(outputPath), doc.render(), StandardCharsets.UTF_8);
    }
}
