// abstraction-provenance: {"artifact_sha256": "3c6bd8cfdaab26e6506b4aa0d1acf1471bf39dd3487407291681274b6b75e8f8", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "java"}
// tiktok-check-profile.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.Browser;
import com.microsoft.playwright.BrowserContext;
import com.microsoft.playwright.BrowserType;
import com.microsoft.playwright.Locator;
import com.microsoft.playwright.Page;
import com.microsoft.playwright.Playwright;
import com.microsoft.playwright.Response;

import java.net.URI;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Random;
import java.util.regex.Pattern;

public class TiktokCheckProfile {
    private static final Random RANDOM = new Random();
    private static final Pattern USERNAME_PATTERN = Pattern.compile("[A-Za-z0-9._]+");

    private TiktokCheckProfile() {
    }

    public static void main(String[] args) {
        final String username;
        try {
            username = normalizeUsername(args.length > 0 ? args[0] : null);
        } catch (RuntimeException error) {
            System.err.println("Usage: node tiktok-check-profile.js <username>");
            System.err.println(error.getMessage());
            System.exit(64);
            return;
        }

        enforceLoadLimit("playwright_enhanced");
        String status = checkLiveStatus(username);

        if ("live".equals(status)) {
            System.exit(0);
        }
        if ("offline".equals(status) || "restricted".equals(status)) {
            System.exit(1);
        }
        System.exit(2);
    }

    private static String normalizeUsername(String value) {
        if (value == null || value.trim().isEmpty()) {
            throw new IllegalArgumentException("Username is required");
        }

        String username = value.trim();
        if (username.startsWith("@")) {
            username = username.substring(1);
        }
        if (!USERNAME_PATTERN.matcher(username).matches()) {
            throw new IllegalArgumentException("Invalid TikTok username");
        }
        return username;
    }

    private static void enforceLoadLimit(String method) {
        String limitValue = System.getenv("TIKTOK_LOAD_LIMIT");
        if (limitValue == null || limitValue.trim().isEmpty()) {
            return;
        }

        try {
            int limit = Integer.parseInt(limitValue.trim());
            if (limit < 1) {
                throw new IllegalStateException("Load limit exceeded for " + method);
            }
        } catch (NumberFormatException error) {
            throw new IllegalArgumentException("Invalid TIKTOK_LOAD_LIMIT", error);
        }
    }

    private static int humanDelay(int min, int max) {
        return RANDOM.nextInt(max - min + 1) + min;
    }

    private static void delay(int min, int max) {
        try {
            Thread.sleep(humanDelay(min, max));
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
        }
    }

    private static boolean closeDSGVOBanner(Page page) {
        String[] selectors = {
                "button:has-text(\"Verstanden\")",
                "[data-e2e=\"cookie-banner-accept\"]",
                "button:has-text(\"Accept\")",
                "button:has-text(\"Akzeptieren\")",
                "button:has-text(\"Alle akzeptieren\")",
                "button:has-text(\"Allow all\")",
                "button:has-text(\"Accept all\")",
                "button.TUXButton:has-text(\"Accept\")",
                "[data-testid=\"cookie-policy-banner-accept\"]"
        };

        for (String selector : selectors) {
            try {
                Locator button = page.locator(selector).first();
                if (button.count() > 0) {
                    button.click();
                    delay(1000, 2000);
                    return true;
                }
            } catch (RuntimeException ignored) {
                // Weiter probieren.
            }
        }
        return false;
    }

