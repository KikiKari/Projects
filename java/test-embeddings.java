// abstraction-provenance: {"artifact_sha256": "5827c06a77f0a95b94d16a02d19e314811fb458e75c631561ced5cfc3918aa6a", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "java"}
// test-embeddings.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.math.BigDecimal;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TestEmbeddings {
    private static final String PAYLOAD = """
            {
              "input": [
                "Scientists explore the universe driven by curiosity.",
                "Curiosity compels us to seek explanations, not just observations.",
                "Historical discoveries began with curious questions.",
                "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
                "Philosophy examines the nature of curiosity."
              ],
              "model": "pplx-embed-v1-4b"
            }
            """;

    public static void main(String[] args) throws Exception {
        String apiKey = System.getenv("PERPLEXITY_API_KEY");
        if (apiKey == null || apiKey.isEmpty()) {
            throw new IllegalStateException("PERPLEXITY_API_KEY is required");
        }

        String tempDir = System.getenv("TMPDIR");
        if (tempDir == null || tempDir.isEmpty()) {
            tempDir = "/tmp";
        }
        Path output = Path.of(tempDir, "perplexity-embeddings-test.json");

        HttpURLConnection connection =
                (HttpURLConnection) new URL("https://api.perplexity.ai/v1/embeddings").openConnection();
        connection.setRequestMethod("POST");
        connection.setDoOutput(true);
        connection.setRequestProperty("Authorization", "Bearer " + apiKey);
        connection.setRequestProperty("Content-Type", "application/json");
        byte[] requestBody = PAYLOAD.getBytes(StandardCharsets.UTF_8);
        connection.setFixedLengthStreamingMode(requestBody.length);

        byte[] responseBody;
        int status;
        try {
            connection.getOutputStream().write(requestBody);
            status = connection.getResponseCode();
            InputStream responseStream = status >= 400
                    ? connection.getErrorStream()
                    : connection.getInputStream();
            responseBody = responseStream == null ? new byte[0] : readAll(responseStream);
        } finally {
            connection.disconnect();
        }

        Files.write(output, responseBody);
        System.out.println("embeddings_http=" + status);

        Object parsed = new JsonParser(new String(responseBody, StandardCharsets.UTF_8)).parse();
        if (!(parsed instanceof Map<?, ?> response)) {
            throw new IllegalArgumentException("Expected a JSON object response");
        }

        List<String> keys = new ArrayList<>();
        for (Object key : response.keySet()) {
            keys.add((String) key);
        }
        keys.sort(Comparator.naturalOrder());

        Object data = jqDefault(response.get("data"), new ArrayList<>());
        Object itemCount = jqLength(data);
        Object first = data instanceof List<?> list && !list.isEmpty() ? list.get(0) : null;
        Object embedding = first instanceof Map<?, ?> item
                ? jqDefault(item.get("embedding"), new ArrayList<>())
                : new ArrayList<>();
        Object firstDim = jqLength(embedding);

        LinkedHashMap<String, Object> result = new LinkedHashMap<>();
        result.put("keys", keys);
        result.put("model", jqDefault(response.get("model"), null));
        result.put("item_count", itemCount);
        result.put("first_dim", firstDim);
        result.put("error", jqDefault(response.get("error"), null));

        System.out.println(JsonWriter.pretty(result));
    }

    private static byte[] readAll(InputStream input) throws IOException {
        try (InputStream stream = input; ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[8192];
            int count;
            while ((count = stream.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
            return output.toByteArray();
        }
    }

    private static Object jqDefault(Object value, Object fallback) {
        return value == null || Boolean.FALSE.equals(value) ? fallback : value;
    }

    private static Object jqLength(Object value) {
        if (value == null) {
            return 0;
        }
        if (value instanceof List<?> list) {
            return list.size();
        }
        if (value instanceof Map<?, ?> map) {
            return map.size();
        }
        if (value instanceof String string) {
            return string.codePointCount(0, string.length());
        }
        if (value instanceof NumberValue number) {
            return number.value.abs();
        }
        throw new IllegalArgumentException("Cannot get the length of this JSON value");
    }

    private static final class NumberValue {
        private final String source;
        private final BigDecimal value;

        private NumberValue(String source) {
            this.source = source;
            this.value = new BigDecimal(source);
        }
    }

    private static final class JsonParser {
        private final String text;
        private int position;

        private JsonParser(String text) {
            this.text = text;
        }

        private Object parse() {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (position != text.length()) {
                fail("Unexpected trailing content");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= text.length()) {
                return fail("Unexpected end of JSON input");
            }

            char current = text.charAt(position);
            return switch (current) {
                case '{' -> parseObject();
                case '[' -> parseArray();
                case '"' -> parseString();
                case 't' -> parseLiteral("true", Boolean.TRUE);
                case 'f' -> parseLiteral("false", Boolean.FALSE);
                case 'n' -> parseLiteral("null", null);
                default -> {
                    if (current == '-' || (current >= '0' && current <= '9')) {
                        yield parseNumber();
                    }
                    yield fail("Unexpected character");
                }
            };
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> object = new LinkedHashMap<>();
            if (consume('}')) {
                return object;
            }

            while (true) {
                skipWhitespace();
                if (position >= text.length() || text.charAt(position) != '"') {
                    return fail("Expected an object key");
                }
                String key = parseString();
                skipWhitespace();
                expect(':');
                object.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) {
                    return object;
                }
                expect(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> array = new ArrayList<>();
            if (consume(']')) {
                return array;
            }

            while (true) {
                array.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return array;
                }
                expect(',');
            }
        }

        private String parseString() {
            expect('"');
            StringBuilder result = new StringBuilder();
            while (position < text.length()) {
                char current = text.charAt(position++);
                if (current == '"') {
                    return result.toString();
                }
                if (current == '\\') {
                    if (position >= text.length()) {
                        return fail("Incomplete escape sequence");
                    }
                    char escape = text.charAt(position++);
                    switch (escape) {
                        case '"', '\\', '/' -> result.append(escape);
                        case 'b' -> result.append('\b');
                        case 'f' -> result.append('\f');
                        case 'n' -> result.append('\n');
                        case 'r' -> result.append('\r');
                        case 't' -> result.append('\t');
                        case 'u' -> result.append(parseUnicodeEscape());
                        default -> {
                            return fail("Invalid escape sequence");
                        }
                    }
                } else {
                    if (current < 0x20) {
                        return fail("Unescaped control character");
                    }
                    result.append(current);
                }
            }
            return fail("Unterminated string");
        }

        private char parseUnicodeEscape() {
            if (position + 4 > text.length()) {
                return fail("Incomplete Unicode escape");
            }
            int value = 0;
            for (int i = 0; i < 4; i++) {
                int digit = Character.digit(text.charAt(position++), 16);
                if (digit < 0) {
                    return fail("Invalid Unicode escape");
                }
                value = (value << 4) | digit;
            }
            return (char) value;
        }

        private NumberValue parseNumber() {
            int start = position;
            consume('-');
            if (consume('0')) {
                if (position < text.length() && Character.isDigit(text.charAt(position))) {
                    return fail("Leading zero in number");
                }
            } else {
                consumeDigits(true);
            }
            if (consume('.')) {
                consumeDigits(true);
            }
            if (consume('e') || consume('E')) {
                if (!consume('+')) {
                    consume('-');
                }
                consumeDigits(true);
            }
            String source = text.substring(start, position);
            try {
                return new NumberValue(source);
            } catch (NumberFormatException exception) {
                return fail("Invalid number");
            }
        }

        private void consumeDigits(boolean required) {
            int start = position;
            while (position < text.length() && text.charAt(position) >= '0' && text.charAt(position) <= '9') {
                position++;
            }
            if (required && start == position) {
                fail("Expected a digit");
            }
        }

        private Object parseLiteral(String literal, Object value) {
            if (!text.startsWith(literal, position)) {
                return fail("Invalid literal");
            }
            position += literal.length();
            return value;
        }

        private boolean consume(char expected) {
            if (position < text.length() && text.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void expect(char expected) {
            if (!consume(expected)) {
                fail("Expected '" + expected + "'");
            }
        }

        private void skipWhitespace() {
            while (position < text.length()) {
                char current = text.charAt(position);
                if (current == ' ' || current == '\n' || current == '\r' || current == '\t') {
                    position++;
                } else {
                    break;
                }
            }
        }

        private <T> T fail(String message) {
            throw new IllegalArgumentException(message + " at position " + position);
        }
    }

    private static final class JsonWriter {
        private static String pretty(Object value) {
            StringBuilder output = new StringBuilder();
            append(value, output, 0);
            return output.toString();
        }

        private static void append(Object value, StringBuilder output, int depth) {
            if (value == null) {
                output.append("null");
            } else if (value instanceof String string) {
                appendString(string, output);
            } else if (value instanceof NumberValue number) {
                output.append(number.source);
            } else if (value instanceof BigDecimal number) {
                output.append(number.toPlainString());
            } else if (value instanceof Number || value instanceof Boolean) {
                output.append(value);
            } else if (value instanceof List<?> list) {
                appendArray(list, output, depth);
            } else if (value instanceof Map<?, ?> map) {
                appendObject(map, output, depth);
            } else {
                throw new IllegalArgumentException("Unsupported JSON value");
            }
        }

        private static void appendArray(List<?> list, StringBuilder output, int depth) {
            if (list.isEmpty()) {
                output.append("[]");
                return;
            }
            output.append("[\n");
            for (int i = 0; i < list.size(); i++) {
                indent(output, depth + 1);
                append(list.get(i), output, depth + 1);
                if (i + 1 < list.size()) {
                    output.append(',');
                }
                output.append('\n');
            }
            indent(output, depth);
            output.append(']');
        }

        private static void appendObject(Map<?, ?> map, StringBuilder output, int depth) {
            if (map.isEmpty()) {
                output.append("{}");
                return;
            }
            output.append("{\n");
            int index = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                indent(output, depth + 1);
                appendString((String) entry.getKey(), output);
                output.append(": ");
                append(entry.getValue(), output, depth + 1);
                if (++index < map.size()) {
                    output.append(',');
                }
                output.append('\n');
            }
            indent(output, depth);
            output.append('}');
        }

        private static void appendString(String value, StringBuilder output) {
            output.append('"');
            for (int i = 0; i < value.length(); i++) {
                char character = value.charAt(i);
                switch (character) {
                    case '"' -> output.append("\\\"");
                    case '\\' -> output.append("\\\\");
                    case '\b' -> output.append("\\b");
                    case '\f' -> output.append("\\f");
                    case '\n' -> output.append("\\n");
                    case '\r' -> output.append("\\r");
                    case '\t' -> output.append("\\t");
                    default -> {
                        if (character < 0x20) {
                            output.append(String.format("\\u%04x", (int) character));
                        } else {
                            output.append(character);
                        }
                    }
                }
            }
            output.append('"');
        }

        private static void indent(StringBuilder output, int depth) {
            output.append("  ".repeat(depth));
        }
    }
}
