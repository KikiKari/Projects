// abstraction-provenance: {"artifact_sha256": "88fb5aaa17ef3d471cc70de2c89f371463cc528ce569a3bfc34aea80bb677ac7", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "java"}
// tiktok-get-stream.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.Browser;
import com.microsoft.playwright.BrowserContext;
import com.microsoft.playwright.BrowserType;
import com.microsoft.playwright.ElementHandle;
import com.microsoft.playwright.Page;
import com.microsoft.playwright.Playwright;
import com.microsoft.playwright.options.LoadState;

import java.net.URI;
import java.nio.file.Files;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public final class TikTokGetStream {
    private static final String METHOD = "playwright_network_basic";
    private static final String USER_AGENT =
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                    + "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";

    private TikTokGetStream() {
    }

    public static void main(String[] args) {
        final String username;
        try {
            username = normalizeUsername(args.length > 0 ? args[0] : null);
        } catch (IllegalArgumentException error) {
            System.err.println("Usage: java TikTokGetStream <username>");
            System.err.println(error.getMessage());
            System.exit(64);
            return;
        }

        enforceLoadLimit(METHOD);

        boolean jsonOutput = false;
        for (String arg : args) {
            if ("--json".equals(arg)) {
                jsonOutput = true;
                break;
            }
        }

        if (forcedOffline(METHOD, username)) {
            System.exit(1);
            return;
        }

        System.exit(getStreamUrl(username, jsonOutput));
    }

    private static int getStreamUrl(String username, boolean jsonOutput) {
        Playwright playwright = null;
        Browser browser = null;

        try {
            playwright = Playwright.create();
            BrowserType chromium = playwright.chromium();

            try {
                if (!Files.isExecutable(chromium.executablePath())) {
                    throw new IllegalStateException("Chromium executable is not executable");
                }
            } catch (Exception error) {
                Map<String, Object> result = new LinkedHashMap<>();
                result.put("error", true);
                result.put("status", "dependency_missing");
                result.put("method", METHOD);
                result.put("message", "Playwright Chromium unavailable: " + error.getMessage());
                result.put("timestamp", now());
                System.err.println(toJson(result));
                return 2;
            }

            browser = chromium.launch(new BrowserType.LaunchOptions().setHeadless(true));
            BrowserContext context = browser.newContext(
                    new Browser.NewContextOptions().setUserAgent(USER_AGENT));
            Page page = context.newPage();

            List<StreamResponse> flvUrls = new ArrayList<>();
            int maxCollectedUrls = 100;

            // Monitor network traffic for FLV streams.
            page.onResponse(response -> {
                String url = response.url();
                int status = response.status();
                if (flvUrls.size() < maxCollectedUrls && isSuccessfulStreamResponse(status, url)) {
                    flvUrls.add(new StreamResponse(url, status, now()));
                }
            });

            // Navigate to the live page.
            page.navigate(
                    "https://www.tiktok.com/@" + username + "/live",
                    new Page.NavigateOptions()
                            .setWaitUntil(LoadState.LOAD)
                            .setTimeout(60000));

            // Wait for potential consent dialogs.
            page.waitForTimeout(3000);

            // Accept cookies if present.
            ElementHandle acceptButton = page.querySelector("button[data-e2e=\"cookie-banner-accept\"]");
            if (acceptButton != null) {
                acceptButton.click();
                page.waitForTimeout(1000);
            }

            // Wait for the stream to load (typically 5–10 seconds).
            page.waitForTimeout(8000);

            // Try to trigger video playback if needed.
            ElementHandle video = page.querySelector("video");
            if (video != null) {
                try {
                    video.evaluate("v => v.play()");
                } catch (RuntimeException ignored) {
                    // Ignore autoplay failures.
                }
                page.waitForTimeout(3000);
            }

            if (!flvUrls.isEmpty()) {
                // Deduplicate URLs.
                Map<String, StreamResponse> uniqueByUrl = new LinkedHashMap<>();
                for (StreamResponse item : flvUrls) {
                    uniqueByUrl.put(item.url, item);
                }
                List<StreamResponse> uniqueUrls = new ArrayList<>(uniqueByUrl.values());

                // Sort by quality indicator, if present in the URL.
                uniqueUrls.sort(Comparator.comparingInt(
                        (StreamResponse item) -> qualityNumber(item.url)).reversed());

                List<Map<String, Object>> streams = new ArrayList<>();
                for (StreamResponse item : uniqueUrls.subList(0, Math.min(10, uniqueUrls.size()))) {
                    Map<String, Object> stream = new LinkedHashMap<>();
                    stream.put("url", item.url);
                    stream.put("status", item.status);
                    stream.put("timestamp", item.timestamp);
                    stream.put("quality", qualityKeyFromUrl(item.url));
                    streams.add(stream);
                }

                Map<String, Object> result = new LinkedHashMap<>();
                result.put("success", true);
                result.put("status", "live");
                result.put("method", "playwright");
                result.put("username", username);
                result.put("isLive", true);
                result.put("streamCount", uniqueUrls.size());
                // Keep the full signed URL; TikTok stream URLs need their query string.
                result.put("streams", streams);
                result.put("url", uniqueUrls.get(0).url);
                result.put("timestamp", now());
                System.out.println(jsonOutput ? toJson(result) : uniqueUrls.get(0).url);
                return 0;
            }

            Map<String, Object> result = new LinkedHashMap<>();
            result.put("success", false);
            result.put("status", "offline");
            result.put("method", "playwright");
            result.put("username", username);
            result.put("isLive", false);
            result.put("error", "No stream URLs found - user may not be live");
            result.put("timestamp", now());
            System.err.println(toJson(result));
            return 1;
        } catch (Exception error) {
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("error", true);
            result.put("status", "technical_error");
            result.put("method", "playwright");
            result.put("message", error.getMessage() == null ? error.toString() : error.getMessage());
            result.put("timestamp", now());
            System.err.println(toJson(result));
            return 2;
        } finally {
            if (browser != null) {
                try {
                    browser.close();
                } catch (RuntimeException ignored) {
                    // Preserve the original result if closing the browser fails.
                }
            }
            if (playwright != null) {
                try {
                    playwright.close();
                } catch (RuntimeException ignored) {
                    // Preserve the original result if closing Playwright fails.
                }
            }
        }
    }

    private static String normalizeUsername(String input) {
        if (input == null) {
            throw new IllegalArgumentException("Username is required");
        }

        String username = input.trim();
        while (username.startsWith("@")) {
            username = username.substring(1);
        }

        if (username.isEmpty() || !username.matches("[A-Za-z0-9._]+")) {
            throw new IllegalArgumentException("Invalid username");
        }
        return username;
    }

    private static void enforceLoadLimit(String method) {
        String reached = System.getenv("TIKTOK_LOAD_LIMIT_REACHED");
        if (isTruthy(reached)) {
            System.exit(75);
        }
    }

    private static boolean forcedOffline(String method, String username) {
        String forced = System.getenv("TIKTOK_FORCE_OFFLINE");
        if (!isTruthy(forced)) {
            return false;
        }

        if ("true".equalsIgnoreCase(forced.trim()) || "1".equals(forced.trim())
                || "yes".equalsIgnoreCase(forced.trim())) {
            return true;
        }

        for (String name : forced.split(",")) {
            if (username.equalsIgnoreCase(name.trim().replaceFirst("^@", ""))) {
                return true;
            }
        }
        return false;
    }

    private static boolean isTruthy(String value) {
        return value != null
                && ("1".equals(value.trim())
                || "true".equalsIgnoreCase(value.trim())
                || "yes".equalsIgnoreCase(value.trim()));
    }

    private static boolean isSuccessfulStreamResponse(int status, String url) {
        if (status < 200 || status >= 300) {
            return false;
        }

        try {
            URI uri = URI.create(url);
            String host = uri.getHost();
            String path = uri.getPath();
            if (!"https".equalsIgnoreCase(uri.getScheme())
                    || host == null
                    || path == null
                    || !path.toLowerCase().endsWith(".flv")) {
                return false;
            }

            String normalizedHost = host.toLowerCase();
            return normalizedHost.endsWith("tiktokcdn.com")
                    || normalizedHost.endsWith("tiktokcdn-us.com")
                    || normalizedHost.endsWith("tiktokv.com");
        } catch (IllegalArgumentException error) {
            return false;
        }
    }

    private static int qualityNumber(String url) {
        Matcher matcher = Pattern.compile("(\\d+)p").matcher(url);
        if (!matcher.find()) {
            return 0;
        }
        try {
            return Integer.parseInt(matcher.group(1));
        } catch (NumberFormatException error) {
            return 0;
        }
    }

    private static String qualityKeyFromUrl(String url) {
        Matcher matcher = Pattern.compile("(\\d+)p").matcher(url);
        return matcher.find() ? matcher.group(1) + "p" : "unknown";
    }

    private static String now() {
        return Instant.now().toString();
    }

    private static String toJson(Object value) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String) {
            return "\"" + escapeJson((String) value) + "\"";
        }
        if (value instanceof Number || value instanceof Boolean) {
            return value.toString();
        }
        if (value instanceof Map<?, ?>) {
            StringBuilder json = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                if (!first) {
                    json.append(',');
                }
                first = false;
                json.append(toJson(String.valueOf(entry.getKey())))
                        .append(':')
                        .append(toJson(entry.getValue()));
            }
            return json.append('}').toString();
        }
        if (value instanceof Iterable<?>) {
            StringBuilder json = new StringBuilder("[");
            boolean first = true;
            for (Object item : (Iterable<?>) value) {
                if (!first) {
                    json.append(',');
                }
                first = false;
                json.append(toJson(item));
            }
            return json.append(']').toString();
        }
        return toJson(value.toString());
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
                        escaped.append(String.format("\\u%04x", (int) character));
                    } else {
                        escaped.append(character);
                    }
            }
        }
        return escaped.toString();
    }

    private static final class StreamResponse {
        private final String url;
        private final int status;
        private final String timestamp;

        private StreamResponse(String url, int status, String timestamp) {
            this.url = url;
            this.status = status;
            this.timestamp = timestamp;
        }
    }
}
