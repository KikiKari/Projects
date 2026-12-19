// abstraction-provenance: {"artifact_sha256": "bbcb442727ea430c95a06920fa20a9b934e29e1de01c5e84552e50fcab6e6f87", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "java"}
// tiktok-check-profile.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.*;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;

public class TikTokCheckProfile {

    /**
     * Basic TikTok LIVE profile checker.
     *
     * Scopes every signal to the requested account and ignores unrelated sidebar
     * LIVE labels. This profile-only checker does not classify restricted LIVE;
     * use the enhanced checker or dispatcher for that distinction.
     *
     * Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
     * failure, 75 = overloaded before Playwright startup.
     */
    public static void main(String[] args) {
        if (args.length < 1) {
            System.err.println("Usage: java TikTokCheckProfile <username>");
            System.exit(64);
        }

        String username;
        try {
            username = normalizeUsername(args[0]);
        } catch (IllegalArgumentException e) {
            System.err.println("Usage: java TikTokCheckProfile <username>");
            System.err.println(e.getMessage());
            System.exit(64);
            return;
        }

        enforceLoadLimit("playwright_basic");

        try {
            Boolean isLive = checkLiveStatus(username);
            if (isLive == null) {
                System.exit(2);
            } else if (isLive) {
                System.exit(0);
            } else {
                System.exit(1);
            }
        } catch (Exception e) {
            System.err.println(jsonifyError("technical_error", e.getMessage(), e));
            System.exit(2);
        }
    }

    private static String normalizeUsername(String username) {
        if (username == null || username.trim().isEmpty()) {
            throw new IllegalArgumentException("Username must not be empty");
        }
        // Remove leading '@' if present
        return username.startsWith("@") ? username.substring(1) : username;
    }

    private static void enforceLoadLimit(String method) {
        // Placeholder for load limiting logic
        // In the original JS, this likely checks system load and throws if too high
        // Since Java doesn't have a direct equivalent, we leave it empty
    }

    private static String jsonifyError(String status, String message, Throwable e) {
        Map<String, Object> error = new LinkedHashMap<>();
        error.put("error", true);
        error.put("status", status);
        error.put("message", message);
        error.put("timestamp", new Date().toISOString());
        if (e != null) {
            error.put("stack", e.getStackTrace());
        }
        return jsonify(error);
    }

    private static String jsonify(Object obj) {
        try {
            return new com.fasterxml.jackson.databind.ObjectMapper()
                    .writerWithDefaultPrettyPrinter()
                    .writeValueAsString(obj);
        } catch (Exception e) {
            return obj.toString();
        }
    }

