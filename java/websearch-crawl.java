// abstraction-provenance: {"artifact_sha256": "33fad9e7ff17aaf691ccf3ff8d6329de04369285a0d56f81ee5301ec5152460c", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "java"}
// websearch-crawl.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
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
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class WebsearchCrawl {
    private static final String API_BASE = "https://api.firecrawl.dev/v1/crawl";

    public static void main(String[] args) {
        if (args.length == 0 || args[0].isEmpty()) {
            System.out.println("Verwendung: WebsearchCrawl <URL> [OUTPUT_DIR]");
            System.exit(1);
        }

        String websiteUrl = args[0];
        String outputDir = args.length > 1 ? args[1] : "./crawled";
        String apiKey = System.getenv("FIRECRAWL_API_KEY");
        if (apiKey == null || apiKey.isEmpty()) {
            apiKey = readApiKeyFromConfig();
        }

        try {
            Files.createDirectories(Path.of(outputDir));
        } catch (IOException ignored) {
            // Entspricht dem fortgesetzten Ablauf nach einem fehlgeschlagenen mkdir.
        }

        System.out.println("Crawling " + websiteUrl + "...");

        HttpClient client = HttpClient.newHttpClient();
        String crawlResponse = sendRequest(
                client,
                HttpRequest.newBuilder(URI.create(API_BASE))
                        .header("Authorization", "Bearer " + apiKey)
                        .header("Content-Type", "application/json")
                        .POST(HttpRequest.BodyPublishers.ofString(
                                "{\"url\":" + jsonQuote(websiteUrl)
                                        + ",\"limit\":100,\"scrapeOptions\":{\"formats\":[\"markdown\"]}}",
                                StandardCharsets.UTF_8))
                        .build());

        Object startJson = parseJson(crawlResponse);
        Object idValue = startJson instanceof Map
                ? ((Map<?, ?>) startJson).get("id")
                : null;
        if (idValue == null || Boolean.FALSE.equals(idValue)) {
            System.out.println("Fehler: Crawl konnte nicht gestartet werden");
            printJsonIfValid(crawlResponse);
            System.exit(1);
        }

        String crawlId = jsonValueAsText(idValue);
        System.out.println("Crawl ID: " + crawlId);

        while (true) {
            String statusResponse = sendRequest(
                    client,
                    HttpRequest.newBuilder(URI.create(API_BASE + "/" + crawlId))
                            .header("Authorization", "Bearer " + apiKey)
                            .GET()
                            .build());

            Object statusJson = parseJson(statusResponse);
            Object statusValue = statusJson instanceof Map
                    ? ((Map<?, ?>) statusJson).get("status")
                    : null;
            String status = statusValue == null || Boolean.FALSE.equals(statusValue)
                    ? "unknown"
                    : jsonValueAsText(statusValue);

            System.out.println("Status: " + status);

            if ("completed".equals(status)) {
                String date = LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
                Path outputFile = Path.of(outputDir, date + "_crawl.json");
                try {
                    Files.writeString(outputFile, statusResponse + System.lineSeparator(), StandardCharsets.UTF_8);
                } catch (IOException ignored) {
                    // Das Shell-Skript meldet den Speicherpfad auch dann, wenn das Schreiben fehlschlägt.
                }
                System.out.println("Gespeichert in " + outputDir);
                break;
            } else if ("failed".equals(status)) {
                System.out.println("Crawl fehlgeschlagen");
                System.exit(1);
            }

            try {
                Thread.sleep(5000);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                return;
            }
        }
    }

    private static String readApiKeyFromConfig() {
        String home = System.getProperty("user.home");
        Path config = Path.of(home, ".openclaw", "openclaw.env");
        try {
            List<String> matchingLines = new ArrayList<>();
            for (String line : Files.readAllLines(config, StandardCharsets.UTF_8)) {
                if (line.contains("OPENROUTER")) {
                    int firstQuote = line.indexOf('"');
                    if (firstQuote < 0) {
                        matchingLines.add(line);
                    } else {
                        int secondQuote = line.indexOf('"', firstQuote + 1);
                        matchingLines.add(secondQuote < 0
                                ? ""
                                : line.substring(firstQuote + 1, secondQuote));
                    }
                }
            }
            return String.join(System.lineSeparator(), matchingLines);
        } catch (IOException e) {
            return "";
        }
    }

    private static String sendRequest(HttpClient client, HttpRequest request) {
        try {
            return client.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8)).body();
        } catch (IOException e) {
            return "";
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return "";
        }
    }

    private static Object parseJson(String text) {
        try {
            return new JsonParser(text).parse();
        } catch (RuntimeException e) {
            return null;
        }
    }

    private static void printJsonIfValid(String text) {
        try {
            Object value = new JsonParser(text).parse();
            System.out.println(prettyJson(value, 0));
        } catch (RuntimeException ignored) {
            // jq gibt bei ungültigem JSON keine JSON-Ausgabe aus.
        }
    }

    private static String jsonValueAsText(Object value) {
        if (value instanceof String) {
            return (String) value;
        }
        if (value instanceof BigDecimal) {
            return ((BigDecimal) value).stripTrailingZeros().toPlainString();
        }
        if (value instanceof Map || value instanceof List) {
            return compactJson(value);
        }
        return String.valueOf(value);
    }

    private static String jsonQuote(String value) {
        StringBuilder out = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"': out.append("\\\""); break;
                case '\\': out.append("\\\\"); break;
                case '\b': out.append("\\b"); break;
                case '\f': out.append("\\f"); break;
                case '\n': out.append("\\n"); break;
                case '\r': out.append("\\r"); break;
                case '\t': out.append("\\t"); break;
                default:
                    if (c < 0x20) {
                        out.append(String.format("\\u%04x", (int) c));
                    } else {
                        out.append(c);
                    }
            }
        }
        return out.append('"').toString();
    }

    private static String compactJson(Object value) {
        if (value == null) return "null";
        if (value instanceof String) return jsonQuote((String) value);
        if (value instanceof Boolean || value instanceof BigDecimal) return value.toString();
        if (value instanceof List) {
            List<?> list = (List<?>) value;
            List<String> parts = new ArrayList<>();
            for (Object item : list) parts.add(compactJson(item));
            return "[" + String.join(",", parts) + "]";
        }
        Map<?, ?> map = (Map<?, ?>) value;
        List<String> parts = new ArrayList<>();
        for (Map.Entry<?, ?> entry : map.entrySet()) {
            parts.add(jsonQuote(String.valueOf(entry.getKey())) + ":" + compactJson(entry.getValue()));
        }
        return "{" + String.join(",", parts) + "}";
    }

    private static String prettyJson(Object value, int depth) {
        if (!(value instanceof Map) && !(value instanceof List)) {
            return compactJson(value);
        }

        String indent = "  ".repeat(depth);
        String childIndent = "  ".repeat(depth + 1);

        if (value instanceof List) {
            List<?> list = (List<?>) value;
            if (list.isEmpty()) return "[]";
            List<String> parts = new ArrayList<>();
            for (Object item : list) {
                parts.add(childIndent + prettyJson(item, depth + 1));
            }
            return "[\n" + String.join(",\n", parts) + "\n" + indent + "]";
        }

        Map<?, ?> map = (Map<?, ?>) value;
        if (map.isEmpty()) return "{}";
        List<String> parts = new ArrayList<>();
        for (Map.Entry<?, ?> entry : map.entrySet()) {
            parts.add(childIndent + jsonQuote(String.valueOf(entry.getKey())) + ": "
                    + prettyJson(entry.getValue(), depth + 1));
        }
        return "{\n" + String.join(",\n", parts) + "\n" + indent + "}";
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
            if (position >= input.length()) throw new IllegalArgumentException("JSON erwartet");
            char c = input.charAt(position);
            if (c == '"') return parseString();
            if (c == '{') return parseObject();
            if (c == '[') return parseArray();
            if (c == 't' && consume("true")) return Boolean.TRUE;
            if (c == 'f' && consume("false")) return Boolean.FALSE;
            if (c == 'n' && consume("null")) return null;
            return parseNumber();
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> result = new LinkedHashMap<>();
            if (take('}')) return result;
            while (true) {
                skipWhitespace();
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw new IllegalArgumentException("Objektschlüssel erwartet");
                }
                String key = parseString();
                skipWhitespace();
                require(':');
                result.put(key, parseValue());
                skipWhitespace();
                if (take('}')) return result;
                require(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> result = new ArrayList<>();
            if (take(']')) return result;
            while (true) {
                result.add(parseValue());
                skipWhitespace();
                if (take(']')) return result;
                require(',');
            }
        }

        private String parseString() {
            require('"');
            StringBuilder result = new StringBuilder();
            while (position < input.length()) {
                char c = input.charAt(position++);
                if (c == '"') return result.toString();
                if (c == '\\') {
                    if (position >= input.length()) throw new IllegalArgumentException("Escape erwartet");
                    char escaped = input.charAt(position++);
                    switch (escaped) {
                        case '"': result.append('"'); break;
                        case '\\': result.append('\\'); break;
                        case '/': result.append('/'); break;
                        case 'b': result.append('\b'); break;
                        case 'f': result.append('\f'); break;
                        case 'n': result.append('\n'); break;
                        case 'r': result.append('\r'); break;
                        case 't': result.append('\t'); break;
                        case 'u':
                            if (position + 4 > input.length()) throw new IllegalArgumentException("Unicode-Escape unvollständig");
                            result.append((char) Integer.parseInt(input.substring(position, position + 4), 16));
                            position += 4;
                            break;
                        default: throw new IllegalArgumentException("Ungültiges Escape");
                    }
                } else {
                    if (c < 0x20) throw new IllegalArgumentException("Steuerzeichen in Zeichenkette");
                    result.append(c);
                }
            }
            throw new IllegalArgumentException("Nicht abgeschlossene Zeichenkette");
        }

        private BigDecimal parseNumber() {
            int start = position;
            if (take('-') && position >= input.length()) throw new IllegalArgumentException("Zahl erwartet");
            if (take('0')) {
                // Führende Null ist nur als einzelne Ziffer zulässig.
            } else {
                if (position >= input.length() || !isDigit(input.charAt(position))) {
                    throw new IllegalArgumentException("Zahl erwartet");
                }
                while (position < input.length() && isDigit(input.charAt(position))) position++;
            }
            if (take('.')) {
                if (position >= input.length() || !isDigit(input.charAt(position))) throw new IllegalArgumentException("Zahl erwartet");
                while (position < input.length() && isDigit(input.charAt(position))) position++;
            }
            if (position < input.length() && (input.charAt(position) == 'e' || input.charAt(position) == 'E')) {
                position++;
                if (position < input.length() && (input.charAt(position) == '+' || input.charAt(position) == '-')) position++;
                if (position >= input.length() || !isDigit(input.charAt(position))) throw new IllegalArgumentException("Exponent erwartet");
                while (position < input.length() && isDigit(input.charAt(position))) position++;
            }
            return new BigDecimal(input.substring(start, position));
        }

        private boolean consume(String value) {
            if (input.startsWith(value, position)) {
                position += value.length();
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (position < input.length()) {
                char c = input.charAt(position);
                if (c == ' ' || c == '\t' || c == '\n' || c == '\r') position++;
                else break;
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
            if (!take(expected)) throw new IllegalArgumentException("Unerwartetes Zeichen");
        }

        private boolean isDigit(char c) {
            return c >= '0' && c <= '9';
        }
    }
}
