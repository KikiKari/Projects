// abstraction-provenance: {"artifact_sha256": "487f8649aa0ed6028abc4d32d3842c66cdc368a606963ea39499fdc3db7aaba9", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "java"}
// tiktok-get-stream.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.Browser;
import com.microsoft.playwright.BrowserContext;
import com.microsoft.playwright.BrowserType;
import com.microsoft.playwright.ElementHandle;
import com.microsoft.playwright.Page;
import com.microsoft.playwright.Playwright;
import com.microsoft.playwright.Request;
import com.microsoft.playwright.options.WaitUntilState;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.URISyntaxException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TiktokGetStream {
    private static final DateTimeFormatter TIMESTAMP_FORMAT =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'").withZone(ZoneOffset.UTC);

    private static final class CapturedStream {
        final String url;
        final String type;
        final String timestamp;

        CapturedStream(String url, String type, String timestamp) {
            this.url = url;
            this.type = type;
            this.timestamp = timestamp;
        }

        Map<String, Object> toMap() {
            Map<String, Object> value = new LinkedHashMap<>();
            value.put("url", url);
            value.put("type", type);
            value.put("timestamp", timestamp);
            return value;
        }
    }

    private static final class CommandResult {
        final String stdout;
        final String stderr;
        final int exitCode;
        final boolean timedOut;

        CommandResult(String stdout, String stderr, int exitCode, boolean timedOut) {
            this.stdout = stdout;
            this.stderr = stderr;
            this.exitCode = exitCode;
            this.timedOut = timedOut;
        }
    }

    private static final class StreamCollector extends Thread {
        private final InputStream input;
        private final int maxBytes;
        private final ByteArrayOutputStream output = new ByteArrayOutputStream();

        StreamCollector(InputStream input, int maxBytes) {
            this.input = input;
            this.maxBytes = maxBytes;
            setDaemon(true);
        }

        @Override
        public void run() {
            byte[] buffer = new byte[8192];
            try {
                int read;
                while ((read = input.read(buffer)) != -1) {
                    int remaining = maxBytes - output.size();
                    if (remaining > 0) {
                        output.write(buffer, 0, Math.min(read, remaining));
                    }
                }
            } catch (IOException ignored) {
            }
        }

        String text() {
            return new String(output.toByteArray(), StandardCharsets.UTF_8);
        }
    }

    private static String now() {
        return TIMESTAMP_FORMAT.format(Instant.now());
    }

    private static void rejectBusyNode() {
        String rawLimit = System.getenv("TIKTOK_MAX_LOAD_PER_CPU");
        double limit;
        try {
            limit = rawLimit == null ? Double.NaN
                    : rawLimit.trim().isEmpty() ? 0.0 : Double.parseDouble(rawLimit.trim());
        } catch (NumberFormatException exception) {
            limit = Double.NaN;
        }

        if (!Double.isFinite(limit) || limit <= 0) {
            return;
        }

        int cpuCount = Math.max(1, Runtime.getRuntime().availableProcessors());
        double systemLoad = -1.0;
        try {
            systemLoad = java.lang.management.ManagementFactory
                    .getOperatingSystemMXBean().getSystemLoadAverage();
        } catch (Exception ignored) {
        }

        double normalizedLoad = systemLoad / cpuCount;
        if (normalizedLoad > limit) {
            System.err.printf(Locale.US, "NODE_BUSY normalizedLoad=%.2f limit=%.2f%n",
                    normalizedLoad, limit);
            System.exit(75);
        }
    }

    private static Path scriptDirectory() {
        try {
            Path location = Paths.get(TiktokGetStream.class.getProtectionDomain()
                    .getCodeSource().getLocation().toURI());
            if (location.toFile().isDirectory()) {
                return location;
            }
            return location.getParent() == null ? Paths.get(".").toAbsolutePath() : location.getParent();
        } catch (URISyntaxException | NullPointerException exception) {
            return Paths.get(".").toAbsolutePath();
        }
    }

    private static CommandResult runChecker(String username) throws IOException, InterruptedException {
        Path checkerPath = scriptDirectory().resolve("tiktok-check-profile.js");
        Process process = new ProcessBuilder("node", checkerPath.toString(), username).start();
        StreamCollector stdout = new StreamCollector(process.getInputStream(), 1024 * 1024);
        StreamCollector stderr = new StreamCollector(process.getErrorStream(), 1024 * 1024);
        stdout.start();
        stderr.start();

        boolean finished = process.waitFor(60, TimeUnit.SECONDS);
        if (!finished) {
            process.destroyForcibly();
            process.waitFor();
        }

        stdout.join();
        stderr.join();
        return new CommandResult(stdout.text(), stderr.text(),
                finished ? process.exitValue() : -1, !finished);
    }

    private static boolean jsonSaysLive(String json) {
        if (json == null || json.trim().isEmpty()) {
            return false;
        }

        try {
            Object parsed = new JsonParser(json).parse();
            if (parsed instanceof Map<?, ?>) {
                return Boolean.TRUE.equals(((Map<?, ?>) parsed).get("isLive"));
            }
        } catch (RuntimeException ignored) {
        }
        return false;
    }

    private static boolean verifyLiveStatus(String username) {
        try {
            CommandResult result = runChecker(username);
            if (!result.timedOut && result.exitCode == 0) {
                return jsonSaysLive(result.stdout);
            }

            String output = result.stdout.isEmpty() ? result.stderr : result.stdout;
            return jsonSaysLive(output);
        } catch (Exception exception) {
            return false;
        }
    }

    private static boolean getStreamUrl(String username) {
        if (!verifyLiveStatus(username)) {
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("username", username);
            result.put("isLive", false);
            result.put("error", "User is not currently live.");
            result.put("timestamp", now());
            System.err.println(toJson(result, false));
            return false;
        }

        Playwright playwright = Playwright.create();
        Browser browser = playwright.chromium().launch(
                new BrowserType.LaunchOptions().setHeadless(true));
        List<CapturedStream> flvUrls = new ArrayList<>();

        try {
            BrowserContext context = browser.newContext(
                    new Browser.NewContextOptions().setUserAgent(
                            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                                    + "AppleWebKit/537.36 (KHTML, like Gecko) "
                                    + "Chrome/120.0.0.0 Safari/537.36"));
            Page page = context.newPage();

            // Netzwerkverkehr auf FLV-Streams überwachen
            page.onRequest((Request request) -> {
                String url = request.url();
                if (url.contains(".flv") || url.contains("pull-flv")) {
                    flvUrls.add(new CapturedStream(url, request.resourceType(), now()));
                }
            });

            // Zur Live-Seite navigieren
            page.navigate("https://www.tiktok.com/@" + username + "/live",
                    new Page.NavigateOptions()
                            .setWaitUntil(WaitUntilState.LOAD)
                            .setTimeout(60000));

            // Auf mögliche DSGVO-/Einwilligungsdialoge warten
            page.waitForTimeout(3000);

            // Cookies akzeptieren, falls vorhanden
            ElementHandle acceptButton =
                    page.querySelector("button[data-e2e=\"cookie-banner-accept\"]");
            if (acceptButton != null) {
                acceptButton.click();
                page.waitForTimeout(1000);
            }

            // Warten, bis der Stream geladen ist (typischerweise 5–10 Sekunden)
            page.waitForTimeout(8000);
            // Zusätzlich warten, damit weitere FLV-URLs erfasst werden
            page.waitForTimeout(10000);

            // Videowiedergabe bei Bedarf auslösen
            ElementHandle video = page.querySelector("video");
            if (video != null) {
                try {
                    video.evaluate("(v) => v.play()");
                } catch (Exception ignored) {
                }
                page.waitForTimeout(3000);
            }

            browser.close();

            if (!flvUrls.isEmpty()) {
                // URLs deduplizieren; bei Duplikaten bleibt der letzte Eintrag erhalten
                Map<String, CapturedStream> uniqueByUrl = new LinkedHashMap<>();
                for (CapturedStream stream : flvUrls) {
                    uniqueByUrl.put(stream.url, stream);
                }
                List<CapturedStream> uniqueUrls = new ArrayList<>(uniqueByUrl.values());

                // Nach Qualitätsindikator sortieren, falls dieser in der URL enthalten ist
                uniqueUrls.sort(Comparator.comparingInt(
                        (CapturedStream stream) -> quality(stream.url)).reversed());

                Map<String, Object> result = new LinkedHashMap<>();
                result.put("username", username);
                result.put("isLive", true);
                result.put("streamCount", uniqueUrls.size());

                List<Map<String, Object>> streams = new ArrayList<>();
                for (CapturedStream stream : uniqueUrls) {
                    streams.add(stream.toMap());
                }
                result.put("streams", streams);
                result.put("vlcCommand", "vlc \"" + uniqueUrls.get(0).url + "\"");
                result.put("timestamp", now());
                System.out.println(toJson(result, true));
                return true;
            }

            Map<String, Object> result = new LinkedHashMap<>();
            result.put("username", username);
            result.put("isLive", false);
            result.put("error", "No stream URLs found - user may not be live");
            result.put("timestamp", now());
            System.err.println(toJson(result, false));
            return false;
        } catch (Exception exception) {
            browser.close();
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("error", true);
            result.put("message", exception.getMessage() == null ? "" : exception.getMessage());
            result.put("timestamp", now());
            System.err.println(toJson(result, false));
            return false;
        } finally {
            playwright.close();
        }
    }

    private static int quality(String url) {
        String[][] suffixRanks = {
                {"_origin.", "600"},
                {"_uhd_60.", "550"},
                {"_uhd.", "540"},
                {"_hd_60.", "500"},
                {"_hd.", "450"},
                {"_sd.", "350"},
                {"_ld.", "250"}
        };

        for (String[] suffixRank : suffixRanks) {
            if (url.contains(suffixRank[0])) {
                return Integer.parseInt(suffixRank[1]);
            }
        }

        Matcher matcher = Pattern.compile("(\\d+)p").matcher(url);
        if (matcher.find()) {
            try {
                return Integer.parseInt(matcher.group(1));
            } catch (NumberFormatException ignored) {
                return 0;
            }
        }
        return 0;
    }

    private static String toJson(Object value, boolean pretty) {
        StringBuilder output = new StringBuilder();
        appendJson(output, value, pretty, 0);
        return output.toString();
    }

    private static void appendJson(StringBuilder output, Object value, boolean pretty, int depth) {
        if (value == null) {
            output.append("null");
        } else if (value instanceof String) {
            output.append('"').append(escapeJson((String) value)).append('"');
        } else if (value instanceof Boolean || value instanceof Number) {
            output.append(value);
        } else if (value instanceof Map<?, ?>) {
            Map<?, ?> map = (Map<?, ?>) value;
            output.append('{');
            if (!map.isEmpty()) {
                boolean first = true;
                for (Map.Entry<?, ?> entry : map.entrySet()) {
                    if (!first) {
                        output.append(',');
                    }
                    if (pretty) {
                        output.append('\n');
                        indent(output, depth + 1);
                    }
                    output.append('"').append(escapeJson(String.valueOf(entry.getKey()))).append('"');
                    output.append(pretty ? ": " : ":");
                    appendJson(output, entry.getValue(), pretty, depth + 1);
                    first = false;
                }
                if (pretty) {
                    output.append('\n');
                    indent(output, depth);
                }
            }
            output.append('}');
        } else if (value instanceof Iterable<?>) {
            Iterable<?> values = (Iterable<?>) value;
            List<Object> items = new ArrayList<>();
            for (Object item : values) {
                items.add(item);
            }
            output.append('[');
            for (int i = 0; i < items.size(); i++) {
                if (i > 0) {
                    output.append(',');
                }
                if (pretty) {
                    output.append('\n');
                    indent(output, depth + 1);
                }
                appendJson(output, items.get(i), pretty, depth + 1);
            }
            if (pretty && !items.isEmpty()) {
                output.append('\n');
                indent(output, depth);
            }
            output.append(']');
        } else {
            output.append('"').append(escapeJson(String.valueOf(value))).append('"');
        }
    }

    private static void indent(StringBuilder output, int depth) {
        for (int i = 0; i < depth * 2; i++) {
            output.append(' ');
        }
    }

    private static String escapeJson(String value) {
        StringBuilder escaped = new StringBuilder();
        for (int i = 0; i < value.length(); i++) {
            char character = value.charAt(i);
            switch (character) {
                case '"':
                    escaped.append("\\\"");
                    break;
                case '\\':
                    escaped.append("\\\\");
                    break;
                case '\b':
                    escaped.append("\\b");
                    break;
                case '\f':
                    escaped.append("\\f");
                    break;
                case '\n':
                    escaped.append("\\n");
                    break;
                case '\r':
                    escaped.append("\\r");
                    break;
                case '\t':
                    escaped.append("\\t");
                    break;
                default:
                    if (character < 0x20) {
                        escaped.append(String.format(Locale.ROOT, "\\u%04x", (int) character));
                    } else {
                        escaped.append(character);
                    }
            }
        }
        return escaped.toString();
    }

    private static final class JsonParser {
        private final String input;
        private int index;

        JsonParser(String input) {
            this.input = input;
        }

        Object parse() {
            Object value = parseValue();
            skipWhitespace();
            if (index != input.length()) {
                throw new IllegalArgumentException("Invalid JSON");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (index >= input.length()) {
                throw new IllegalArgumentException("Unexpected end of JSON");
            }

            char character = input.charAt(index);
            if (character == '{') {
                return parseObject();
            }
            if (character == '[') {
                return parseArray();
            }
            if (character == '"') {
                return parseString();
            }
            if (character == 't') {
                expect("true");
                return Boolean.TRUE;
            }
            if (character == 'f') {
                expect("false");
                return Boolean.FALSE;
            }
            if (character == 'n') {
                expect("null");
                return null;
            }
            return parseNumber();
        }

        private Map<String, Object> parseObject() {
            Map<String, Object> result = new LinkedHashMap<>();
            index++;
            skipWhitespace();
            if (consume('}')) {
                return result;
            }

            while (true) {
                skipWhitespace();
                if (index >= input.length() || input.charAt(index) != '"') {
                    throw new IllegalArgumentException("Invalid JSON object");
                }
                String key = parseString();
                skipWhitespace();
                require(':');
                result.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) {
                    return result;
                }
                require(',');
            }
        }

        private List<Object> parseArray() {
            List<Object> result = new ArrayList<>();
            index++;
            skipWhitespace();
            if (consume(']')) {
                return result;
            }

            while (true) {
                result.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return result;
                }
                require(',');
            }
        }

        private String parseString() {
            require('"');
            StringBuilder result = new StringBuilder();
            while (index < input.length()) {
                char character = input.charAt(index++);
                if (character == '"') {
                    return result.toString();
                }
                if (character != '\\') {
                    result.append(character);
                    continue;
                }
                if (index >= input.length()) {
                    throw new IllegalArgumentException("Invalid JSON string");
                }
                char escaped = input.charAt(index++);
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
                        if (index + 4 > input.length()) {
                            throw new IllegalArgumentException("Invalid JSON unicode escape");
                        }
                        result.append((char) Integer.parseInt(input.substring(index, index + 4), 16));
                        index += 4;
                        break;
                    default:
                        throw new IllegalArgumentException("Invalid JSON escape");
                }
            }
            throw new IllegalArgumentException("Unterminated JSON string");
        }

        private Number parseNumber() {
            int start = index;
            if (consume('-')) {
                // Vorzeichen der Zahl
            }
            while (index < input.length() && Character.isDigit(input.charAt(index))) {
                index++;
            }
            if (consume('.')) {
                while (index < input.length() && Character.isDigit(input.charAt(index))) {
                    index++;
                }
            }
            if (index < input.length() && (input.charAt(index) == 'e' || input.charAt(index) == 'E')) {
                index++;
                if (index < input.length() && (input.charAt(index) == '+' || input.charAt(index) == '-')) {
                    index++;
                }
                while (index < input.length() && Character.isDigit(input.charAt(index))) {
                    index++;
                }
            }
            if (start == index) {
                throw new IllegalArgumentException("Invalid JSON value");
            }
            String number = input.substring(start, index);
            try {
                return number.contains(".") || number.contains("e") || number.contains("E")
                        ? Double.parseDouble(number)
                        : Long.parseLong(number);
            } catch (NumberFormatException exception) {
                throw new IllegalArgumentException("Invalid JSON number", exception);
            }
        }

        private void expect(String value) {
            if (!input.startsWith(value, index)) {
                throw new IllegalArgumentException("Invalid JSON value");
            }
            index += value.length();
        }

        private void require(char character) {
            skipWhitespace();
            if (!consume(character)) {
                throw new IllegalArgumentException("Invalid JSON");
            }
        }

        private boolean consume(char character) {
            if (index < input.length() && input.charAt(index) == character) {
                index++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (index < input.length() && Character.isWhitespace(input.charAt(index))) {
                index++;
            }
        }
    }

    public static void main(String[] args) {
        if (args.length == 0 || args[0].isEmpty()) {
            System.err.println("Usage: node tiktok-get-stream.js <username>");
            System.exit(1);
        }

        String username = args[0].replaceFirst("^@+", "");
        if (username.isEmpty()) {
            System.err.println("Username must not be empty");
            System.exit(1);
        }

        rejectBusyNode();

        try {
            System.exit(getStreamUrl(username) ? 0 : 1);
        } catch (Exception exception) {
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("error", true);
            result.put("message", exception.getMessage() == null ? "" : exception.getMessage());
            result.put("timestamp", now());
            System.err.println(toJson(result, false));
            System.exit(1);
        }
    }
}