    private static boolean waitForPageReady(Page page) {
        delay(2000, 3000);

        boolean pageReady = false;
        try {
            page.waitForSelector(
                    "text=\"Erneute Veröffentlichungen\"",
                    new Page.WaitForSelectorOptions()
                            .setState(com.microsoft.playwright.options.WaitForSelectorState.VISIBLE)
                            .setTimeout(25000)
            );
            pageReady = true;
        } catch (RuntimeException ignored) {
            try {
                page.waitForSelector(
                        "text=\"Reposts\"",
                        new Page.WaitForSelectorOptions()
                                .setState(com.microsoft.playwright.options.WaitForSelectorState.VISIBLE)
                                .setTimeout(5000)
                );
                pageReady = true;
            } catch (RuntimeException ignoredAgain) {
                try {
                    page.waitForLoadState(
                            com.microsoft.playwright.options.LoadState.NETWORKIDLE,
                            new Page.WaitForLoadStateOptions().setTimeout(10000)
                    );
                } catch (RuntimeException ignoredLast) {
                    // Weiter.
                }
            }
        }

        delay(2000, 3000);
        return pageReady;
    }

    private static Map<String, Object> emptyIndicators() {
        Map<String, Object> indicators = new LinkedHashMap<>();
        indicators.put("liveIcon", false);
        indicators.put("liveBadge", false);
        indicators.put("liveBorder", false);
        indicators.put("liveLink", false);
        indicators.put("liveIndicator", false);
        return indicators;
    }

    private static Map<String, Object> detectLiveStatus(Page page, String username) {
        Map<String, Object> indicators = emptyIndicators();
        String detectionMethod = "none";
        String liveLinkSelector = String.join(", ", liveHrefSelectors(username));

        try {
            Locator liveLink = page.locator(liveLinkSelector).first();
            boolean visible = liveLink.locator(
                    "[data-e2e=\"live-icon\"], [class*=\"LiveBadge\"], [class*=\"live-indicator\"]"
            ).first().isVisible();
            if (visible) {
                indicators.put("liveIcon", true);
                detectionMethod = "live-icon";
                return liveDetection(true, detectionMethod, indicators);
            }
        } catch (RuntimeException ignored) {
            // Weiter prüfen.
        }

        try {
            Locator liveLink = page.locator(liveLinkSelector).first();
            boolean visible = liveLink.locator("text=/^LIVE$/i").first().isVisible();
            if (visible) {
                indicators.put("liveBadge", true);
                detectionMethod = "live-badge";
                return liveDetection(true, detectionMethod, indicators);
            }
        } catch (RuntimeException ignored) {
            // Weiter prüfen.
        }

        try {
            String[] profileSelectors = {
                    "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]",
                    "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img",
                    "main header img[data-e2e=\"avatar\"]",
                    "main header [class*=\"avatar\"] img"
            };

            for (String selector : profileSelectors) {
                Locator profileImage = page.locator(selector).first();
                if (profileImage.count() == 0) {
                    continue;
                }

                @SuppressWarnings("unchecked")
                List<String> styles = (List<String>) profileImage.evaluate(
                        "el => {" +
                                "const c = window.getComputedStyle(el);" +
                                "const p = el.parentElement;" +
                                "const pc = p ? window.getComputedStyle(p) : null;" +
                                "const g = p ? p.parentElement : null;" +
                                "const gc = g ? window.getComputedStyle(g) : null;" +
                                "return [" +
                                "c.borderColor, c.outlineColor, c.boxShadow," +
                                "pc ? pc.borderColor : '', pc ? pc.boxShadow : ''," +
                                "gc ? gc.borderColor : '', gc ? gc.boxShadow : ''" +
                                "];" +
                                "}"
                );

                boolean redColor = false;
                for (int i : new int[]{0, 1, 3, 5}) {
                    if (i < styles.size() && isRed(styles.get(i))) {
                        redColor = true;
                        break;
                    }
                }
                boolean redShadow = false;
                for (int i : new int[]{2, 4, 6}) {
                    if (i < styles.size() && styles.get(i) != null && isRed(styles.get(i))) {
                        redShadow = true;
                        break;
                    }
                }

                if (redColor || redShadow) {
                    indicators.put("liveBorder", true);
                    detectionMethod = "live-border";
                    return liveDetection(true, detectionMethod, indicators);
                }
            }
        } catch (RuntimeException ignored) {
            // Weiter prüfen.
        }

        try {
            Locator liveLink = page.locator(liveLinkSelector).first();
            boolean visible = liveLink.locator(
                    "[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]"
            ).first().isVisible();
            if (visible) {
                indicators.put("liveIndicator", true);
                detectionMethod = "live-indicator";
                return liveDetection(true, detectionMethod, indicators);
            }
        } catch (RuntimeException ignored) {
            // Weiter prüfen.
        }

        try {
            Locator liveLink = page.locator(liveLinkSelector).first();
            if (liveLink.isVisible()) {
                indicators.put("liveLink", true);
                detectionMethod = "live-link";
                return liveDetection(true, detectionMethod, indicators);
            }
        } catch (RuntimeException ignored) {
            // Weiter prüfen.
        }

        return liveDetection(false, detectionMethod, indicators);
    }

