// abstraction-provenance: {"artifact_sha256": "9525c7dd9a9e7610441806ddf5ef3d3045ebf8b03aca2fd5c0b68adedc9b1eb0", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "java"}
// verify-downloads.py — portiert nach java
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

public class VerifyDownloads {
    private static final String CHECKSUM_FILE =
            "public/downloads/tiktok-live-companion-0.8.2-SHA256.txt";

    public static void main(String[] args) throws Exception {
        Arguments arguments = parseArguments(args);
        Path root = findRoot();

        Path checksumPath = root.resolve(CHECKSUM_FILE);
        String checksumText = Files.readString(checksumPath, StandardCharsets.UTF_8);
        List<Map<String, Object>> results = new ArrayList<>();

        HttpClient client = HttpClient.newBuilder()
                .followRedirects(HttpClient.Redirect.NORMAL)
                .connectTimeout(Duration.ofSeconds(30))
                .build();

        for (String line : checksumText.lines().toList()) {
            int separator = line.indexOf("  ");
            if (separator < 0) {
                throw new IllegalArgumentException("Invalid checksum line: " + line);
            }

            String expected = line.substring(0, separator);
            String name = line.substring(separator + 2);
            String url = stripTrailingSlashes(arguments.baseUrl) + "/downloads/" + name;

            HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                    .timeout(Duration.ofSeconds(30))
                    .GET()
                    .build();
            HttpResponse<byte[]> response = client.send(
                    request, HttpResponse.BodyHandlers.ofByteArray());

            if (response.statusCode() >= 300) {
                throw new IOException("HTTP error " + response.statusCode() + " for " + url);
            }

            byte[] data = response.body();
            String actual = sha256(data);
            if (!actual.equals(expected)
                    || !java.util.Arrays.equals(data,
                    Files.readAllBytes(root.resolve("public/downloads").resolve(name)))) {
                throw new RuntimeException("HTTP artifact mismatch: " + name);
            }

            Map<String, byte[]> archiveEntries;
            try {
                archiveEntries = readAndVerifyZip(data);
            } catch (IOException | RuntimeException e) {
                throw new RuntimeException("Corrupt archive: " + name, e);
            }

            if (name.contains("-extension-")) {
                Object manifest = parseJson(new String(
                        requiredEntry(archiveEntries, "manifest.json"), StandardCharsets.UTF_8));
                if (!(manifest instanceof Map<?, ?> manifestMap)
                        || !"0.8.2".equals(manifestMap.get("version"))) {
                    throw new RuntimeException("Wrong extension version");
                }

                for (String source : List.of(
                        "background.js", "content.js", "sidepanel.js", "sidepanel.html")) {
                    byte[] archiveSource = requiredEntry(archiveEntries, source);
                    byte[] committedSource = Files.readAllBytes(
                            root.getParent().resolve("plugin-source/browser-extension").resolve(source));
                    if (!java.util.Arrays.equals(archiveSource, committedSource)) {
                        throw new RuntimeException("Extension source mismatch: " + source);
                    }
                }
            }

            Map<String, Object> result = new LinkedHashMap<>();
            result.put("name", name);
            result.put("sha256", actual);
            result.put("bytes", data.length);
            result.put("verified", true);
            results.add(result);
        }

        String report = formatReport(arguments.baseUrl, results);
        Files.writeString(arguments.report, report, StandardCharsets.UTF_8);
        System.out.println(formatResults(results));
    }

    private static Arguments parseArguments(String[] args) {
        String baseUrl = null;
        Path report = null;

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            if (arg.startsWith("--base-url=")) {
                baseUrl = arg.substring("--base-url=".length());
            } else if (arg.equals("--base-url")) {
                if (++i >= args.length) {
                    throw new IllegalArgumentException("argument --base-url: expected one argument");
                }
                baseUrl = args[i];
            } else if (arg.startsWith("--report=")) {
                report = Path.of(arg.substring("--report=".length()));
            } else if (arg.equals("--report")) {
                if (++i >= args.length) {
                    throw new IllegalArgumentException("argument --report: expected one argument");
                }
                report = Path.of(args[i]);
            } else {
                throw new IllegalArgumentException("unrecognized argument: " + arg);
            }
        }

