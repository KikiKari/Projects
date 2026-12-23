// abstraction-provenance: {"artifact_sha256": "c8168e9a60bb37ef97bd137ae5671c85e8a8ebeeaefe8baee327fd7ef1ec2b64", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "java"}
// test-agent.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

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
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

public class TestAgent {
    private static final String DEFAULT_PROMPT =
            "Compare recent open-source LLMs in terms of performance, licensing, and practical use.";

    public static void main(String[] args) throws Exception {
        String apiKey = System.getenv("PERPLEXITY_API_KEY");
        if (apiKey == null || apiKey.isEmpty()) {
            System.err.println("PERPLEXITY_API_KEY is required");
            System.exit(1);
            return;
        }

        String prompt = args.length == 0 || args[0].isEmpty() ? DEFAULT_PROMPT : args[0];
        String tmpDir = System.getenv("TMPDIR");
        if (tmpDir == null || tmpDir.isEmpty()) {
            tmpDir = "/tmp";
        }
        Path outputPath = Paths.get(tmpDir, "perplexity-agent-test.json");

        String requestBody = "{\"preset\":\"fast-search\",\"input\":" + quote(prompt) + "}";
        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create("https://api.perplexity.ai/v1/agent"))
                .header("Authorization", "Bearer " + apiKey)
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(requestBody, StandardCharsets.UTF_8))
                .build();

        HttpClient client = HttpClient.newHttpClient();
        HttpResponse<byte[]> response = client.send(request, HttpResponse.BodyHandlers.ofByteArray());
        Files.write(outputPath, response.body());

        System.out.println("agent_http=" + response.statusCode());

        Object parsed = new JsonParser(new String(response.body(), StandardCharsets.UTF_8)).parse();
        if (!(parsed instanceof Map)) {
            throw new IllegalArgumentException("Cannot index " + typeName(parsed) + " with string \"id\"");
        }

        Map<?, ?> responseObject = (Map<?, ?>) parsed;
        List<String> keys = new ArrayList<>();
        for (Object key : responseObject.keySet()) {
            keys.add((String) key);
        }
        Collections.sort(keys);

        Object id = jqDefault(responseObject.get("id"));
        Object status = jqDefault(responseObject.get("status"));
        Object error = jqDefault(responseObject.get("error"));
        Object output = jqDefault(responseObject.get("output"));
        if (output == null) {
            output = new ArrayList<>();
        }
        Object outputCount = jqLength(output);

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("keys", keys);
        summary.put("id", id);
        summary.put("status", status);
        summary.put("output_count", outputCount);
        summary.put("error", error);

        System.out.println(prettyJson(summary, 0));
    }

    private static Object jqDefault(Object value) {
        return value == null || Boolean.FALSE.equals(value) ? null : value;
    }

    private static Object jqLength(Object value) {
        if (value == null) {
            return BigDecimal.ZERO;
        }
        if (value instanceof List) {
            return BigDecimal.valueOf(((List<?>) value).size());
        }
        if (value instanceof Map) {
            return BigDecimal.valueOf(((Map<?, ?>) value).size());
        }
        if (value instanceof String) {
            return BigDecimal.valueOf(((String) value).codePointCount(0, ((String) value).length()));
        }
        if (value instanceof BigDecimal) {
            return ((BigDecimal) value).abs();
        }
        throw new IllegalArgumentException("Cannot get length of " + typeName(value));
    }

    private static String typeName(Object value) {
        if (value == null) {
            return "null";
        }
        if (value instanceof Boolean) {
            return "boolean";
        }
        if (value instanceof BigDecimal) {
            return "number";
        }
        if (value instanceof String) {
            return "string";
        }
        if (value instanceof List) {
            return "array";
        }
        return "object";
    }

    private static String prettyJson(Object value, int indent) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String) {
            return quote((String) value);
        }
        if (value instanceof Boolean) {
            return value.toString();
        }
        if (value instanceof BigDecimal) {
            BigDecimal number = (BigDecimal) value;
            if (number.signum() == 0) {
                return "0";
            }
            return number.stripTrailingZeros().toPlainString();
        }
        if (value instanceof List) {
            List<?> list = (List<?>) value;
            if (list.isEmpty()) {
                return "[]";
            }
            StringBuilder result = new StringBuilder("[\n");
            for (int i = 0; i < list.size(); i++) {
                result.append(spaces(indent + 2))
                        .append(prettyJson(list.get(i), indent + 2));
                if (i + 1 < list.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append(spaces(indent)).append(']').toString();
        }
        if (value instanceof Map) {
            Map<?, ?> map = (Map<?, ?>) value;
            if (map.isEmpty()) {
                return "{}";
            }
            StringBuilder result = new StringBuilder("{\n");
            int index = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                result.append(spaces(indent + 2))
                        .append(quote(String.valueOf(entry.getKey())))
                        .append(": ")
                        .append(prettyJson(entry.getValue(), indent + 2));
                if (++index < map.size()) {
                    result.append(',');
                }
                result.append('\n');
            }
            return result.append(spaces(indent)).append('}').toString();
        }
        throw new IllegalArgumentException("Unsupported JSON value");
    }

    private static String spaces(int count) {
        StringBuilder result = new StringBuilder(count);
        for (int i = 0; i < count; i++) {
            result.append(' ');
        }
        return result.toString();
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
        private final String source;
        private int position;

        JsonParser(String source) {
            this.source = source;
        }

        Object parse() {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (position != source.length()) {
                fail("Unexpected trailing data");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= source.length()) {
                return fail("Unexpected end of input");
            }
            char c = source.charAt(position);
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
                return parseLiteral("true", Boolean.TRUE);
            }
            if (c == 'f') {
                return parseLiteral("false", Boolean.FALSE);
            }
            if (c == 'n') {
                return parseLiteral("null", null);
            }
            if (c == '-' || (c >= '0' && c <= '9')) {
                return parseNumber();
            }
            return fail("Unexpected character");
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> result = new TreeMap<>();
            if (consume('}')) {
                return result;
            }
            while (true) {
                skipWhitespace();
                if (position >= source.length() || source.charAt(position) != '"') {
                    return fail("Expected object key");
                }
                String key = parseString();
                skipWhitespace();
                expect(':');
                Object value = parseValue();
                result.put(key, value);
                skipWhitespace();
                if (consume('}')) {
                    return result;
                }
                expect(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> result = new ArrayList<>();
            if (consume(']')) {
                return result;
            }
            while (true) {
                result.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return result;
                }
                expect(',');
            }
        }

        private String parseString() {
            expect('"');
            StringBuilder result = new StringBuilder();
            while (position < source.length()) {
                char c = source.charAt(position++);
                if (c == '"') {
                    return result.toString();
                }
                if (c == '\\') {
                    if (position >= source.length()) {
                        return fail("Unterminated escape");
                    }
                    char escaped = source.charAt(position++);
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
                            if (position + 4 > source.length()) {
                                return fail("Invalid Unicode escape");
                            }
                            try {
                                result.append((char) Integer.parseInt(source.substring(position, position + 4), 16));
                            } catch (NumberFormatException ex) {
                                return fail("Invalid Unicode escape");
                            }
                            position += 4;
                            break;
                        default:
                            return fail("Invalid escape");
                    }
                } else {
                    if (c < 0x20) {
                        return fail("Unescaped control character");
                    }
                    result.append(c);
                }
            }
            return fail("Unterminated string");
        }

        private Object parseNumber() {
            int start = position;
            if (consume('-') && position >= source.length()) {
                return fail("Invalid number");
            }
            if (consume('0')) {
                if (position < source.length() && Character.isDigit(source.charAt(position))) {
                    return fail("Invalid number");
                }
            } else {
                if (position >= source.length() || source.charAt(position) < '1' || source.charAt(position) > '9') {
                    return fail("Invalid number");
                }
                while (position < source.length() && Character.isDigit(source.charAt(position))) {
                    position++;
                }
            }
            if (consume('.')) {
                int fractionStart = position;
                while (position < source.length() && Character.isDigit(source.charAt(position))) {
                    position++;
                }
                if (fractionStart == position) {
                    return fail("Invalid number");
                }
            }
            if (position < source.length() && (source.charAt(position) == 'e' || source.charAt(position) == 'E')) {
                position++;
                if (position < source.length() && (source.charAt(position) == '+' || source.charAt(position) == '-')) {
                    position++;
                }
                int exponentStart = position;
                while (position < source.length() && Character.isDigit(source.charAt(position))) {
                    position++;
                }
                if (exponentStart == position) {
                    return fail("Invalid number");
                }
            }
            try {
                return new BigDecimal(source.substring(start, position));
            } catch (NumberFormatException ex) {
                return fail("Invalid number");
            }
        }

        private Object parseLiteral(String literal, Object value) {
            if (!source.startsWith(literal, position)) {
                return fail("Invalid value");
            }
            position += literal.length();
            return value;
        }

        private void expect(char expected) {
            skipWhitespace();
            if (!consume(expected)) {
                fail("Expected '" + expected + "'");
            }
        }

        private boolean consume(char expected) {
            if (position < source.length() && source.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (position < source.length()) {
                char c = source.charAt(position);
                if (c == ' ' || c == '\t' || c == '\n' || c == '\r') {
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
}
