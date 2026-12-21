// abstraction-provenance: {"artifact_sha256": "76ba2d1cb381ace063df1327004d08d09934c66796ba45045b349d8d17c97a1e", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "java"}
// validate_tool_output.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
// auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class ValidateToolOutput {
    private static final String USAGE =
            "usage: ValidateToolOutput [--schema SCHEMA] [--file] [--repair] [--strict] json_input";

    private static final class ValidationException extends Exception {
        ValidationException(String message) {
            super(message);
        }
    }

    private static final class JsonParseException extends Exception {
        JsonParseException(String message) {
            super(message);
        }
    }

    private static final class Arguments {
        String jsonInput;
        String schema;
        boolean file;
        boolean repair = true;
        boolean strict;
    }

    public static void main(String[] args) {
        Arguments arguments;
        try {
            arguments = parseArguments(args);
        } catch (IllegalArgumentException e) {
            System.err.println(e.getMessage());
            System.exit(2);
            return;
        }

        Object schema;
        try {
            schema = new JsonParser(Files.readString(Path.of(arguments.schema), StandardCharsets.UTF_8)).parse();
        } catch (Exception e) {
            System.err.println("Error loading schema: " + e.getMessage());
            System.exit(1);
            return;
        }

        String rawInput;
        try {
            rawInput = arguments.file
                    ? Files.readString(Path.of(arguments.jsonInput), StandardCharsets.UTF_8)
                    : arguments.jsonInput;
        } catch (Exception e) {
            System.err.println("Error loading input: " + e.getMessage());
            System.exit(1);
            return;
        }

        try {
            Object result = parseAndValidate(rawInput, schema, arguments.repair, arguments.strict);
            System.out.println(JsonWriter.pretty(result));
        } catch (ValidationException e) {
            System.err.println("Validation error: " + e.getMessage());
            System.exit(1);
        }
    }

    private static Arguments parseArguments(String[] args) {
        Arguments result = new Arguments();
        List<String> positional = new ArrayList<>();

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];

            if (arg.equals("--schema") || arg.equals("-s")) {
                if (++i >= args.length) {
                    throw new IllegalArgumentException(USAGE + "\nerror: argument " + arg + ": expected one argument");
                }
                result.schema = args[i];
            } else if (arg.startsWith("--schema=")) {
                result.schema = arg.substring("--schema=".length());
            } else if (arg.equals("--file") || arg.equals("-f")) {
                result.file = true;
            } else if (arg.equals("--repair") || arg.equals("-r")) {
                result.repair = true;
            } else if (arg.equals("--strict")) {
                result.strict = true;
            } else if (arg.startsWith("-")) {
                throw new IllegalArgumentException(USAGE + "\nerror: unrecognized arguments: " + arg);
            } else {
                positional.add(arg);
            }
        }

        if (result.schema == null) {
            throw new IllegalArgumentException(USAGE + "\nerror: the following arguments are required: --schema/-s");
        }
        if (positional.size() != 1) {
            throw new IllegalArgumentException(USAGE + "\nerror: expected one json_input argument");
        }
        result.jsonInput = positional.get(0);
        return result;
    }

    private static Object parseAndValidate(String rawInput, Object schemaObject, boolean repair, boolean strict)
            throws ValidationException {
        Object parsed;
        try {
            parsed = new JsonParser(rawInput).parse();
        } catch (JsonParseException firstError) {
            if (!repair) {
                throw new ValidationException(firstError.getMessage());
            }
            try {
                parsed = parseRepairedJson(rawInput);
            } catch (JsonParseException secondError) {
                throw new ValidationException(secondError.getMessage());
            }
        }

        if (!(schemaObject instanceof Map<?, ?>)) {
            throw new ValidationException("Schema must be a JSON object");
        }
        if (!(parsed instanceof Map<?, ?>)) {
            throw new ValidationException("Tool output must be a JSON object");
        }

        Map<?, ?> schema = (Map<?, ?>) schemaObject;
        Object propertiesValue = schema.get("properties");
        Map<?, ?> properties = propertiesValue instanceof Map<?, ?> ? (Map<?, ?>) propertiesValue : Map.of();

        List<?> required = schema.get("required") instanceof List<?>
                ? (List<?>) schema.get("required")
                : List.of();

        Map<?, ?> input = (Map<?, ?>) parsed;
        Map<String, Object> result = new LinkedHashMap<>();

        for (Map.Entry<?, ?> entry : properties.entrySet()) {
            if (!(entry.getKey() instanceof String)) {
                continue;
            }
            String fieldName = (String) entry.getKey();
            Map<?, ?> fieldInfo = entry.getValue() instanceof Map<?, ?>
                    ? (Map<?, ?>) entry.getValue()
                    : Map.of();

            if (input.containsKey(fieldName)) {
                result.put(fieldName, validateField(fieldName, input.get(fieldName), fieldInfo, strict));
            } else if (required.contains(fieldName)) {
                throw new ValidationException("Field required: " + fieldName);
            } else {
                result.put(fieldName, fieldInfo.get("default"));
            }
        }

        return result;
    }

    private static Object validateField(String name, Object value, Map<?, ?> fieldInfo, boolean strict)
            throws ValidationException {
        Object typeValue = fieldInfo.getOrDefault("type", "string");
        String type = String.valueOf(typeValue);

        if (value == null) {
            return null;
        }

        try {
            switch (type) {
                case "string":
                    if (value instanceof String) {
                        return value;
                    }
                    if (!strict) {
                        return String.valueOf(value);
                    }
                    break;
                case "integer":
                    if (value instanceof Number && !(value instanceof Boolean)) {
                        Number number = (Number) value;
                        if (number.doubleValue() == number.longValue()) {
                            return number.longValue();
                        }
                    } else if (!strict && value instanceof String) {
                        return Long.parseLong((String) value);
                    }
                    break;
                case "number":
                    if (value instanceof Number && !(value instanceof Boolean)) {
                        return value;
                    }
                    if (!strict && value instanceof String) {
                        return Double.parseDouble((String) value);
                    }
                    break;
                case "boolean":
                    if (value instanceof Boolean) {
                        return value;
                    }
                    if (!strict && value instanceof Number) {
                        int number = ((Number) value).intValue();
                        if (number == 0 || number == 1) {
                            return number == 1;
                        }
                    }
                    if (!strict && value instanceof String) {
                        String string = ((String) value).trim().toLowerCase();
                        if (List.of("true", "1", "yes", "on", "t", "y").contains(string)) {
                            return true;
                        }
                        if (List.of("false", "0", "no", "off", "f", "n").contains(string)) {
                            return false;
                        }
                    }
                    break;
                case "array":
                    if (value instanceof List<?>) {
                        return value;
                    }
                    break;
                case "object":
                    if (value instanceof Map<?, ?>) {
                        return value;
                    }
                    break;
                default:
                    if (value instanceof String) {
                        return value;
                    }
                    if (!strict) {
                        return String.valueOf(value);
                    }
            }
        } catch (NumberFormatException ignored) {
            // Die Typumwandlung ist fehlgeschlagen; die Validierung meldet darunter den Fehler.
        }

        throw new ValidationException("Invalid type for field '" + name + "': expected " + type);
    }

    private static Object parseRepairedJson(String input) throws JsonParseException {
        boolean inString = false;
        boolean escaped = false;
        int start = -1;
        int depth = 0;

        for (int i = 0; i < input.length(); i++) {
            char c = input.charAt(i);

            if (start < 0) {
                if (c == '{' || c == '[') {
                    start = i;
                    depth = 1;
                }
                continue;
            }

            if (inString) {
                if (escaped) {
                    escaped = false;
                } else if (c == '\\') {
                    escaped = true;
                } else if (c == '"') {
                    inString = false;
                }
                continue;
            }

            if (c == '"') {
                inString = true;
            } else if (c == '{' || c == '[') {
                depth++;
            } else if (c == '}' || c == ']') {
                depth--;
                if (depth == 0) {
                    return new JsonParser(input.substring(start, i + 1)).parse();
                }
            }
        }

        throw new JsonParseException("Unable to repair invalid JSON input");
    }

    private static final class JsonParser {
        private final String text;
        private int position;

        JsonParser(String text) {
            this.text = text;
        }

        Object parse() throws JsonParseException {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (position != text.length()) {
                fail("Unexpected trailing content");
            }
            return value;
        }

        private Object parseValue() throws JsonParseException {
            skipWhitespace();
            if (position >= text.length()) {
                fail("Unexpected end of JSON input");
            }

            char c = text.charAt(position);
            if (c == '{') {
                return parseObject();
            }
            if (c == '[') {
                return parseArray();
            }
            if (c == '"') {
                return parseString();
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
            fail("Unexpected character '" + c + "'");
            return null;
        }

        private Map<String, Object> parseObject() throws JsonParseException {
            position++;
            skipWhitespace();
            Map<String, Object> result = new LinkedHashMap<>();

            if (consume('}')) {
                return result;
            }

            while (true) {
                skipWhitespace();
                if (position >= text.length() || text.charAt(position) != '"') {
                    fail("Expected a quoted object key");
                }
                String key = parseString();
                skipWhitespace();
                expect(':');
                result.put(key, parseValue());
                skipWhitespace();

                if (consume('}')) {
                    return result;
                }
                expect(',');
            }
        }

        private List<Object> parseArray() throws JsonParseException {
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

        private String parseString() throws JsonParseException {
            expect('"');
            StringBuilder result = new StringBuilder();

            while (position < text.length()) {
                char c = text.charAt(position++);
                if (c == '"') {
                    return result.toString();
                }
                if (c == '\\') {
                    if (position >= text.length()) {
                        fail("Unterminated escape sequence");
                    }
                    char escape = text.charAt(position++);
                    switch (escape) {
                        case '"':
                        case '\\':
                        case '/':
                            result.append(escape);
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
                            if (position + 4 > text.length()) {
                                fail("Incomplete Unicode escape");
                            }
                            try {
                                result.append((char) Integer.parseInt(text.substring(position, position + 4), 16));
                            } catch (NumberFormatException e) {
                                fail("Invalid Unicode escape");
                            }
                            position += 4;
                            break;
                        default:
                            fail("Invalid escape sequence");
                    }
                } else {
                    if (c < 0x20) {
                        fail("Unescaped control character in string");
                    }
                    result.append(c);
                }
            }

            fail("Unterminated string");
            return null;
        }

        private Object parseNumber() throws JsonParseException {
            int start = position;

            if (consume('-') && position >= text.length()) {
                fail("Invalid number");
            }

            if (consume('0')) {
                if (position < text.length() && Character.isDigit(text.charAt(position))) {
                    fail("Leading zero in number");
                }
            } else {
                requireDigits();
            }

            boolean decimal = false;
            if (consume('.')) {
                decimal = true;
                requireDigits();
            }

            if (position < text.length() && (text.charAt(position) == 'e' || text.charAt(position) == 'E')) {
                decimal = true;
                position++;
                if (position < text.length() && (text.charAt(position) == '+' || text.charAt(position) == '-')) {
                    position++;
                }
                requireDigits();
            }

            String number = text.substring(start, position);
            try {
                if (!decimal) {
                    return Long.parseLong(number);
                }
                return Double.parseDouble(number);
            } catch (NumberFormatException e) {
                try {
                    return new java.math.BigDecimal(number);
                } catch (NumberFormatException ignored) {
                    fail("Invalid number");
                    return null;
                }
            }
        }

        private void requireDigits() throws JsonParseException {
            int start = position;
            while (position < text.length() && Character.isDigit(text.charAt(position))) {
                position++;
            }
            if (start == position) {
                fail("Expected a digit");
            }
        }

        private Object parseLiteral(String literal, Object value) throws JsonParseException {
            if (!text.startsWith(literal, position)) {
                fail("Invalid literal");
            }
            position += literal.length();
            return value;
        }

        private void skipWhitespace() {
            while (position < text.length()) {
                char c = text.charAt(position);
                if (c == ' ' || c == '\n' || c == '\r' || c == '\t') {
                    position++;
                } else {
                    break;
                }
            }
        }

        private boolean consume(char expected) {
            if (position < text.length() && text.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void expect(char expected) throws JsonParseException {
            if (!consume(expected)) {
                fail("Expected '" + expected + "'");
            }
        }

        private void fail(String message) throws JsonParseException {
            throw new JsonParseException(message + " at position " + position);
        }
    }

    private static final class JsonWriter {
        static String pretty(Object value) {
            StringBuilder out = new StringBuilder();
            write(value, out, 0);
            return out.toString();
        }

        private static void write(Object value, StringBuilder out, int depth) {
            if (value == null) {
                out.append("null");
            } else if (value instanceof String) {
                writeString((String) value, out);
            } else if (value instanceof Boolean || value instanceof Number) {
                out.append(value);
            } else if (value instanceof Map<?, ?>) {
                Map<?, ?> map = (Map<?, ?>) value;
                if (map.isEmpty()) {
                    out.append("{}");
                    return;
                }
                out.append("{\n");
                int index = 0;
                for (Map.Entry<?, ?> entry : map.entrySet()) {
                    indent(out, depth + 1);
                    writeString(String.valueOf(entry.getKey()), out);
                    out.append(": ");
                    write(entry.getValue(), out, depth + 1);
                    if (++index < map.size()) {
                        out.append(',');
                    }
                    out.append('\n');
                }
                indent(out, depth);
                out.append('}');
            } else if (value instanceof List<?>) {
                List<?> list = (List<?>) value;
                if (list.isEmpty()) {
                    out.append("[]");
                    return;
                }
                out.append("[\n");
                for (int i = 0; i < list.size(); i++) {
                    indent(out, depth + 1);
                    write(list.get(i), out, depth + 1);
                    if (i + 1 < list.size()) {
                        out.append(',');
                    }
                    out.append('\n');
                }
                indent(out, depth);
                out.append(']');
            } else {
                writeString(String.valueOf(value), out);
            }
        }

        private static void writeString(String value, StringBuilder out) {
            out.append('"');
            for (int i = 0; i < value.length(); i++) {
                char c = value.charAt(i);
                switch (c) {
                    case '"':
                        out.append("\\\"");
                        break;
                    case '\\':
                        out.append("\\\\");
                        break;
                    case '\b':
                        out.append("\\b");
                        break;
                    case '\f':
                        out.append("\\f");
                        break;
                    case '\n':
                        out.append("\\n");
                        break;
                    case '\r':
                        out.append("\\r");
                        break;
                    case '\t':
                        out.append("\\t");
                        break;
                    default:
                        if (c < 0x20) {
                            out.append(String.format("\\u%04x", (int) c));
                        } else {
                            out.append(c);
                        }
                }
            }
            out.append('"');
        }

        private static void indent(StringBuilder out, int depth) {
            out.append("  ".repeat(depth));
        }
    }
}
