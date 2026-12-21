// abstraction-provenance: {"artifact_sha256": "0da06f7d4e3b87f6f140441ea5dd74318df5bd1b4008346718b90bcd06a5b729", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "java"}
// websearch-research.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedWriter;
import java.io.IOException;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class WebSearchResearch {
    private static final String API_URL = "https://openrouter.ai/api/v1/chat/completions";

    public static void main(String[] args) throws Exception {
        String query = args.length > 0 ? args[0] : "";
        String outputDir = args.length > 1 ? args[1] : "./research";

        if (query.isEmpty()) {
            System.out.println("Verwendung: WebSearchResearch \"Problem Beschreibung\" [OUTPUT_DIR]");
            System.exit(1);
        }

        Files.createDirectories(Paths.get(outputDir));

        ZonedDateTime now = ZonedDateTime.now();
        String timestamp = now.format(DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss"));
        String outputFile = outputDir + "/incident_" + timestamp + ".md";
        String openRouterApiKey = System.getenv().getOrDefault("OPENROUTER_API_KEY", "");

        HttpClient client = HttpClient.newHttpClient();

        try (BufferedWriter writer = Files.newBufferedWriter(
                Paths.get(outputFile),
                StandardCharsets.UTF_8)) {
            writer.write("# Incident Research\n");
            writer.write("Datum: " + now.toString() + "\n");
            writer.write("Query: " + query + "\n\n");

            writer.write("## 1. Schnelle Recherche (EXA)\n");
            appendSearchResult(writer, client, openRouterApiKey, query, true);

            writer.write("\n---\n");
            writer.write("## 2. Verifizierte Fakten (Perplexity)\n");
            appendSearchResult(writer, client, openRouterApiKey, query + " troubleshooting", false);
            writer.write("\n");
        }

        System.out.println("Gespeichert in: " + outputFile);
    }

    private static void appendSearchResult(
            BufferedWriter writer,
            HttpClient client,
            String apiKey,
            String query,
            boolean useExa) throws IOException {
        String model = useExa ? "openai/gpt-5.4-mini" : "perplexity/sonar:online";
        String body = "{\"model\":" + jsonString(model)
                + ",\"messages\":[{\"role\":\"user\",\"content\":" + jsonString(query) + "}]";

        if (useExa) {
            body += ",\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]";
        }
        body += "}";

        String contentType = useExa
                ? "application/json"
                : "application/x-www-form-urlencoded";

        try {
            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(API_URL))
                    .header("Authorization", "Bearer " + apiKey)
                    .header("Content-Type", contentType)
                    .POST(HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8))
                    .build();

            HttpResponse<String> response = client.send(
                    request,
                    HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));

            SearchResult result = extractContent(response.body());
            if (result.emit) {
                writer.write(result.content);
                writer.write("\n");
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        } catch (IOException | RuntimeException ignored) {
            // curl und jq geben bei Netzwerk- oder Verarbeitungsfehlern keine Ergebnisse aus.
        }
    }

    private static SearchResult extractContent(String json) {
        try {
            Object root = new JsonParser(json).parse();
            if (!(root instanceof Map)) {
                return SearchResult.silent();
            }

            Object choicesValue = ((Map<?, ?>) root).get("choices");
            if (!(choicesValue instanceof List) || ((List<?>) choicesValue).isEmpty()) {
                return SearchResult.silent();
            }

            Object choice = ((List<?>) choicesValue).get(0);
            if (!(choice instanceof Map)) {
                return SearchResult.silent();
            }

            Object message = ((Map<?, ?>) choice).get("message");
            if (!(message instanceof Map) || !((Map<?, ?>) message).containsKey("content")) {
                return SearchResult.silent();
            }

            Object content = ((Map<?, ?>) message).get("content");
            if (content == null || Boolean.FALSE.equals(content)) {
                return new SearchResult(true, "Keine Ergebnisse");
            }
            if (content instanceof String) {
                return new SearchResult(true, (String) content);
            }
            return new SearchResult(true, compactJson(content));
        } catch (RuntimeException e) {
            return SearchResult.silent();
        }
    }

    private static String jsonString(String value) {
        StringBuilder result = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"':
                    result.append("\\\"");
                    break;
                case '\\':
                    result.append("\\\\");
                    break;
                case '\b':
                    result.append("\\b");
                    break;
                case '\f':
                    result.append("\\f");
                    break;
                case '\n':
                    result.append("\\n");
                    break;
                case '\r':
                    result.append("\\r");
                    break;
                case '\t':
                    result.append("\\t");
                    break;
                default:
                    if (c < 0x20) {
                        result.append(String.format("\\u%04x", (int) c));
                    } else {
                        result.append(c);
                    }
            }
        }
        return result.append('"').toString();
    }

    private static String compactJson(Object value) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String) {
            return jsonString((String) value);
        }
        if (value instanceof JsonNumber) {
            return ((JsonNumber) value).raw;
        }
        if (value instanceof Boolean) {
            return value.toString();
        }
        if (value instanceof List) {
            StringBuilder result = new StringBuilder("[");
            List<?> list = (List<?>) value;
            for (int i = 0; i < list.size(); i++) {
                if (i > 0) {
                    result.append(',');
                }
                result.append(compactJson(list.get(i)));
            }
            return result.append(']').toString();
        }
        if (value instanceof Map) {
            StringBuilder result = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                if (!first) {
                    result.append(',');
                }
                first = false;
                result.append(jsonString(String.valueOf(entry.getKey())))
                        .append(':')
                        .append(compactJson(entry.getValue()));
            }
            return result.append('}').toString();
        }
        return String.valueOf(value);
    }

    private static final class SearchResult {
        final boolean emit;
        final String content;

        SearchResult(boolean emit, String content) {
            this.emit = emit;
            this.content = content;
        }

        static SearchResult silent() {
            return new SearchResult(false, "");
        }
    }

    private static final class JsonNumber {
        final String raw;

        JsonNumber(String raw) {
            this.raw = raw;
        }
    }

    private static final class JsonParser {
        private final String input;
        private int position;

        JsonParser(String input) {
            this.input = input;
        }

        Object parse() {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (position != input.length()) {
                throw new IllegalArgumentException("Unerwarteter Inhalt");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= input.length()) {
                throw new IllegalArgumentException("Unerwartetes Ende");
            }

            char c = input.charAt(position);
            if (c == '"') {
                return parseString();
            }
            if (c == '{') {
                return parseObject();
            }
            if (c == '[') {
                return parseArray();
            }
            if (c == 't') {
                consumeLiteral("true");
                return Boolean.TRUE;
            }
            if (c == 'f') {
                consumeLiteral("false");
                return Boolean.FALSE;
            }
            if (c == 'n') {
                consumeLiteral("null");
                return null;
            }
            if (c == '-' || (c >= '0' && c <= '9')) {
                return parseNumber();
            }
            throw new IllegalArgumentException("Ungültiger JSON-Wert");
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> result = new LinkedHashMap<>();
            if (take('}')) {
                return result;
            }

            while (true) {
                skipWhitespace();
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw new IllegalArgumentException("JSON-Schlüssel erwartet");
                }
                String key = parseString();
                skipWhitespace();
                require(':');
                result.put(key, parseValue());
                skipWhitespace();
                if (take('}')) {
                    return result;
                }
                require(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> result = new ArrayList<>();
            if (take(']')) {
                return result;
            }

            while (true) {
                result.add(parseValue());
                skipWhitespace();
                if (take(']')) {
                    return result;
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
                        throw new IllegalArgumentException("Ungültiges Zeichen in JSON-String");
                    }
                    result.append(c);
                    continue;
                }
                if (position >= input.length()) {
                    throw new IllegalArgumentException("Ungültige Escape-Sequenz");
                }
                char escaped = input.charAt(position++);
                switch (escaped) {
                    case '"':
                    case '\\':
                    case '/':
                        result.append(escaped);
                        break;
                    case 'b':
                        result.append('\b');
                        break;
                    case 'f':
                        result.append('\f');
                        break;
                    case 'n':
                        result.append('\n');
                        break;
                    case 'r':
                        result.append('\r');
                        break;
                    case 't':
                        result.append('\t');
                        break;
                    case 'u':
                        if (position + 4 > input.length()) {
                            throw new IllegalArgumentException("Ungültige Unicode-Escape-Sequenz");
                        }
                        try {
                            result.append((char) Integer.parseInt(input.substring(position, position + 4), 16));
                        } catch (NumberFormatException e) {
                            throw new IllegalArgumentException("Ungültige Unicode-Escape-Sequenz");
                        }
                        position += 4;
                        break;
                    default:
                        throw new IllegalArgumentException("Ungültige Escape-Sequenz");
                }
            }
            throw new IllegalArgumentException("Nicht abgeschlossener JSON-String");
        }

        private JsonNumber parseNumber() {
            int start = position;
            if (take('-') && position >= input.length()) {
                throw new IllegalArgumentException("Ungültige Zahl");
            }

            if (take('0')) {
                if (position < input.length() && Character.isDigit(input.charAt(position))) {
                    throw new IllegalArgumentException("Ungültige Zahl");
                }
            } else {
                requireDigits();
            }

            if (take('.')) {
                requireDigits();
            }
            if (take('e') || take('E')) {
                if (!take('+')) {
                    take('-');
                }
                requireDigits();
            }

            String raw = input.substring(start, position);
            new BigDecimal(raw);
            return new JsonNumber(raw);
        }

        private void requireDigits() {
            int start = position;
            while (position < input.length() && input.charAt(position) >= '0' && input.charAt(position) <= '9') {
                position++;
            }
            if (start == position) {
                throw new IllegalArgumentException("Ziffer erwartet");
            }
        }

        private void consumeLiteral(String literal) {
            if (!input.startsWith(literal, position)) {
                throw new IllegalArgumentException("Ungültiger JSON-Wert");
            }
            position += literal.length();
        }

        private void skipWhitespace() {
            while (position < input.length()) {
                char c = input.charAt(position);
                if (c == ' ' || c == '\n' || c == '\r' || c == '\t') {
                    position++;
                } else {
                    break;
                }
            }
        }

        private boolean take(char expected) {
            if (position < input.length() && input.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void require(char expected) {
            if (!take(expected)) {
                throw new IllegalArgumentException("Unerwartetes JSON-Zeichen");
            }
        }
    }
}
