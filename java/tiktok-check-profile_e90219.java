// abstraction-provenance: {"artifact_sha256": "297027153361e1d9a7888643650799aa1aeb1010e81fda34160855d73e4c5d03", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "java"}
// tiktok-check-profile.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.Browser;
import com.microsoft.playwright.BrowserContext;
import com.microsoft.playwright.BrowserType;
import com.microsoft.playwright.ElementHandle;
import com.microsoft.playwright.Locator;
import com.microsoft.playwright.Page;
import com.microsoft.playwright.Playwright;

import java.io.PrintWriter;
import java.io.StringWriter;
import java.lang.management.ManagementFactory;
import java.nio.file.Paths;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.Map;
import java.util.regex.Pattern;

public class TikTokCheckProfile {
    private static final DateTimeFormatter TIMESTAMP_FORMAT =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'")
                    .withZone(ZoneOffset.UTC);

    public static void main(String[] args) {
        if (args.length == 0 || args[0].isEmpty()) {
            System.err.println("Usage: node tiktok-check-profile.js <username>");
            System.exit(1);
        }

        String username = args[0].replaceFirst("^@+", "");
        if (username.isEmpty()) {
            System.err.println("Username must not be empty");
            System.exit(1);
        }

        rejectBusyNode();

        try {
            boolean isLive = checkLiveStatus(username);
            System.exit(isLive ? 0 : 1);
        } catch (Throwable error) {
            System.err.println("{\"error\":true,\"message\":\"" + jsonEscape(errorMessage(error))
                    + "\",\"timestamp\":\"" + timestamp() + "\"}");
            System.exit(1);
        }
    }

    private static void rejectBusyNode() {
        double limit = numberFromEnvironment(System.getenv("TIKTOK_MAX_LOAD_PER_CPU"));
        if (!Double.isFinite(limit) || limit <= 0) {
            return;
        }

        int cpuCount = Math.max(1, Runtime.getRuntime().availableProcessors());
        double loadAverage = ManagementFactory.getOperatingSystemMXBean().getSystemLoadAverage();
        double normalizedLoad = loadAverage / cpuCount;
        if (normalizedLoad > limit) {
            System.err.printf("NODE_BUSY normalizedLoad=%.2f limit=%s%n",
                    normalizedLoad, formatNumber(limit));
            System.exit(75);
        }
    }

    private static double numberFromEnvironment(String value) {
        if (value == null) {
            return Double.NaN;
        }
        String trimmed = value.trim();
        if (trimmed.isEmpty()) {
            return 0;
        }
        try {
            if (trimmed.matches("(?i)[+-]?0x[0-9a-f]+")) {
                boolean negative = trimmed.startsWith("-");
                String hex = trimmed.replaceFirst("^[+-]?0[xX]", "");
                double parsed = Long.parseUnsignedLong(hex, 16);
                return negative ? -parsed : parsed;
            }
            return Double.parseDouble(trimmed);
        } catch (NumberFormatException ignored) {
            return Double.NaN;
        }
    }

    private static String formatNumber(double value) {
        if (value == Math.rint(value)) {
            return String.format("%.0f", value);
        }
        return Double.toString(value);
    }