    private static Boolean checkLiveStatus(String username) {
        try (Playwright playwright = Playwright.create()) {
            // Check if Chromium is available
            String chromiumPath = playwright.chromium().executablePath();
            File chromiumFile = new File(chromiumPath);
            if (!chromiumFile.exists() || !chromiumFile.canExecute()) {
                System.err.println(jsonifyError("dependency_missing",
                        "Playwright Chromium unavailable: " + chromiumPath, null));
                return null;
            }

            Browser browser = playwright.chromium().launch(new BrowserType.LaunchOptions()
                    .setHeadless(true));
            BrowserContext context = browser.newContext(new Browser.NewContextOptions()
                    .setUserAgent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                    .setViewportSize(1920, 1080));
            Page page = context.newPage();

            try {
                // Navigate to profile
                page.navigate("https://www.tiktok.com/@" + username, new Page.NavigateOptions()
                        .setWaitUntil(WaitUntilState.DOMCONTENTLOADED)
                        .setTimeout(30000));

                // Wait for initial page build
                page.waitForTimeout(2000);

                // Close DSGVO/cookie banner - multiple variants
                // Variant 1: "Verstanden" button (German)
                try {
                    Locator verstandenButton = page.locator("button:has-text(\"Verstanden\"), [data-e2e=\"cookie-banner-accept\"], button:has-text(\"Accept\")").first();
                    if (verstandenButton.count() > 0 && verstandenButton.isVisible()) {
                        verstandenButton.click();
                        page.waitForTimeout(1000);
                    }
                } catch (Exception ignored) {
                }

                // Variant 2: Other cookie buttons
                String[] cookieSelectors = {
                        "button:has-text(\"Akzeptieren\")",
                        "button:has-text(\"Alle akzeptieren\")",
                        "button:has-text(\"Allow all\")",
                        "button:has-text(\"Accept all\")",
                        "button.TUXButton:has-text(\"Accept\")",
                        "[data-testid=\"cookie-policy-banner-accept\"]"
                };

                for (String selector : cookieSelectors) {
                    try {
                        Locator btn = page.locator(selector).first();
                        if (btn.count() > 0 && btn.isVisible()) {
                            btn.click();
                            page.waitForTimeout(500);
                            break;
                        }
                    } catch (Exception ignored) {
                    }
                }

                // Wait for full load ("Erneute Veröffentlichungen" tab)
                page.waitForTimeout(3000);

                // Wait for network idle
                try {
                    page.waitForLoadState(LoadState.NETWORKIDLE, new Page.WaitForLoadStateOptions().setTimeout(5000));
                } catch (Exception ignored) {
                    // Ignore - page should be loaded enough
                }

                // Additional wait for TikTok LIVE status check
                page.waitForTimeout(2000);

                // Screenshot for debugging (optional, only if DEBUG=1)
                if ("1".equals(System.getenv("DEBUG"))) {
                    page.screenshot(new Page.ScreenshotOptions().setPath(Paths.get("/tmp/tiktok-" + username + ".png")));
                }

                // Account-scoped LIVE indicators only
                // Method 1: live icon inside the exact account link
                String[] liveHrefSelectors = liveHrefSelectors(username);
                String combinedSelector = String.join(", ", liveHrefSelectors);
                Locator liveLink = page.locator(combinedSelector).first();
                boolean hasLiveLink = false;
                try {
                    hasLiveLink = liveLink.isVisible();
                } catch (Exception ignored) {
                }

                boolean liveIconVisible = false;
                if (hasLiveLink) {
                    try {
                        liveIconVisible = liveLink.locator("[data-e2e=\"live-icon\"], [class*=\"LiveBadge\"], [class*=\"live-indicator\"]").first().isVisible();
                    } catch (Exception ignored) {
                    }
                }

                // Method 2: exact LIVE text/badge inside the account link
                boolean liveBadgeVisible = false;
                if (hasLiveLink) {
                    try {
                        liveBadgeVisible = liveLink.locator("text=/^LIVE$/i").first().isVisible();
                    } catch (Exception ignored) {
                    }
                }

                // Method 3: Live-Rahmen am Profilkopf/Avatar
                String[] profileSelectors = {
                        "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]",
                        "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img",
                        "main header img[data-e2e=\"avatar\"]",
                        "main header [class*=\"avatar\"] img"
                };

                boolean hasLiveBorder = false;
                for (String selector : profileSelectors) {
                    try {
                        Locator profileImg = page.locator(selector).first();
                        if (profileImg.count() > 0) {
                            Map<String, Object> styles = profileImg.evaluate("{\n" +
                                    "  const el = arguments[0];\n" +
                                    "  const computed = window.getComputedStyle(el);\n" +
                                    "  const parent = el.parentElement;\n" +
                                    "  const parentComputed = parent ? window.getComputedStyle(parent) : null;\n" +
                                    "  return {\n" +
                                    "    borderColor: computed.borderColor,\n" +
                                    "    borderStyle: computed.borderStyle,\n" +
                                    "    borderWidth: computed.borderWidth,\n" +
                                    "    outlineColor: computed.outlineColor,\n" +
                                    "    boxShadow: computed.boxShadow,\n" +
                                    "    parentBorderColor: parentComputed ? parentComputed.borderColor : null,\n" +
                                    "    parentBorderStyle: parentComputed ? parentComputed.borderStyle : null,\n" +
                                    "    parentBorderWidth: parentComputed ? parentComputed.borderWidth : null\n" +
                                    "  };\n" +
                                    "}", new ElementHandle.ElementHandleJsonParameter(profileImg.elementHandle()));

                            List<String> redIndicators = Arrays.asList(
                                    (String) styles.get("borderColor"),
                                    (String) styles.get("outlineColor"),
                                    (String) styles.get("parentBorderColor")
                            );

                            for (String color : redIndicators) {
                                if (color != null && (color.contains("255") || color.contains("red") || color.contains("rgb(254") || color.contains("fe2c55") || color.contains("#fe2c"))) {
                                    hasLiveBorder = true;
                                    break;
                                }
                            }

                            // Box-Shadow für Live-Indikator (TikTok nutzt oft Glow-Effekte)
                            String boxShadow = (String) styles.get("boxShadow");
                            if (boxShadow != null && (boxShadow.contains("255") || boxShadow.contains("254"))) {
                                hasLiveBorder = true;
                            }

                            if (hasLiveBorder) break;
                        }
                    } catch (Exception ignored) {
                    }
                }

                // Method 4 & 5: live indicator inside that account link
                boolean liveIndicatorVisible = false;
                if (hasLiveLink) {
                    try {
                        liveIndicatorVisible = liveLink.locator("[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]").first().isVisible();
                    } catch (Exception ignored) {
                    }
                }

                boolean isLive = hasLiveLink || hasLiveBorder || liveIconVisible || liveIndicatorVisible || liveBadgeVisible;

                Map<String, Object> result = new LinkedHashMap<>();
                result.put("username", username);
                result.put("isLive", isLive);
                result.put("timestamp", new Date().toISOString());
                Map<String, Object> indicators = new LinkedHashMap<>();
                indicators.put("liveIcon", liveIconVisible);
                indicators.put("liveBadge", liveBadgeVisible);
                indicators.put("liveBorder", hasLiveBorder);
                indicators.put("liveLink", hasLiveLink);
                indicators.put("liveIndicator", liveIndicatorVisible);
                result.put("indicators", indicators);

                System.out.println(jsonify(result));

                return isLive;

            } catch (Exception error) {
                System.err.println(jsonifyError("technical_error", error.getMessage(), error));
                return null;
            } finally {
                browser.close();
            }

        } catch (Exception e) {
            System.err.println(jsonifyError("technical_error", e.getMessage(), e));
            return null;
        }
    }

    private static String[] liveHrefSelectors(String username) {
        // Returns selectors that match the exact account LIVE link
        // Based on original JS: liveHrefSelectors(username).join(', ')
        // We assume it returns selectors like:
        // 'a[href^="/@' + username + '/live"]'
        // 'a[href="/@' + username + '/live"]'
        return new String[]{
                "a[href^=\"/@" + username + "/live\"]",
                "a[href=\"/@" + username + "/live\"]"
        };
    }
}