    private static boolean isRed(String value) {
        if (value == null || value.isEmpty() || "none".equals(value)) {
            return false;
        }
        String color = value.toLowerCase(Locale.ROOT);
        return color.contains("255")
                || color.contains("red")
                || color.contains("rgb(254")
                || color.contains("fe2c55")
                || color.contains("#fe2c")
                || color.contains("rgb(255, 0")
                || color.contains("rgb(255, 44");
    }

    private static Map<String, Object> liveDetection(
            boolean isLive,
            String detectionMethod,
            Map<String, Object> indicators
    ) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("isLive", isLive);
        result.put("detectionMethod", detectionMethod);
        result.put("indicators", indicators);
        return result;
    }

    private static List<String> liveHrefSelectors(String username) {
        String escaped = username.replace("\\", "\\\\").replace("\"", "\\\"");
        String path = "/@" + escaped + "/live";
        return Arrays.asList(
                "a[href=\"" + path + "\"]",
                "a[href=\"https://www.tiktok.com" + path + "\"]",
                "a[href^=\"https://www.tiktok.com" + path + "?\"]"
        );
    }

    private static Map<String, Object> inspectDirectLiveState(Page page, String username) {
        final boolean[] successfulStreamResponse = {false};
        java.util.function.Consumer<Response> responseHandler = response -> {
            if (isSuccessfulStreamResponse(response.status(), response.url())) {
                successfulStreamResponse[0] = true;
            }
        };

        page.onResponse(responseHandler);
        try {
            page.navigate(
                    "https://www.tiktok.com/@" + username + "/live",
                    new Page.NavigateOptions()
                            .setWaitUntil(com.microsoft.playwright.options.WaitUntilState.DOMCONTENTLOADED)
                            .setTimeout(30000)
            );
            delay(8000, 10000);

            URI currentUri = URI.create(page.url());
            String bodyText;
            try {
                bodyText = page.locator("body").innerText();
            } catch (RuntimeException ignored) {
                bodyText = "";
            }

            return classifyDirectLiveState(
                    username,
                    currentUri.getPath() == null ? "" : currentUri.getPath(),
                    page.title(),
                    bodyText,
                    successfulStreamResponse[0]
            );
        } catch (RuntimeException error) {
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("status", "technical_error");
            result.put("reason", error.getMessage() == null ? error.toString() : error.getMessage());
            return result;
        } finally {
            page.offResponse(responseHandler);
        }
    }

    private static boolean isSuccessfulStreamResponse(int status, String url) {
        if (status < 200 || status >= 300 || url == null) {
            return false;
        }

        try {
            URI uri = URI.create(url);
            String host = uri.getHost();
            String path = uri.getPath();
            if (host == null || path == null) {
                return false;
            }
            String normalizedHost = host.toLowerCase(Locale.ROOT);
            boolean allowedHost = normalizedHost.endsWith("tiktokcdn.com")
                    || normalizedHost.endsWith("tiktokv.com")
                    || normalizedHost.endsWith("byteoversea.com")
                    || normalizedHost.endsWith("ibytedtos.com");
            return allowedHost && path.toLowerCase(Locale.ROOT).contains(".flv");
        } catch (IllegalArgumentException ignored) {
            return false;
        }
    }

    private static Map<String, Object> classifyDirectLiveState(
            String username,
            String currentPath,
            String title,
            String bodyText,
            boolean successfulStreamResponse
    ) {
        String text = ((title == null ? "" : title) + " "
                + (bodyText == null ? "" : bodyText)).toLowerCase(Locale.ROOT);

        if (successfulStreamResponse) {
            return stateResult("live", null);
        }

        if (containsAny(text,
                "age restricted", "age-restricted", "age restriction",
                "18+", "log in to view", "log in to watch", "log in to continue",
                "log in to tiktok", "sign in to watch", "sign in to view",
                "this content is unavailable", "content is unavailable",
                "private account", "account is private", "restricted mode")) {
            return stateResult("restricted", "TikTok restricts access to this LIVE stream");
        }

        if (containsAny(text,
                "too many requests", "server is busy", "temporarily unavailable",
                "something went wrong", "try again later", "service unavailable",
                "error 5", "overloaded")) {
            return stateResult("overloaded", "TikTok is temporarily unavailable or overloaded");
        }

        String expectedPath = "/@" + username + "/live";
        String path = currentPath == null ? "" : currentPath;
        if (!path.equalsIgnoreCase(expectedPath)) {
            if (containsAny(path.toLowerCase(Locale.ROOT), "/login", "/signin", "/404")) {
                return stateResult("restricted", "TikTok redirected the LIVE page");
            }
            return stateResult("offline", null);
        }

        if (containsAny(text,
                "this account doesn't have any live videos",
                "this account does not have any live videos",
                "isn't live", "is not live", "not currently live",
                "currently unavailable", "live ended", "ended this live",
                "no longer available", "video unavailable", "page not available",
                "couldn't find this account", "could not find this account")) {
            return stateResult("offline", null);
        }

        return stateResult("offline", null);
    }

    private static boolean containsAny(String text, String... values) {
        for (String value : values) {
            if (text.contains(value)) {
                return true;
            }
        }
        return false;
    }

    private static Map<String, Object> stateResult(String status, String reason) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("status", status);
        if (reason != null) {
            result.put("reason", reason);
        }
        return result;
    }

    private static String checkLiveStatus(String username) {
        Playwright playwright = null;
        Browser browser = null;

        try {
            playwright = Playwright.create();
            Path executable = playwright.chromium().executablePath();
            if (!Files.isRegularFile(executable) || !Files.isExecutable(executable)) {
                throw new IllegalStateException("Executable does not exist or is not executable: " + executable);
            }
        } catch (Exception error) {
            if (playwright != null) {
                playwright.close();
            }
            Map<String, Object> dependencyError = new LinkedHashMap<>();
            dependencyError.put("error", true);
            dependencyError.put("status", "dependency_missing");
            dependencyError.put("method", "playwright_enhanced");
            dependencyError.put("message", "Playwright Chromium unavailable: "
                    + (error.getMessage() == null ? error.toString() : error.getMessage()));
            dependencyError.put("timestamp", Instant.now().toString());
            System.err.println(toJson(dependencyError, 0));
            System.exit(2);
            return "dependency_missing";
        }

        try {
            BrowserType chromium = playwright.chromium();
            browser = chromium.launch(new BrowserType.LaunchOptions().setHeadless(true));

            BrowserContext context = browser.newContext(
                    new Browser.NewContextOptions()
                            .setUserAgent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                                    + "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                            .setViewportSize(1920, 1080)
            );
            Page page = context.newPage();

            page.navigate(
                    "https://www.tiktok.com/@" + username,
                    new Page.NavigateOptions()
                            .setWaitUntil(com.microsoft.playwright.options.WaitUntilState.DOMCONTENTLOADED)
                            .setTimeout(30000)
            );

            boolean bannerClosed = closeDSGVOBanner(page);
            boolean pageReady = waitForPageReady(page);

            if ("1".equals(System.getenv("DEBUG"))) {
                page.screenshot(
                        new Page.ScreenshotOptions()
                                .setPath(Paths.get("/tmp/tiktok-" + username + "-v2.png"))
                                .setFullPage(true)
                );
            }

            Map<String, Object> liveResult = detectLiveStatus(page, username);
            Map<String, Object> directResult = inspectDirectLiveState(page, username);
            String directStatus = String.valueOf(directResult.get("status"));
            boolean live = Boolean.TRUE.equals(liveResult.get("isLive"));
            String finalStatus = "restricted".equals(directStatus)
                    ? "restricted"
                    : (live || "live".equals(directStatus) ? "live" : directStatus);

            Map<String, Object> result = new LinkedHashMap<>();
            result.put("username", username);
            result.put("status", finalStatus);
            result.put("isLive", "live".equals(finalStatus) || "restricted".equals(finalStatus));
            result.put("detectionMethod", "restricted".equals(directStatus)
                    ? "account-live-restricted"
                    : liveResult.get("detectionMethod"));
            result.put("isAgeRestricted", "restricted".equals(finalStatus));
            result.put("ageRestrictionReason", "restricted".equals(finalStatus)
                    ? directResult.get("reason")
                    : null);
            result.put("indicators", liveResult.get("indicators"));
            result.put("bannerClosed", bannerClosed);
            result.put("pageFullyLoaded", pageReady);
            result.put("timestamp", Instant.now().toString());
            result.put("version", "2.1");

            System.out.println(toJson(result, 0));
            return finalStatus;
        } catch (Exception error) {
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("username", username);
            result.put("isLive", false);
            result.put("status", "technical_error");
            result.put("detectionMethod", "error");
            result.put("isAgeRestricted", false);
            result.put("ageRestrictionReason", null);
            result.put("indicators", new LinkedHashMap<String, Object>());
            result.put("error", error.getMessage() == null ? error.toString() : error.getMessage());
            result.put("timestamp", Instant.now().toString());
            result.put("version", 2);
            System.err.println(toJson(result, 0));
            return "technical_error";
        } finally {
            if (browser != null) {
                try {
                    browser.close();
                } catch (RuntimeException ignored) {
                    // Ressourcenabschluss bestmöglich durchführen.
                }
            }
            if (playwright != null) {
                try {
                    playwright.close();
                } catch (RuntimeException ignored) {
                    // Ressourcenabschluss bestmöglich durchführen.
                }
            }
        }
    }

    private static String toJson(Object value, int indent) {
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
            Map<?, ?> map = (Map<?, ?>) value;
            if (map.isEmpty()) {
                return "{}";
            }
            StringBuilder builder = new StringBuilder("{\n");
            int index = 0;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                builder.append(spaces(indent + 2))
                        .append(toJson(String.valueOf(entry.getKey()), indent + 2))
                        .append(": ")
                        .append(toJson(entry.getValue(), indent + 2));
                if (++index < map.size()) {
                    builder.append(',');
                }
                builder.append('\n');
            }
            return builder.append(spaces(indent)).append('}').toString();
        }
        if (value instanceof Iterable<?>) {
            List<Object> values = new ArrayList<>();
            for (Object item : (Iterable<?>) value) {
                values.add(item);
            }
            if (values.isEmpty()) {
                return "[]";
            }
            StringBuilder builder = new StringBuilder("[\n");
            for (int i = 0; i < values.size(); i++) {
                builder.append(spaces(indent + 2))
                        .append(toJson(values.get(i), indent + 2));
                if (i + 1 < values.size()) {
                    builder.append(',');
                }
                builder.append('\n');
            }
            return builder.append(spaces(indent)).append(']').toString();
        }
        return "\"" + escapeJson(value.toString()) + "\"";
    }

    private static String spaces(int count) {
        char[] chars = new char[count];
        Arrays.fill(chars, ' ');
        return new String(chars);
    }

    private static String escapeJson(String value) {
        StringBuilder escaped = new StringBuilder();
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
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
                    if (c < 0x20) {
                        escaped.append(String.format("\\u%04x", (int) c));
                    } else {
                        escaped.append(c);
                    }
            }
        }
        return escaped.toString();
    }
}