    private static boolean checkLiveStatus(String username) {
        Playwright playwright = Playwright.create();
        Browser browser = playwright.chromium().launch(
                new BrowserType.LaunchOptions().setHeadless(true));
        BrowserContext context = browser.newContext(
                new Browser.NewContextOptions()
                        .setUserAgent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                        .setViewportSize(1920, 1080));
        Page page = context.newPage();

        try {
            page.navigate("https://www.tiktok.com/@" + username,
                    new Page.NavigateOptions()
                            .setWaitUntil(Page.WaitUntilState.DOMCONTENTLOADED)
                            .setTimeout(30000));

            page.waitForTimeout(2000);

            ElementHandle verstandenButton = page.querySelector(
                    "button:has-text(\"Verstanden\"), [data-e2e=\"cookie-banner-accept\"], button:has-text(\"Accept\")");
            if (verstandenButton != null) {
                try {
                    verstandenButton.click();
                } catch (RuntimeException ignored) {
                }
                page.waitForTimeout(1000);
            }

            String[] cookieSelectors = {
                    "button:has-text(\"Akzeptieren\")",
                    "button:has-text(\"Alle akzeptieren\")",
                    "button:has-text(\"Allow all\")",
                    "button:has-text(\"Accept all\")",
                    "button.TUXButton:has-text(\"Accept\")",
                    "[data-testid=\"cookie-policy-banner-accept\"]"
            };

            for (String selector : cookieSelectors) {
                ElementHandle button = page.querySelector(selector);
                if (button != null) {
                    try {
                        button.click();
                    } catch (RuntimeException ignored) {
                    }
                    page.waitForTimeout(500);
                    break;
                }
            }

            page.waitForTimeout(3000);

            try {
                page.waitForLoadState(Page.LoadState.NETWORKIDLE,
                        new Page.WaitForLoadStateOptions().setTimeout(5000));
            } catch (RuntimeException ignored) {
                // Ignorieren - Seite sollte trotzdem genug geladen sein
            }

            page.waitForTimeout(2000);

            if ("1".equals(System.getenv("DEBUG"))) {
                page.screenshot(new Page.ScreenshotOptions()
                        .setPath(Paths.get("/tmp/tiktok-" + username + ".png")));
            }

            Locator profileScope = page.locator(
                    "[data-e2e=\"creator-page-header\"], [data-e2e=\"profile-avatar\"]");

            boolean liveIconVisible = isVisibleSafely(
                    profileScope.locator("[data-e2e=\"live-icon\"]").first());

            boolean liveBadgeVisible = isVisibleSafely(
                    profileScope.getByText(Pattern.compile("^LIVE$", Pattern.CASE_INSENSITIVE)).first());

            String[] profileSelectors = {
                    "img[data-e2e=\"avatar\"]",
                    "div[data-e2e=\"profile-avatar\"] img",
                    "[data-e2e=\"creator-page-header\"] img[alt*=\"profile\"]"
            };

            boolean hasLiveBorder = false;
            for (String selector : profileSelectors) {
                ElementHandle profileImg = page.querySelector(selector);
                if (profileImg != null) {
                    Object result = profileImg.evaluate(
                            "el => {" +
                                    "const computed = window.getComputedStyle(el);" +
                                    "const parent = el.parentElement;" +
                                    "const parentComputed = parent ? window.getComputedStyle(parent) : null;" +
                                    "return {" +
                                    "borderColor: computed.borderColor," +
                                    "outlineColor: computed.outlineColor," +
                                    "boxShadow: computed.boxShadow," +
                                    "parentBorderColor: parentComputed ? parentComputed.borderColor : null" +
                                    "};" +
                                    "}");
                    Map<?, ?> styles = (Map<?, ?>) result;

                    Object[] redIndicators = {
                            styles.get("borderColor"),
                            styles.get("outlineColor"),
                            styles.get("parentBorderColor")
                    };

                    for (Object colorValue : redIndicators) {
                        if (colorValue != null) {
                            String color = colorValue.toString();
                            if (color.contains("255") || color.contains("red")
                                    || color.contains("rgb(254") || color.contains("fe2c55")
                                    || color.contains("#fe2c")) {
                                hasLiveBorder = true;
                                break;
                            }
                        }
                    }

                    Object boxShadowValue = styles.get("boxShadow");
                    if (boxShadowValue != null) {
                        String boxShadow = boxShadowValue.toString();
                        if (boxShadow.contains("255") || boxShadow.contains("254")) {
                            hasLiveBorder = true;
                        }
                    }

                    if (hasLiveBorder) {
                        break;
                    }
                }
            }

            boolean hasLiveLink = page.querySelector("a[href*=\"/@" + username + "/live\"]") != null;

            boolean liveIndicatorVisible = isVisibleSafely(
                    profileScope.locator("[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]").first());

            boolean isLive = liveIconVisible || liveBadgeVisible || hasLiveBorder
                    || hasLiveLink || liveIndicatorVisible;

            System.out.println("{\n"
                    + "  \"username\": \"" + jsonEscape(username) + "\",\n"
                    + "  \"isLive\": " + isLive + ",\n"
                    + "  \"timestamp\": \"" + timestamp() + "\",\n"
                    + "  \"indicators\": {\n"
                    + "    \"liveIcon\": " + liveIconVisible + ",\n"
                    + "    \"liveBadge\": " + liveBadgeVisible + ",\n"
                    + "    \"liveBorder\": " + hasLiveBorder + ",\n"
                    + "    \"liveLink\": " + hasLiveLink + ",\n"
                    + "    \"liveIndicator\": " + liveIndicatorVisible + "\n"
                    + "  }\n"
                    + "}");

            browser.close();
            playwright.close();
            return isLive;
        } catch (Throwable error) {
            try {
                browser.close();
            } catch (Throwable ignored) {
            }
            try {
                playwright.close();
            } catch (Throwable ignored) {
            }

            System.err.println("{\"error\":true,\"message\":\"" + jsonEscape(errorMessage(error))
                    + "\",\"stack\":\"" + jsonEscape(stackTrace(error))
                    + "\",\"timestamp\":\"" + timestamp() + "\"}");
            System.exit(1);
            return false;
        }
    }

    private static boolean isVisibleSafely(Locator locator) {
        try {
            return locator.isVisible();
        } catch (RuntimeException ignored) {
            return false;
        }
    }

    private static String timestamp() {
        return TIMESTAMP_FORMAT.format(Instant.now());
    }

    private static String errorMessage(Throwable error) {
        return error.getMessage() == null ? error.toString() : error.getMessage();
    }

    private static String stackTrace(Throwable error) {
        StringWriter writer = new StringWriter();
        error.printStackTrace(new PrintWriter(writer));
        return writer.toString();
    }

    private static String jsonEscape(String value) {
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
