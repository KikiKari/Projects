// abstraction-provenance: {"artifact_sha256": "1aaedb4147699cf1f902c4ee3c696d423f94149a865841519f4cf95fe9890ba0", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "java"}
// websearch-research.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class WebsearchResearch {
    private static final String API_URL = "https://openrouter.ai/api/v1/chat/completions";
    private static final String NO_RESULTS = "Keine Ergebnisse";

    public static void main(String[] args) {
        String query = args.length > 0 ? args[0] : "";
        String outputDir = args.length > 1 ? args[1] : "./research";

        if (query.isEmpty()) {
            System.out.println("Verwendung: WebsearchResearch \"Problem Beschreibung\" [OUTPUT_DIR]");
            System.exit(1);
        }

        try {
            Files.createDirectories(Path.of(outputDir));
            String timestamp = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss", Locale.ROOT));
            String outputFile = outputDir + "/incident_" + timestamp + ".md";

            append(outputFile, "# Incident Research\n");
            append(outputFile, "Datum: " + new java.util.Date() + "\n");
            append(outputFile, "Query: " + query + "\n\n");

            append(outputFile, "## 1. Schnelle Recherche (EXA)\n");
            String exaRequest = "{\"model\":\"openai/gpt-5.6-terra\",\"messages\":[{\"role\":\"user\",\"content\":"
                    + jsonString(query)
                    + "}],\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]}";
            append(outputFile, fetchContent(exaRequest, true) + "\n");

            append(outputFile, "\n---\n");
            append(outputFile, "## 2. Verifizierte Fakten (Perplexity)\n");
            String perplexityRequest = "{\"model\":\"perplexity/sonar:online\",\"messages\":[{\"role\":\"user\",\"content\":"
                    + jsonString(query + " troubleshooting")
                    + "}]}";
            append(outputFile, fetchContent(perplexityRequest, false) + "\n");

            System.out.println("Gespeichert in: " + outputFile);
        } catch (IOException e) {
            System.err.println(e.getMessage());
            System.exit(1);
        }
    }

    private static void append(String file, String text) throws IOException {
        Files.writeString(
                Path.of(file),
                text,
                StandardCharsets.UTF_8,
                StandardOpenOption.CREATE,
                StandardOpenOption.APPEND);
    }

    private static String fetchContent(String requestBody, boolean includeContentType) {
        try {
            HttpRequest.Builder builder = HttpRequest.newBuilder()
                    .uri(URI.create(API_URL))
                    .POST(HttpRequest.BodyPublishers.ofString(requestBody, StandardCharsets.UTF_8));

            String apiKey = System.getenv("OPENROUTER_API_KEY");
            if (apiKey != null && !apiKey.isEmpty()) {
                builder.header("Authorization", "Bearer " + apiKey);
            }
            if (includeContentType) {
                builder.header("Content-Type", "application/json");
            } else {
                builder.header("Content-Type", "application/x-www-form-urlencoded");
            }

            HttpResponse<String> response = HttpClient.newHttpClient().send(
                    builder.build(),
                    HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            return extractContent(response.body());
        } catch (IOException | InterruptedException | RuntimeException e) {
            if (e instanceof InterruptedException) {
                Thread.currentThread().interrupt();
            }
            return NO_RESULTS;
        }
    }

    private static String extractContent(String json) {
        try {
            Object root = new JsonParser(json).parse();
            if (!(root instanceof Map<?, ?> rootMap)) {
                return NO_RESULTS;
            }
            Object choices = rootMap.get("choices");
            if (!(choices instanceof List<?> list) || list.isEmpty()) {
                return NO_RESULTS;
            }
            Object first = list.get(0);
            if (!(first instanceof Map<?, ?> choiceMap)) {
                return NO_RESULTS;
            }
            Object message = choiceMap.get("message");
            if (!(message instanceof Map<?, ?> messageMap)) {
                return NO_RESULTS;
            }
            Object content = messageMap.get("content");
            return content == null ? NO_RESULTS : jqString(content);
        } catch (RuntimeException e) {
            return NO_RESULTS;
        }
    }

    private static String jsonString(String value) {
        StringBuilder result = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"' -> result.append("\\\"");
                case '\\' -> result.append("\\\\");
                case '\b' -> result.append("\\b");
                case '\f' -> result.append("\\f");
                case '\n' -> result.append("\\n");
                case '\r' -> result.append("\\r");
                case '\t' -> result.append("\\t");
                default -> {
                    if (c < 0x20) {
                        result.append(String.format(Locale.ROOT, "\\u%04x", (int) c));
                    } else {
                        result.append(c);
                    }
                }
            }
        }
        return result.append('"').toString();
    }

    private static String jqString(Object value) {
        if (value instanceof String string) {
            return string;
        }
        return jsonStringify(value);
    }

    private static String jsonStringify(Object value) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String string) {
            return jsonString(string);
        }
        if (value instanceof Boolean || value instanceof BigDecimal) {
            return value.toString();
        }
        if (value instanceof List<?> list) {
            StringBuilder result = new StringBuilder("[");
            for (int i = 0; i < list.size(); i++) {
                if (i > 0) {
                    result.append(',');
                }
                result.append(jsonStringify(list.get(i)));
            }
            return result.append(']').toString();
        }
        if (value instanceof Map<?, ?> map) {
            StringBuilder result = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                if (!first) {
                    result.append(',');
                }
                first = false;
                result.append(jsonString(String.valueOf(entry.getKey())))
                        .append(':')
                        .append(jsonStringify(entry.getValue()));
            }
            return result.append('}').toString();
        }
        return String.valueOf(value);
    }

    private static final class JsonParser {
        private final String input;
        private int position;

        private JsonParser(String input) {
            this.input = input;
        }

        private Object parse() {
            Object value = parseValue();
            skipWhitespace();
            if (position != input.length()) {
                throw new IllegalArgumentException("Ungültiges JSON");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= input.length()) {
                throw new IllegalArgumentException("Unerwartetes Ende");
            }
            char c = input.charAt(position);
            return switch (c) {
                case '"' -> parseString();
                case '{' -> parseObject();
                case '[' -> parseArray();
                case 't' -> parseLiteral("true", Boolean.TRUE);
                case 'f' -> parseLiteral("false", Boolean.FALSE);
                case 'n' -> parseLiteral("null", null);
                default -> parseNumber();
            };
        }

        private Map<String, Object> parseObject() {
            position++;
            Map<String, Object> object = new LinkedHashMap<>();
            skipWhitespace();
            if (consume('}')) {
                return object;
            }
            while (true) {
                skipWhitespace();
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw new IllegalArgumentException("Ungültiger JSON-Schlüssel");
                }
                String key = parseString();
                skipWhitespace();
                require(':');
                object.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) {
                    return object;
                }
                require(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            List<Object> array = new ArrayList<>();
            skipWhitespace();
            if (consume(']')) {
                return array;
            }
            while (true) {
                array.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return array;
                }
                require(',');
            }
        }

        private String parseString() {
            require('"');
            StringBuilder result = new StringBuilder();
            while (position < input.length()) {
                char c = input.charAt(position++);
                if (c == '"') {
                    return result.toString();
                }
                if (c != '\\') {
                    if (c < 0x20) {
                        throw new IllegalArgumentException("Ungültiges Zeichen in JSON-Zeichenkette");
                    }
                    result.append(c);
                    continue;
                }
                if (position >= input.length()) {
                    throw new IllegalArgumentException("Unvollständige Escape-Sequenz");
                }
                char escaped = input.charAt(position++);
                switch (escaped) {
                    case '"' -> result.append('"');
                    case '\\' -> result.append('\\');
                    case '/' -> result.append('/');
                    case 'b' -> result.append('\b');
                    case 'f' -> result.append('\f');
                    case 'n' -> result.append('\n');
                    case 'r' -> result.append('\r');
                    case 't' -> result.append('\t');
                    case 'u' -> {
                        if (position + 4 > input.length()) {
                            throw new IllegalArgumentException("Unvollständige Unicode-Sequenz");
                        }
                        result.append((char) Integer.parseInt(input.substring(position, position + 4), 16));
                        position += 4;
                    }
                    default -> throw new IllegalArgumentException("Ungültige Escape-Sequenz");
                }
            }
            throw new IllegalArgumentException("Nicht abgeschlossene JSON-Zeichenkette");
        }

        private Object parseNumber() {
            int start = position;
            if (consume('-') && position >= input.length()) {
                throw new IllegalArgumentException("Ungültige Zahl");
            }
            if (consume('0')) {
                // Führende Null gelesen.
            } else {
                requireDigit();
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }
            if (consume('.')) {
                requireDigit();
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }
            if (consume('e') || consume('E')) {
                if (!consume('+')) {
                    consume('-');
                }
                requireDigit();
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }
            try {
                return new BigDecimal(input.substring(start, position));
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("Ungültige Zahl", e);
            }
        }

        private Object parseLiteral(String literal, Object value) {
            if (!input.startsWith(literal, position)) {
                throw new IllegalArgumentException("Ungültiger JSON-Wert");
            }
            position += literal.length();
            return value;
        }

        private void requireDigit() {
            if (position >= input.length() || !Character.isDigit(input.charAt(position))) {
                throw new IllegalArgumentException("Ziffer erwartet");
            }
            position++;
        }

        private void require(char expected) {
            if (!consume(expected)) {
                throw new IllegalArgumentException("Unerwartetes JSON-Zeichen");
            }
        }

        private boolean consume(char expected) {
            if (position < input.length() && input.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (position < input.length()) {
                char c = input.charAt(position);
                if (c == ' ' || c == '\t' || c == '\n' || c == '\r') {
                    position++;
                } else {
                    return;
                }
            }
        }
    }
}
