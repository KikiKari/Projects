// abstraction-provenance: {"artifact_sha256": "bf3c7d5bb905e906e8c16ed635426f19108b66c4121dd32eb7647b8dd7804a85", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "java"}
// index-erFv57XC.css — portiert nach java
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public final class CssDocumentGenerator {
    private sealed interface CssNode permits Raw, Block {
        void appendTo(StringBuilder output);
    }

    private record Raw(String text) implements CssNode {
        @Override
        public void appendTo(StringBuilder output) {
            output.append(text);
        }
    }

    private record Block(String header, List<CssNode> children) implements CssNode {
        @Override
        public void appendTo(StringBuilder output) {
            output.append(header).append('{');
            for (CssNode child : children) {
                child.appendTo(output);
            }
            output.append('}');
        }
    }

    private static final class Parser {
        private final String css;
        private int position;

        private Parser(String css) {
            this.css = css;
        }

        private List<CssNode> parse() {
            List<CssNode> nodes = parseNodes(false);
            if (position != css.length()) {
                throw new IllegalArgumentException("Unerwartetes Ende beim Parsen des CSS-Dokuments.");
            }
            return nodes;
        }

        private List<CssNode> parseNodes(boolean insideBlock) {
            List<CssNode> nodes = new ArrayList<>();
            int segmentStart = position;
            int parentheses = 0;
            int brackets = 0;
            char quote = 0;

            while (position < css.length()) {
                char current = css.charAt(position);

                if (quote != 0) {
                    if (current == '\\' && position + 1 < css.length()) {
                        position += 2;
                        continue;
                    }
                    if (current == quote) {
                        quote = 0;
                    }
                    position++;
                    continue;
                }

                if (current == '\\' && position + 1 < css.length()) {
                    position += 2;
                    continue;
                }

                if (current == '"' || current == '\'') {
                    quote = current;
                    position++;
                    continue;
                }

                if (current == '(') {
                    parentheses++;
                    position++;
                    continue;
                }
                if (current == ')' && parentheses > 0) {
                    parentheses--;
                    position++;
                    continue;
                }
                if (current == '[') {
                    brackets++;
                    position++;
                    continue;
                }
                if (current == ']' && brackets > 0) {
                    brackets--;
                    position++;
                    continue;
                }

                if (parentheses == 0 && brackets == 0) {
                    if (current == ';') {
                        position++;
                        nodes.add(new Raw(css.substring(segmentStart, position)));
                        segmentStart = position;
                        continue;
                    }

                    if (current == '{') {
                        String header = css.substring(segmentStart, position);
                        position++;
                        nodes.add(new Block(header, parseNodes(true)));
                        segmentStart = position;
                        continue;
                    }

                    if (current == '}') {
                        if (!insideBlock) {
                            throw new IllegalArgumentException("Unerwartete schliessende Klammer im CSS-Dokument.");
                        }
                        if (segmentStart < position) {
                            nodes.add(new Raw(css.substring(segmentStart, position)));
                        }
                        position++;
                        return nodes;
                    }
                }

                position++;
            }

            if (insideBlock) {
                throw new IllegalArgumentException("Nicht geschlossener CSS-Block.");
            }
            if (segmentStart < position) {
                nodes.add(new Raw(css.substring(segmentStart, position)));
            }
            return nodes;
        }
    }

    private static String generateDocument(String source) {
        List<CssNode> document = new Parser(source).parse();
        StringBuilder output = new StringBuilder(source.length());
        for (CssNode node : document) {
            node.appendTo(output);
        }
        return output.toString();
    }

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            throw new IllegalArgumentException("Aufruf: java CssDocumentGenerator <Ausgabedatei>");
        }

        Path sourcePath = Path.of("index-erFv57XC.css");
        String source = Files.readString(sourcePath, StandardCharsets.UTF_8);
        String generated = generateDocument(source);
        Files.writeString(Path.of(args[0]), generated, StandardCharsets.UTF_8);
    }
}
