// abstraction-provenance: {"artifact_sha256": "8e9348c5de4a94ef9ade43d69c0133c8d03a178ff6d85919646e3636d1cef9a6", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "java"}
// test-contextualized-embeddings.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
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
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TestContextualizedEmbeddings {
    private static final String ENDPOINT =
            "https://api.perplexity.ai/v1/contextualizedembeddings";

    public static void main(String[] args) throws Exception {
        String apiKey = System.getenv("PERPLEXITY_API_KEY");
        if (apiKey == null || apiKey.isEmpty()) {
            System.err.println("PERPLEXITY_API_KEY is required");
            System.exit(1);
        }

        String tmpDir = System.getenv("TMPDIR");
        if (tmpDir == null || tmpDir.isEmpty()) {
            tmpDir = "/tmp";
        }
        Path outputPath = Path.of(tmpDir, "perplexity-contextualized-embeddings-test.json");

        String payload = "{\"input\":[["
                + "\"OpenClaw can route web search through Perplexity.\","
                + "\"The Perplexity MCP server exposes search and reasoning tools.\","
                + "\"Contextualized embeddings improve document chunk retrieval.\""
                + "]],\"model\":\"pplx-embed-context-v1-4b\"}";

        HttpURLConnection connection = (HttpURLConnection) new URL(ENDPOINT).openConnection();
        connection.setRequestMethod("POST");
        connection.setDoOutput(true);
        connection.setRequestProperty("Authorization", "Bearer " + apiKey);
        connection.setRequestProperty("Content-Type", "application/json");

        byte[] requestBody = payload.getBytes(StandardCharsets.UTF_8);
        connection.setFixedLengthStreamingMode(requestBody.length);
        connection.getOutputStream().write(requestBody);

        int statusCode = connection.getResponseCode();
        InputStream responseStream = statusCode >= 400
                ? connection.getErrorStream()
                : connection.getInputStream();
        byte[] responseBody = responseStream == null
                ? new byte[0]
                : readAllBytes(responseStream);
        Files.write(outputPath, responseBody);
        connection.disconnect();

        System.out.println("contextualized_embeddings_http=" + statusCode);

        Object response = new JsonParser(
                new String(responseBody, StandardCharsets.UTF_8)).parse();
        Map<String, Object> result = new LinkedHashMap<>();

        Object keys = new ArrayList<>();
        if (response instanceof Map<?, ?> responseMap) {
            List<String> sortedKeys = new ArrayList<>();
            for (Object key : responseMap.keySet()) {
                sortedKeys.add(String.valueOf(key));
            }
            Collections.sort(sortedKeys);
            keys = sortedKeys;
        }
        result.put("keys", keys);

        Object model = getOrNull(response, "model");
        result.put("model", model);

        Object data = getOrEmptyArray(response, "data");
        result.put("document_count", length(data));

        Object firstChunkCount = 0;
        if (data instanceof List<?> dataList && !dataList.isEmpty()) {
            Object firstItemData = getOrEmptyArray(dataList.get(0), "data");
            firstChunkCount = length(firstItemData);
        }
        result.put("first_chunk_count", firstChunkCount);

        result.put("error", getOrNull(response, "error"));
        System.out.println(toPrettyJson(result, 0));
    }

    private static Object getOrNull(Object value, String key) {
        Object found = value instanceof Map<?, ?> map ? map.get(key) : null;
        return found == null || Boolean.FALSE.equals(found) ? null : found;
    }

    private static Object getOrEmptyArray(Object value, String key) {
        Object found = value instanceof Map<?, ?> map ? map.get(key) : null;
        return found == null || Boolean.FALSE.equals(found) ? new ArrayList<>() : found;
    }

    private static long length(Object value) {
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
        throw new IllegalArgumentException("Cannot get the length of this JSON value");
    }

    private static byte[] readAllBytes(InputStream input) throws IOException {
        try (InputStream stream = input;
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[8192];
            int count;
            while ((count = stream.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
            return output.toByteArray();
        }
    }

    private static String toPrettyJson(Object value, int indent) {
        if (value instanceof Map<?, ?> map) {
            if (map.isEmpty()) {
                return "{}";
            }
            StringBuilder result = new StringBuilder("{\n");
            int index = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                result.append(" ".repeat(indent + 2))
                        .append(quote(String.valueOf(entry.getKey())))
                        .append(": ")
                        .append(toPrettyJson(entry.getValue(), indent + 2));
                if (++index < map.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append(" ".repeat(indent)).append('}').toString();
        }
        if (value instanceof List<?> list) {
            if (list.isEmpty()) {
                return "[]";
            }
            StringBuilder result = new StringBuilder("[\n");
            for (int i = 0; i < list.size(); i++) {
                result.append(" ".repeat(indent + 2))
                        .append(toPrettyJson(list.get(i), indent + 2));
                if (i + 1 < list.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append(" ".repeat(indent)).append(']').toString();
        }
        if (value instanceof String string) {
            return quote(string);
        }
        if (value instanceof BigDecimal number) {
            return number.toString();
        }
        if (value instanceof Boolean booleanValue) {
            return booleanValue ? "true" : "false";
        }
        return "null";
    }

    private static String quote(String value) {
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
                throw error("Unexpected trailing content");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= input.length()) {
                throw error("Expected a JSON value");
            }
            char c = input.charAt(position);
            return switch (c) {
                case '{' -> parseObject();
                case '[' -> parseArray();
                case '"' -> parseString();
                case 't' -> parseLiteral("true", Boolean.TRUE);
                case 'f' -> parseLiteral("false", Boolean.FALSE);
                case 'n' -> parseLiteral("null", null);
                default -> {
                    if (c == '-' || (c >= '0' && c <= '9')) {
                        yield parseNumber();
                    }
                    throw error("Unexpected character");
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
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw error("Expected an object key");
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
            while (position < input.length()) {
                char c = input.charAt(position++);
                if (c == '"') {
                    return result.toString();
                }
                if (c == '\\') {
                    if (position >= input.length()) {
                        throw error("Incomplete string escape");
                    }
                    char escape = input.charAt(position++);
                    switch (escape) {
                        case '"', '\\', '/' -> result.append(escape);
                        case 'b' -> result.append('\b');
                        case 'f' -> result.append('\f');
                        case 'n' -> result.append('\n');
                        case 'r' -> result.append('\r');
                        case 't' -> result.append('\t');
                        case 'u' -> result.append(parseUnicodeEscape());
                        default -> throw error("Invalid string escape");
                    }
                } else {
                    if (c < 0x20) {
                        throw error("Unescaped control character in string");
                    }
                    result.append(c);
                }
            }
            throw error("Unterminated string");
        }

        private char parseUnicodeEscape() {
            if (position + 4 > input.length()) {
                throw error("Incomplete Unicode escape");
            }
            int value = 0;
            for (int i = 0; i < 4; i++) {
                int digit = Character.digit(input.charAt(position++), 16);
                if (digit < 0) {
                    throw error("Invalid Unicode escape");
                }
                value = (value << 4) | digit;
            }
            return (char) value;
        }

        private Object parseNumber() {
            int start = position;
            if (consume('-') && position >= input.length()) {
                throw error("Invalid number");
            }
            if (consume('0')) {
                if (position < input.length() && Character.isDigit(input.charAt(position))) {
                    throw error("Invalid number");
                }
            } else {
                consumeDigits();
            }
            if (consume('.')) {
                int digitsStart = position;
                consumeDigits();
                if (digitsStart == position) {
                    throw error("Invalid number");
                }
            }
            if (consume('e') || consume('E')) {
                if (!consume('+')) {
                    consume('-');
                }
                int digitsStart = position;
                consumeDigits();
                if (digitsStart == position) {
                    throw error("Invalid number");
                }
            }
            try {
                return new BigDecimal(input.substring(start, position));
            } catch (NumberFormatException exception) {
                throw error("Invalid number");
            }
        }

        private void consumeDigits() {
            while (position < input.length()
                    && input.charAt(position) >= '0'
                    && input.charAt(position) <= '9') {
                position++;
            }
        }

        private Object parseLiteral(String literal, Object value) {
            if (!input.startsWith(literal, position)) {
                throw error("Invalid JSON literal");
            }
            position += literal.length();
            return value;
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

        private boolean consume(char expected) {
            if (position < input.length() && input.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void expect(char expected) {
            if (!consume(expected)) {
                throw error("Expected '" + expected + "'");
            }
        }

        private IllegalArgumentException error(String message) {
            return new IllegalArgumentException(message + " at position " + position);
        }
    }
}
