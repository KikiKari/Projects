// abstraction-provenance: {"artifact_sha256": "73fbd143b99eb0ba99ff0d6d7b223f63a3296de7b28545026bbe7f05dacef8d0", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "java"}
// tiktok-common.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public final class TikTokCommon {
    private static final double DEFAULT_MAX_LOAD_PER_CPU = 1.5;
    private static final Pattern USERNAME_PATTERN = Pattern.compile("^[A-Za-z0-9._]{1,24}$");
    private static final Set<String> FAILURE_STATUSES = Set.of(
            "offline",
            "restricted",
            "overloaded",
            "dependency_missing",
            "technical_error"
    );
    // Order matters: longer keys first so `_uhd_60` never matches as `hd_60`/`hd`.
    private static final Pattern QUALITY_URL_PATTERN =
            Pattern.compile("_(uhd_60|hd_60|origin|hd|sd|ld|ao)\\.(?:flv|m3u8)");

    private TikTokCommon() {
    }

    public static String normalizeUsername(Object raw) {
        String username = jsTruthy(raw) ? jsString(raw).trim() : "";
        username = username.replaceFirst("^@+", "");
        if (!USERNAME_PATTERN.matcher(username).matches()) {
            throw new IllegalArgumentException(
                    "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores"
            );
        }
        return username;
    }

    public static Map<String, Object> loadState() {
        return loadState(System.getenv());
    }

    public static Map<String, Object> loadState(Map<String, String> env) {
        int cpuCount = Math.max(1, Runtime.getRuntime().availableProcessors());
        double systemLoad = java.lang.management.ManagementFactory
                .getOperatingSystemMXBean()
                .getSystemLoadAverage();

        double observed = env.containsKey("TIKTOK_TEST_LOAD_PER_CPU")
                ? jsNumber(env.get("TIKTOK_TEST_LOAD_PER_CPU"))
                : systemLoad / cpuCount;
        double maximum = env.containsKey("TIKTOK_MAX_LOAD_PER_CPU")
                ? jsNumber(env.get("TIKTOK_MAX_LOAD_PER_CPU"))
                : DEFAULT_MAX_LOAD_PER_CPU;

        if (!Double.isFinite(observed) || !Double.isFinite(maximum) || maximum <= 0) {
            throw new IllegalArgumentException("Invalid TikTok load configuration");
        }

        Map<String, Object> state = new LinkedHashMap<>();
        state.put("overloaded", observed > maximum);
        state.put("loadPerCpu", observed);
        state.put("maximum", maximum);
        return state;
    }

    public static Map<String, Object> enforceLoadLimit(String method) {
        Map<String, Object> state = loadState();
        if (!Boolean.TRUE.equals(state.get("overloaded"))) {
            return state;
        }

        Map<String, Object> message = new LinkedHashMap<>();
        message.put("status", "overloaded");
        message.put("method", method);
        message.put("loadPerCpu", roundToThreeDecimals(((Number) state.get("loadPerCpu")).doubleValue()));
        message.put("maximum", state.get("maximum"));
        message.put("message", "Host is overloaded; retry on another node or later");
        System.err.println(toJson(message));
        System.exit(75);
        return state;
    }

    public static List<String> liveHrefSelectors(String username) {
        String href = "/@" + username + "/live";
        return Arrays.asList("a[href=\"" + href + "\"]", "a[href^=\"" + href + "?\"]");
    }

    public static boolean isAllowedStreamUrl(Object value) {
        try {
            URI uri = parseUrl(value);
            String hostname = uri.getHost();
            String path = uri.getRawPath();
            return "https".equalsIgnoreCase(uri.getScheme())
                    && hostname != null
                    && path != null
                    && path.toLowerCase(Locale.ROOT).contains(".flv")
                    && Pattern.compile("(^|\\.)tiktokcdn(?:-[a-z0-9-]+)?\\.com$")
                    .matcher(hostname.toLowerCase(Locale.ROOT))
                    .find();
        } catch (RuntimeException | java.net.URISyntaxException error) {
            return false;
        }
    }

    public static boolean isSuccessfulStreamResponse(Object status, Object value) {
        if (!(status instanceof Number)) {
            return false;
        }
        double numericStatus = ((Number) status).doubleValue();
        return Double.isFinite(numericStatus)
                && numericStatus == Math.rint(numericStatus)
                && numericStatus >= 200
                && numericStatus < 300
                && isAllowedStreamUrl(value);
    }

    public static String qualityKeyFromUrl(Object value) {
        try {
            String path = parseUrl(value).getRawPath();
            if (path == null) {
                return null;
            }
            Matcher matcher = QUALITY_URL_PATTERN.matcher(path.toLowerCase(Locale.ROOT));
            return matcher.find() ? matcher.group(1) : null;
        } catch (RuntimeException | java.net.URISyntaxException error) {
            return null;
        }
    }

    public static Map<String, Object> normalizeExtractorResult(
            Object value,
            String method,
            String username
    ) {
        Map<String, Object> technicalError = new LinkedHashMap<>();
        technicalError.put("success", false);
        technicalError.put("status", "technical_error");
        technicalError.put("method", method);
        technicalError.put("username", username);
        technicalError.put("message", "invalid extractor result");

        if (!(value instanceof Map<?, ?>)) {
            return technicalError;
        }

        Map<?, ?> input = (Map<?, ?>) value;
        Object success = input.get("success");

        if (Boolean.TRUE.equals(success)) {
            if (!"live".equals(input.get("status")) || !isAllowedStreamUrl(input.get("url"))) {
                return technicalError;
            }
            Map<String, Object> result = copyStringKeyedEntries(input);
            result.put("success", true);
            result.put("status", "live");
            return result;
        }

        if (!Boolean.FALSE.equals(success)) {
            return technicalError;
        }

        Map<String, Object> result = copyStringKeyedEntries(input);
        Object status = input.get("status");
        result.put("success", false);
        result.put("status", status instanceof String && FAILURE_STATUSES.contains(status)
                ? status
                : "technical_error");
        result.put("method", input.get("method") instanceof String ? input.get("method") : method);
        result.put("username", input.get("username") instanceof String ? input.get("username") : username);
        result.remove("url");
        result.remove("streams");
        result.remove("allUrls");
        return result;
    }

    public static String classifyFinalFailure(List<?> results) {
        Set<String> statuses = new java.util.HashSet<>();
        for (Object item : results) {
            if (item instanceof Map<?, ?>) {
                Object status = ((Map<?, ?>) item).get("status");
                if (status instanceof String && FAILURE_STATUSES.contains(status)) {
                    statuses.add((String) status);
                }
            }
        }
        if (statuses.contains("overloaded")) return "overloaded";
        if (statuses.contains("restricted")) return "restricted";
        if (statuses.contains("technical_error")) return "technical_error";
        if (statuses.contains("offline")) return "offline";
        if (statuses.contains("dependency_missing")) return "dependency_missing";
        return "technical_error";
    }

    public static int exitCodeForResult(Map<?, ?> result) {
        if (result != null
                && Boolean.TRUE.equals(result.get("success"))
                && "live".equals(result.get("status"))) {
            return 0;
        }
        if (result != null && "overloaded".equals(result.get("status"))) {
            return 75;
        }
        if (result != null
                && ("offline".equals(result.get("status")) || "restricted".equals(result.get("status")))) {
            return 1;
        }
        return 2;
    }

    public static Map<String, Object> classifyDirectLiveState(
            String username,
            String currentPath,
            Object title,
            Object bodyText,
            boolean successfulStreamResponse
    ) {
        String expectedPath = "/@" + username + "/live";
        if (!java.util.Objects.equals(currentPath, expectedPath)) {
            return statusReason("offline", "target live page redirected");
        }
        if (successfulStreamResponse) {
            return statusReason("live", "successful TikTok CDN stream response");
        }

        String normalizedBody = (jsTruthy(bodyText) ? jsString(bodyText) : "")
                .replaceAll("(?U)\\s+", " ")
                .toLowerCase(Locale.ROOT);
        String normalizedTitle = (jsTruthy(title) ? jsString(title) : "").toLowerCase(Locale.ROOT);
        boolean accountLiveTitle = normalizedTitle.contains(
                "(@" + username.toLowerCase(Locale.ROOT) + ") is live"
        );

        List<String> endedMarkers = Arrays.asList(
                "live has ended",
                "das live ist beendet",
                "live wurde beendet",
                "dieses live ist beendet",
                "stream has ended"
        );
        for (String marker : endedMarkers) {
            if (normalizedBody.contains(marker)) {
                return statusReason("offline", "target live page reports ended stream");
            }
        }

        List<String> restrictionMarkers = Arrays.asList(
                "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
                "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
                "bei tiktok anmelden",
                "melde dich an für das volle live-erlebnis",
                "melde dich an für das vollständige erlebnis",
                "this live may contain content that could be uncomfortable",
                "log in to tiktok",
                "log in for the full live experience",
                "mature content",
                "age-restricted",
                "viewer discretion"
        );
        if (accountLiveTitle) {
            for (String marker : restrictionMarkers) {
                if (normalizedBody.contains(marker)) {
                    return statusReason("restricted", "target live page requires authentication");
                }
            }
            return statusReason(
                    "restricted",
                    "target is live but no accessible media response was available"
            );
        }
        return statusReason("offline", "no account-specific live signal");
    }

    public static Map<String, Object> classifyDirectLiveState(Map<String, ?> input) {
        return classifyDirectLiveState(
                input.get("username") == null ? null : jsString(input.get("username")),
                input.get("currentPath") == null ? null : jsString(input.get("currentPath")),
                input.get("title"),
                input.get("bodyText"),
                Boolean.TRUE.equals(input.get("successfulStreamResponse"))
        );
    }

    public static boolean forcedOffline(String method, String username) {
        if (!"1".equals(System.getenv("TIKTOK_TEST_OFFLINE"))) {
            return false;
        }

        Map<String, Object> message = new LinkedHashMap<>();
        message.put("success", false);
        message.put("status", "offline");
        message.put("method", method);
        message.put("username", username);
        message.put("message", "forced offline test mode");
        System.err.println(toJson(message));
        return true;
    }

    private static URI parseUrl(Object value) throws java.net.URISyntaxException {
        String text = jsString(value).trim().replace(" ", "%20");
        URI uri = new URI(text);
        if (!uri.isAbsolute()) {
            throw new java.net.URISyntaxException(text, "URL must be absolute");
        }
        return uri;
    }

    private static Map<String, Object> statusReason(String status, String reason) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("status", status);
        result.put("reason", reason);
        return result;
    }

    private static Map<String, Object> copyStringKeyedEntries(Map<?, ?> input) {
        Map<String, Object> result = new LinkedHashMap<>();
        for (Map.Entry<?, ?> entry : input.entrySet()) {
            if (entry.getKey() instanceof String) {
                result.put((String) entry.getKey(), entry.getValue());
            }
        }
        return result;
    }

    private static boolean jsTruthy(Object value) {
        if (value == null) return false;
        if (value instanceof Boolean) return (Boolean) value;
        if (value instanceof Number) {
            double number = ((Number) value).doubleValue();
            return number != 0 && !Double.isNaN(number);
        }
        if (value instanceof String) return !((String) value).isEmpty();
        return true;
    }

    private static String jsString(Object value) {
        if (value == null) return "null";
        if (value instanceof String) return (String) value;
        if (value instanceof Boolean) return value.toString();
        if (value instanceof Number) {
            double number = ((Number) value).doubleValue();
            if (Double.isNaN(number)) return "NaN";
            if (number == Double.POSITIVE_INFINITY) return "Infinity";
            if (number == Double.NEGATIVE_INFINITY) return "-Infinity";
            if (number == Math.rint(number) && Math.abs(number) < 1e21) {
                return BigDecimal.valueOf(number).toBigInteger().toString();
            }
            return value.toString();
        }
        if (value instanceof List<?>) {
            List<String> parts = new ArrayList<>();
            for (Object item : (List<?>) value) {
                parts.add(item == null ? "" : jsString(item));
            }
            return String.join(",", parts);
        }
        if (value.getClass().isArray()) {
            int length = java.lang.reflect.Array.getLength(value);
            List<String> parts = new ArrayList<>();
            for (int i = 0; i < length; i++) {
                Object item = java.lang.reflect.Array.get(value, i);
                parts.add(item == null ? "" : jsString(item));
            }
            return String.join(",", parts);
        }
        return "[object Object]";
    }

    private static double jsNumber(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).doubleValue();
        if (value instanceof Boolean) return (Boolean) value ? 1 : 0;
        String text = jsString(value).trim();
        if (text.isEmpty()) return 0;
        try {
            if (text.matches("(?i)^[+-]?infinity$")) {
                return text.startsWith("-") ? Double.NEGATIVE_INFINITY : Double.POSITIVE_INFINITY;
            }
            if (text.matches("(?i)^0x[0-9a-f]+$")) {
                return Long.parseUnsignedLong(text.substring(2), 16);
            }
            if (text.matches("(?i)^0b[01]+$")) {
                return Long.parseUnsignedLong(text.substring(2), 2);
            }
            if (text.matches("(?i)^0o[0-7]+$")) {
                return Long.parseUnsignedLong(text.substring(2), 8);
            }
            return Double.parseDouble(text);
        } catch (NumberFormatException error) {
            return Double.NaN;
        }
    }

    private static double roundToThreeDecimals(double value) {
        if (!Double.isFinite(value)) return value;
        return BigDecimal.valueOf(value).setScale(3, RoundingMode.HALF_UP).doubleValue();
    }

    private static String toJson(Object value) {
        if (value == null) return "null";
        if (value instanceof String) return jsonString((String) value);
        if (value instanceof Boolean) return value.toString();
        if (value instanceof Number) {
            double number = ((Number) value).doubleValue();
            if (!Double.isFinite(number)) return "null";
            return value.toString();
        }
        if (value instanceof Map<?, ?>) {
            List<String> parts = new ArrayList<>();
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                if (entry.getKey() instanceof String) {
                    parts.add(jsonString((String) entry.getKey()) + ":" + toJson(entry.getValue()));
                }
            }
            return "{" + String.join(",", parts) + "}";
        }
        if (value instanceof Iterable<?>) {
            List<String> parts = new ArrayList<>();
            for (Object item : (Iterable<?>) value) {
                parts.add(toJson(item));
            }
            return "[" + String.join(",", parts) + "]";
        }
        if (value.getClass().isArray()) {
            List<String> parts = new ArrayList<>();
            int length = java.lang.reflect.Array.getLength(value);
            for (int i = 0; i < length; i++) {
                parts.add(toJson(java.lang.reflect.Array.get(value, i)));
            }
            return "[" + String.join(",", parts) + "]";
        }
        return jsonString(jsString(value));
    }

    private static String jsonString(String value) {
        StringBuilder result = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char ch = value.charAt(i);
            switch (ch) {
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
                    if (ch < 0x20) {
                        result.append(String.format("\\u%04x", (int) ch));
                    } else {
                        result.append(ch);
                    }
            }
        }
        return result.append('"').toString();
    }
}
