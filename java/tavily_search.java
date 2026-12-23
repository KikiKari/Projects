// abstraction-provenance: {"artifact_sha256": "679ef6e927e552cd73bc53cf5b67b774ef6de355bc5a55f3a5c4a2d7ffcbd08f", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "java"}
// tavily_search.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TavilySearch {
    private static final String DESCRIPTION = "Tavily AI Search - Optimized search for LLMs";
    private static final String EXAMPLES =
            "Examples:\n" +
            "  # Basic search\n" +
            "  TavilySearch \"What is quantum computing?\"\n" +
            "\n" +
            "  # Advanced search with more results\n" +
            "  TavilySearch \"Climate change solutions\" --depth advanced --max-results 10\n" +
            "\n" +
            "  # News-focused search\n" +
            "  TavilySearch \"AI developments\" --topic news\n" +
            "\n" +
            "  # Domain filtering\n" +
            "  TavilySearch \"Python tutorials\" --include-domains python.org --exclude-domains w3schools.com\n" +
            "\n" +
            "  # Include images in results\n" +
            "  TavilySearch \"Eiffel Tower\" --images\n" +
            "\n" +
            "Environment Variables:\n" +
            "  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)";

    public static Map<String, Object> search(
            String query,
            String apiKey,
            String searchDepth,
            String topic,
            int maxResults,
            boolean includeAnswer,
            boolean includeRawContent,
            boolean includeImages,
            List<String> includeDomains,
            List<String> excludeDomains) {

        if (apiKey == null || apiKey.isEmpty()) {
            Map<String, Object> error = new LinkedHashMap<>();
            error.put("error", "Tavily API key required. Get one at https://tavily.com");
            error.put("setup_instructions", "Set TAVILY_API_KEY environment variable or pass --api-key");
            return error;
        }

        try {
            Map<String, Object> params = new LinkedHashMap<>();
            params.put("api_key", apiKey);
            params.put("query", query);
            params.put("search_depth", searchDepth);
            params.put("topic", topic);
            params.put("max_results", maxResults);
            params.put("include_answer", includeAnswer);
            params.put("include_raw_content", includeRawContent);
            params.put("include_images", includeImages);
            if (includeDomains != null && !includeDomains.isEmpty()) {
                params.put("include_domains", includeDomains);
            }
            if (excludeDomains != null && !excludeDomains.isEmpty()) {
                params.put("exclude_domains", excludeDomains);
            }

            HttpClient client = HttpClient.newBuilder()
                    .connectTimeout(Duration.ofSeconds(30))
                    .build();
            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create("https://api.tavily.com/search"))
                    .timeout(Duration.ofSeconds(120))
                    .header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(toJson(params, 0)))
                    .build();

            HttpResponse<String> httpResponse = client.send(request, HttpResponse.BodyHandlers.ofString());
            if (httpResponse.statusCode() < 200 || httpResponse.statusCode() >= 300) {
                throw new IOException("HTTP " + httpResponse.statusCode() + ": " + httpResponse.body());
            }

            Object parsed = new JsonParser(httpResponse.body()).parse();
            if (!(parsed instanceof Map)) {
                throw new IOException("Invalid JSON response from Tavily");
            }

            Map<?, ?> response = (Map<?, ?>) parsed;
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("success", true);
            result.put("query", query);
            result.put("answer", response.get("answer"));
            result.put("results", response.containsKey("results") ? response.get("results") : new ArrayList<>());
            result.put("images", response.containsKey("images") ? response.get("images") : new ArrayList<>());
            result.put("response_time", response.get("response_time"));
            result.put("usage", response.containsKey("usage") ? response.get("usage") : new LinkedHashMap<>());
            return result;
        } catch (Exception e) {
            Map<String, Object> error = new LinkedHashMap<>();
            error.put("error", e.getMessage() == null ? e.toString() : e.getMessage());
            error.put("query", query);
            return error;
        }
    }

    public static Map<String, Object> search(
            String query,
            String apiKey,
            String searchDepth,
            String topic,
            int maxResults,
            boolean includeAnswer,
            boolean includeRawContent,
            boolean includeImages) {
        return search(query, apiKey, searchDepth, topic, maxResults, includeAnswer,
                includeRawContent, includeImages, null, null);
    }

    public static void main(String[] args) {
        Arguments parsed;
        try {
            parsed = parseArguments(args);
        } catch (IllegalArgumentException e) {
            System.err.println("TavilySearch: error: " + e.getMessage());
            System.err.println("Try 'TavilySearch --help' for more information.");
            System.exit(2);
            return;
        }

        if (parsed.help) {
            printHelp();
            return;
        }

        String apiKey = parsed.apiKey;
        if (apiKey == null || apiKey.isEmpty()) {
            apiKey = System.getenv("TAVILY_API_KEY");
        }

        Map<String, Object> result = search(
                parsed.query,
                apiKey,
                parsed.depth,
                parsed.topic,
                parsed.maxResults,
                !parsed.noAnswer,
                parsed.rawContent,
                parsed.images,
                parsed.includeDomains,
                parsed.excludeDomains);

        if (parsed.json) {
            System.out.println(toJson(result, 2));
            return;
        }

        if (result.containsKey("error")) {
            System.err.println("Error: " + result.get("error"));
            if (result.containsKey("install_command")) {
                System.err.println("\nTo install: " + result.get("install_command"));
            }
            if (result.containsKey("setup_instructions")) {
                System.err.println("\nSetup: " + result.get("setup_instructions"));
            }
            System.exit(1);
            return;
        }

        System.out.println("Query: " + result.get("query"));
        System.out.println("Response time: " +
                (result.get("response_time") == null ? "N/A" : result.get("response_time")) + "s");

        Object usageValue = result.get("usage");
        Object credits = usageValue instanceof Map ? ((Map<?, ?>) usageValue).get("credits") : null;
        System.out.println("Credits used: " + (credits == null ? "N/A" : credits));
        System.out.println();

        Object answer = result.get("answer");
        if (isTruthy(answer)) {
            System.out.println("=== AI ANSWER ===");
            System.out.println(answer);
            System.out.println();
        }

        Object resultsValue = result.get("results");
        if (isTruthy(resultsValue)) {
            System.out.println("=== RESULTS ===");
            if (resultsValue instanceof Iterable) {
                int index = 1;
                for (Object item : (Iterable<?>) resultsValue) {
                    if (!(item instanceof Map)) {
                        index++;
                        continue;
                    }
                    Map<?, ?> entry = (Map<?, ?>) item;
                    System.out.println("\n" + index + ". " +
                            (entry.containsKey("title") ? entry.get("title") : "No title"));
                    System.out.println("   URL: " +
                            (entry.containsKey("url") ? entry.get("url") : "N/A"));

                    Object score = entry.get("score");
                    String formattedScore;
                    if (score instanceof Number) {
                        formattedScore = String.format(java.util.Locale.ROOT, "%.3f",
                                ((Number) score).doubleValue());
                    } else {
                        formattedScore = score == null && !entry.containsKey("score")
                                ? "N/A" : String.valueOf(score);
                    }
                    System.out.println("   Score: " + formattedScore);

                    Object contentValue = entry.get("content");
                    if (isTruthy(contentValue)) {
                        String content = String.valueOf(contentValue);
                        if (content.length() > 200) {
                            content = content.substring(0, 200) + "...";
                        }
                        System.out.println("   " + content);
                    }
                    index++;
                }
            }
        }

        Object imagesValue = result.get("images");
        if (imagesValue instanceof List && !((List<?>) imagesValue).isEmpty()) {
            List<?> images = (List<?>) imagesValue;
            System.out.println("\n=== IMAGES (" + images.size() + ") ===");
            for (int i = 0; i < Math.min(5, images.size()); i++) {
                System.out.println("   " + images.get(i));
            }
        }
    }

    private static boolean isTruthy(Object value) {
        if (value == null) {
            return false;
        }
        if (value instanceof Boolean) {
            return (Boolean) value;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue() != 0.0;
        }
        if (value instanceof CharSequence) {
            return ((CharSequence) value).length() > 0;
        }
        if (value instanceof List) {
            return !((List<?>) value).isEmpty();
        }
        if (value instanceof Map) {
            return !((Map<?, ?>) value).isEmpty();
        }
        return true;
    }

    private static final class Arguments {
        String query;
        String apiKey;
        String depth = "basic";
        String topic = "general";
        int maxResults = 5;
        boolean noAnswer;
        boolean rawContent;
        boolean images;
        boolean json;
        boolean help;
        List<String> includeDomains;
        List<String> excludeDomains;
    }

    private static Arguments parseArguments(String[] args) {
        Arguments result = new Arguments();
        List<String> positional = new ArrayList<>();

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];

            if ("--help".equals(arg) || "-h".equals(arg)) {
                result.help = true;
            } else if ("--no-answer".equals(arg)) {
                result.noAnswer = true;
            } else if ("--raw-content".equals(arg)) {
                result.rawContent = true;
            } else if ("--images".equals(arg)) {
                result.images = true;
            } else if ("--json".equals(arg)) {
                result.json = true;
            } else if ("--api-key".equals(arg)) {
                result.apiKey = requireValue(args, ++i, arg);
            } else if ("--depth".equals(arg)) {
                result.depth = requireValue(args, ++i, arg);
                if (!"basic".equals(result.depth) && !"advanced".equals(result.depth)) {
                    throw new IllegalArgumentException("argument --depth: invalid choice: '" +
                            result.depth + "' (choose from 'basic', 'advanced')");
                }
            } else if ("--topic".equals(arg)) {
                result.topic = requireValue(args, ++i, arg);
                if (!"general".equals(result.topic) && !"news".equals(result.topic)) {
                    throw new IllegalArgumentException("argument --topic: invalid choice: '" +
                            result.topic + "' (choose from 'general', 'news')");
                }
            } else if ("--max-results".equals(arg)) {
                String value = requireValue(args, ++i, arg);
                try {
                    result.maxResults = Integer.parseInt(value);
                } catch (NumberFormatException e) {
                    throw new IllegalArgumentException("argument --max-results: invalid int value: '" + value + "'");
                }
            } else if ("--include-domains".equals(arg)) {
                result.includeDomains = collectValues(args, i + 1, arg);
                i += result.includeDomains.size();
            } else if ("--exclude-domains".equals(arg)) {
                result.excludeDomains = collectValues(args, i + 1, arg);
                i += result.excludeDomains.size();
            } else if (arg.startsWith("--")) {
                throw new IllegalArgumentException("unrecognized arguments: " + arg);
            } else {
                positional.add(arg);
            }
        }

        if (!result.help) {
            if (positional.isEmpty()) {
                throw new IllegalArgumentException("the following arguments are required: query");
            }
            if (positional.size() > 1) {
                throw new IllegalArgumentException("unrecognized arguments: " +
                        String.join(" ", positional.subList(1, positional.size())));
            }
            result.query = positional.get(0);
        }
        return result;
    }

    private static String requireValue(String[] args, int index, String option) {
        if (index >= args.length || args[index].startsWith("--")) {
            throw new IllegalArgumentException("argument " + option + ": expected one argument");
        }
        return args[index];
    }

    private static List<String> collectValues(String[] args, int start, String option) {
        List<String> values = new ArrayList<>();
        int i = start;
        while (i < args.length && !args[i].startsWith("--")) {
            values.add(args[i]);
            i++;
        }
        if (values.isEmpty()) {
            throw new IllegalArgumentException("argument " + option + ": expected at least one argument");
        }
        return values;
    }

    private static void printHelp() {
        System.out.println("usage: TavilySearch [--help] [--api-key API_KEY] [--depth {basic,advanced}]");
        System.out.println("                   [--topic {general,news}] [--max-results MAX_RESULTS]");
        System.out.println("                   [--no-answer] [--raw-content] [--images]");
        System.out.println("                   [--include-domains INCLUDE_DOMAINS [INCLUDE_DOMAINS ...]]");
        System.out.println("                   [--exclude-domains EXCLUDE_DOMAINS [EXCLUDE_DOMAINS ...]]");
        System.out.println("                   [--json] query");
        System.out.println();
        System.out.println(DESCRIPTION);
        System.out.println();
        System.out.println(EXAMPLES);
    }

    private static String toJson(Object value, int indent) {
        StringBuilder builder = new StringBuilder();
        writeJson(value, builder, indent, 0);
        return builder.toString();
    }

    private static void writeJson(Object value, StringBuilder out, int indent, int level) {
        if (value == null) {
            out.append("null");
        } else if (value instanceof String || value instanceof Character) {
            appendQuoted(String.valueOf(value), out);
        } else if (value instanceof Boolean || value instanceof Number) {
            out.append(value);
        } else if (value instanceof Map) {
            Map<?, ?> map = (Map<?, ?>) value;
            out.append('{');
            if (!map.isEmpty()) {
                boolean first = true;
                for (Map.Entry<?, ?> entry : map.entrySet()) {
                    if (!first) {
                        out.append(',');
                    }
                    out.append('\n');
                    appendIndent(out, (level + 1) * indent);
                    appendQuoted(String.valueOf(entry.getKey()), out);
                    out.append(": ");
                    writeJson(entry.getValue(), out, indent, level + 1);
                    first = false;
                }
                out.append('\n');
                appendIndent(out, level * indent);
            }
            out.append('}');
        } else if (value instanceof Iterable) {
            out.append('[');
            boolean first = true;
            for (Object element : (Iterable<?>) value) {
                if (!first) {
                    out.append(',');
                }
                out.append('\n');
                appendIndent(out, (level + 1) * indent);
                writeJson(element, out, indent, level + 1);
                first = false;
            }
            if (!first) {
                out.append('\n');
                appendIndent(out, level * indent);
            }
            out.append(']');
        } else if (value.getClass().isArray()) {
            out.append('[');
            int length = java.lang.reflect.Array.getLength(value);
            for (int i = 0; i < length; i++) {
                if (i > 0) {
                    out.append(',');
                }
                out.append('\n');
                appendIndent(out, (level + 1) * indent);
                writeJson(java.lang.reflect.Array.get(value, i), out, indent, level + 1);
            }
            if (length > 0) {
                out.append('\n');
                appendIndent(out, level * indent);
            }
            out.append(']');
        } else {
            appendQuoted(String.valueOf(value), out);
        }
    }

    private static void appendIndent(StringBuilder out, int spaces) {
        for (int i = 0; i < spaces; i++) {
            out.append(' ');
        }
    }

    private static void appendQuoted(String value, StringBuilder out) {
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

    private static final class JsonParser {
        private final String text;
        private int position;

        JsonParser(String text) {
            this.text = text;
        }

        Object parse() throws IOException {
            Object value = parseValue();
            skipWhitespace();
            if (position != text.length()) {
                throw error("Unexpected trailing content");
            }
            return value;
        }

        private Object parseValue() throws IOException {
            skipWhitespace();
            if (position >= text.length()) {
                throw error("Unexpected end of input");
            }
            char c = text.charAt(position);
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
                expectLiteral("true");
                return Boolean.TRUE;
            }
            if (c == 'f') {
                expectLiteral("false");
                return Boolean.FALSE;
            }
            if (c == 'n') {
                expectLiteral("null");
                return null;
            }
            if (c == '-' || (c >= '0' && c <= '9')) {
                return parseNumber();
            }
            throw error("Unexpected character");
        }

        private Map<String, Object> parseObject() throws IOException {
            Map<String, Object> map = new LinkedHashMap<>();
            position++;
            skipWhitespace();
            if (consume('}')) {
                return map;
            }
            while (true) {
                skipWhitespace();
                if (position >= text.length() || text.charAt(position) != '"') {
                    throw error("Expected object key");
                }
                String key = parseString();
                skipWhitespace();
                if (!consume(':')) {
                    throw error("Expected ':'");
                }
                map.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) {
                    return map;
                }
                if (!consume(',')) {
                    throw error("Expected ',' or '}'");
                }
            }
        }

        private List<Object> parseArray() throws IOException {
            List<Object> list = new ArrayList<>();
            position++;
            skipWhitespace();
            if (consume(']')) {
                return list;
            }
            while (true) {
                list.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return list;
                }
                if (!consume(',')) {
                    throw error("Expected ',' or ']'");
                }
            }
        }

        private String parseString() throws IOException {
            position++;
            StringBuilder result = new StringBuilder();
            while (position < text.length()) {
                char c = text.charAt(position++);
                if (c == '"') {
                    return result.toString();
                }
                if (c == '\\') {
                    if (position >= text.length()) {
                        throw error("Invalid escape sequence");
                    }
                    char escape = text.charAt(position++);
                    switch (escape) {
                        case '"':
                            result.append('"');
                            break;
                        case '\\':
                            result.append('\\');
                            break;
                        case '/':
                            result.append('/');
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
                                throw error("Invalid Unicode escape");
                            }
                            try {
                                result.append((char) Integer.parseInt(text.substring(position, position + 4), 16));
                            } catch (NumberFormatException e) {
                                throw error("Invalid Unicode escape");
                            }
                            position += 4;
                            break;
                        default:
                            throw error("Invalid escape sequence");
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

        private Number parseNumber() throws IOException {
            int start = position;
            if (consume('-') && position >= text.length()) {
                throw error("Invalid number");
            }
            if (consume('0')) {
                // Leading zero is permitted only as the complete integer part.
            } else {
                if (!isDigitAt(position)) {
                    throw error("Invalid number");
                }
                while (isDigitAt(position)) {
                    position++;
                }
            }

            boolean decimal = false;
            if (consume('.')) {
                decimal = true;
                if (!isDigitAt(position)) {
                    throw error("Invalid number");
                }
                while (isDigitAt(position)) {
                    position++;
                }
            }
            if (position < text.length() && (text.charAt(position) == 'e' || text.charAt(position) == 'E')) {
                decimal = true;
                position++;
                if (position < text.length() && (text.charAt(position) == '+' || text.charAt(position) == '-')) {
                    position++;
                }
                if (!isDigitAt(position)) {
                    throw error("Invalid number");
                }
                while (isDigitAt(position)) {
                    position++;
                }
            }

            String number = text.substring(start, position);
            try {
                if (decimal) {
                    return Double.parseDouble(number);
                }
                return Long.parseLong(number);
            } catch (NumberFormatException e) {
                try {
                    return Double.parseDouble(number);
                } catch (NumberFormatException ignored) {
                    throw error("Invalid number");
                }
            }
        }

        private boolean isDigitAt(int index) {
            return index < text.length() && text.charAt(index) >= '0' && text.charAt(index) <= '9';
        }

        private void expectLiteral(String literal) throws IOException {
            if (!text.regionMatches(position, literal, 0, literal.length())) {
                throw error("Invalid literal");
            }
            position += literal.length();
        }

        private boolean consume(char expected) {
            if (position < text.length() && text.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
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

        private IOException error(String message) {
            return new IOException(message + " at position " + position);
        }
    }
}