        if (baseUrl == null) {
            throw new IllegalArgumentException("the following arguments are required: --base-url");
        }
        if (report == null) {
            throw new IllegalArgumentException("the following arguments are required: --report");
        }
        return new Arguments(baseUrl, report);
    }

    private static Path findRoot() throws Exception {
        List<Path> starts = new ArrayList<>();
        try {
            Path location = Path.of(
                    VerifyDownloads.class.getProtectionDomain()
                            .getCodeSource().getLocation().toURI()).toAbsolutePath();
            if (Files.isRegularFile(location)) {
                location = location.getParent();
            }
            starts.add(location);
        } catch (Exception ignored) {
            // Fall back to the current working directory.
        }
        starts.add(Path.of("").toAbsolutePath());

        for (Path start : starts) {
            for (Path candidate = start; candidate != null; candidate = candidate.getParent()) {
                if (Files.exists(candidate.resolve(CHECKSUM_FILE))) {
                    return candidate;
                }
            }
        }

        Path location = starts.get(0);
        return location.getParent() == null ? location : location.getParent();
    }

    private static String stripTrailingSlashes(String value) {
        int end = value.length();
        while (end > 0 && value.charAt(end - 1) == '/') {
            end--;
        }
        return value.substring(0, end);
    }

    private static String sha256(byte[] data) throws Exception {
        byte[] digest = MessageDigest.getInstance("SHA-256").digest(data);
        StringBuilder result = new StringBuilder(digest.length * 2);
        for (byte value : digest) {
            result.append(String.format("%02x", value & 0xff));
        }
        return result.toString();
    }

    private static Map<String, byte[]> readAndVerifyZip(byte[] data) throws IOException {
        Map<String, byte[]> entries = new LinkedHashMap<>();
        try (ZipInputStream zip = new ZipInputStream(new ByteArrayInputStream(data))) {
            ZipEntry entry;
            while ((entry = zip.getNextEntry()) != null) {
                ByteArrayOutputStream contents = new ByteArrayOutputStream();
                byte[] buffer = new byte[8192];
                int count;
                while ((count = zip.read(buffer)) != -1) {
                    contents.write(buffer, 0, count);
                }
                zip.closeEntry();
                if (!entry.isDirectory()) {
                    entries.put(entry.getName(), contents.toByteArray());
                }
            }
        }
        return entries;
    }

    private static byte[] requiredEntry(Map<String, byte[]> entries, String name) {
        byte[] value = entries.get(name);
        if (value == null) {
            throw new IllegalArgumentException("Missing ZIP entry: " + name);
        }
        return value;
    }

    private static String formatResults(List<Map<String, Object>> results) {
        StringBuilder out = new StringBuilder("[");
        if (!results.isEmpty()) {
            out.append('\n');
            for (int i = 0; i < results.size(); i++) {
                appendResult(out, results.get(i), 2);
                if (i + 1 < results.size()) {
                    out.append(',');
                }
                out.append('\n');
            }
        }
        return out.append(']').toString();
    }

    private static String formatReport(String baseUrl, List<Map<String, Object>> results) {
        StringBuilder out = new StringBuilder("{\n  \"base_url\": ");
        out.append(jsonString(baseUrl)).append(",\n  \"artifacts\": ");
        String formattedResults = formatResults(results);
        String[] lines = formattedResults.split("\n", -1);
        for (int i = 0; i < lines.length; i++) {
            if (i > 0) {
                out.append('\n');
            }
            out.append("  ").append(lines[i]);
        }
        return out.append("\n}").toString();
    }

    private static void appendResult(StringBuilder out, Map<String, Object> result, int indent) {
        String padding = " ".repeat(indent);
        String fieldPadding = " ".repeat(indent + 2);
        out.append(padding).append("{\n")
                .append(fieldPadding).append("\"name\": ")
                .append(jsonString((String) result.get("name"))).append(",\n")
                .append(fieldPadding).append("\"sha256\": ")
                .append(jsonString((String) result.get("sha256"))).append(",\n")
                .append(fieldPadding).append("\"bytes\": ")
                .append(result.get("bytes")).append(",\n")
                .append(fieldPadding).append("\"verified\": true\n")
                .append(padding).append('}');
    }

    private static String jsonString(String value) {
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

    private static Object parseJson(String text) {
        JsonParser parser = new JsonParser(text);
        Object value = parser.parseValue();
        parser.skipWhitespace();
        if (!parser.atEnd()) {
            throw new IllegalArgumentException("Invalid JSON");
        }
        return value;
    }

    private static final class Arguments {
        final String baseUrl;
        final Path report;

        Arguments(String baseUrl, Path report) {
            this.baseUrl = baseUrl;
            this.report = report;
        }
    }

    private static final class JsonParser {
        private final String text;
        private int position;

        JsonParser(String text) {
            this.text = text;
        }

        boolean atEnd() {
            return position >= text.length();
        }

        void skipWhitespace() {
            while (!atEnd() && (text.charAt(position) == ' '
                    || text.charAt(position) == '\n'
                    || text.charAt(position) == '\r'
                    || text.charAt(position) == '\t')) {
                position++;
            }
        }

        Object parseValue() {
            skipWhitespace();
            if (atEnd()) {
                throw new IllegalArgumentException("Invalid JSON");
            }

            char c = text.charAt(position);
            if (c == '{') return parseObject();
            if (c == '[') return parseArray();
            if (c == '"') return parseString();
            if (c == 't' && consumeLiteral("true")) return Boolean.TRUE;
            if (c == 'f' && consumeLiteral("false")) return Boolean.FALSE;
            if (c == 'n' && consumeLiteral("null")) return null;
            if (c == '-' || (c >= '0' && c <= '9')) return parseNumber();
            throw new IllegalArgumentException("Invalid JSON");
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> result = new LinkedHashMap<>();
            if (consume('}')) return result;

            while (true) {
                skipWhitespace();
                if (atEnd() || text.charAt(position) != '"') {
                    throw new IllegalArgumentException("Invalid JSON");
                }
                String key = parseString();
                skipWhitespace();
                if (!consume(':')) throw new IllegalArgumentException("Invalid JSON");
                result.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) return result;
                if (!consume(',')) throw new IllegalArgumentException("Invalid JSON");
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> result = new ArrayList<>();
            if (consume(']')) return result;

            while (true) {
                result.add(parseValue());
                skipWhitespace();
                if (consume(']')) return result;
                if (!consume(',')) throw new IllegalArgumentException("Invalid JSON");
            }
        }

        private String parseString() {
            if (!consume('"')) throw new IllegalArgumentException("Invalid JSON");
            StringBuilder result = new StringBuilder();

            while (!atEnd()) {
                char c = text.charAt(position++);
                if (c == '"') return result.toString();
                if (c == '\\') {
                    if (atEnd()) throw new IllegalArgumentException("Invalid JSON");
                    char escaped = text.charAt(position++);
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
                            if (position + 4 > text.length()) {
                                throw new IllegalArgumentException("Invalid JSON");
                            }
                            try {
                                result.append((char) Integer.parseInt(
                                        text.substring(position, position + 4), 16));
                            } catch (NumberFormatException e) {
                                throw new IllegalArgumentException("Invalid JSON", e);
                            }
                            position += 4;
                            break;
                        default:
                            throw new IllegalArgumentException("Invalid JSON");
                    }
                } else {
                    if (c < 0x20) throw new IllegalArgumentException("Invalid JSON");
                    result.append(c);
                }
            }
            throw new IllegalArgumentException("Invalid JSON");
        }

        private Object parseNumber() {
            int start = position;
            if (consume('-') && atEnd()) throw new IllegalArgumentException("Invalid JSON");
            if (consume('0')) {
                if (!atEnd() && Character.isDigit(text.charAt(position))) {
                    throw new IllegalArgumentException("Invalid JSON");
                }
            } else {
                if (atEnd() || text.charAt(position) < '1' || text.charAt(position) > '9') {
                    throw new IllegalArgumentException("Invalid JSON");
                }
                while (!atEnd() && Character.isDigit(text.charAt(position))) position++;
            }
            if (consume('.')) {
                if (atEnd() || !Character.isDigit(text.charAt(position))) {
                    throw new IllegalArgumentException("Invalid JSON");
                }
                while (!atEnd() && Character.isDigit(text.charAt(position))) position++;
            }
            if (consume('e') || consume('E')) {
                if (!consume('+')) consume('-');
                if (atEnd() || !Character.isDigit(text.charAt(position))) {
                    throw new IllegalArgumentException("Invalid JSON");
                }
                while (!atEnd() && Character.isDigit(text.charAt(position))) position++;
            }
            try {
                return new BigDecimal(text.substring(start, position));
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("Invalid JSON", e);
            }
        }

        private boolean consumeLiteral(String literal) {
            if (text.startsWith(literal, position)) {
                position += literal.length();
                return true;
            }
            return false;
        }

        private boolean consume(char expected) {
            if (!atEnd() && text.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }
    }
}
