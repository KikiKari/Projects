// abstraction-provenance: {"artifact_sha256": "6a28715d6ce8fbd9e7fd6d1da9921c5062e42b2c56a2ecfa1c68e5979bcfa778", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "java"}
// tiktok-common.test.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import com.microsoft.playwright.Browser;
import com.microsoft.playwright.BrowserType;
import com.microsoft.playwright.Page;
import com.microsoft.playwright.Playwright;

import java.util.List;
import java.util.Map;

public class TikTokCommonTest {
    private static void assertStrictEquals(Object expected, Object actual) {
        assertStrictEquals(expected, actual, null);
    }

    private static void assertStrictEquals(Object expected, Object actual, String message) {
        if (expected == null ? actual != null : !expected.equals(actual)) {
            throw new AssertionError(message != null
                    ? message
                    : "Expected <" + expected + "> but got <" + actual + ">");
        }
    }

    private static void assertThrows(Runnable action) {
        try {
            action.run();
        } catch (Throwable expected) {
            return;
        }
        throw new AssertionError("Expected an exception to be thrown");
    }

    private static Map<String, Object> object(Object... entries) {
        java.util.Map<String, Object> result = new java.util.HashMap<>();
        for (int i = 0; i < entries.length; i += 2) {
            result.put((String) entries[i], entries[i + 1]);
        }
        return result;
    }

    private static void runTests() {
        assertStrictEquals("example_creator", TikTokCommon.normalizeUsername("@example_creator"));
        assertStrictEquals("example_creator", TikTokCommon.normalizeUsername(" example_creator "));
        assertThrows(() -> TikTokCommon.normalizeUsername("example_creator;id"));

        assertStrictEquals(
                List.of(
                        "a[href=\"/@example_creator/live\"]",
                        "a[href^=\"/@example_creator/live?\"]"
                ),
                TikTokCommon.liveHrefSelectors("example_creator")
        );

        assertStrictEquals(
                true,
                TikTokCommon.loadState(object(
                        "TIKTOK_TEST_LOAD_PER_CPU", "2",
                        "TIKTOK_MAX_LOAD_PER_CPU", "1.5"
                )).get("overloaded")
        );

        assertStrictEquals(
                true,
                TikTokCommon.isAllowedStreamUrl(
                        "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x"
                )
        );
        assertStrictEquals(
                false,
                TikTokCommon.isAllowedStreamUrl(
                        "https://attacker.example/path/tiktokcdn/video.flv"
                )
        );
        assertStrictEquals(
                false,
                TikTokCommon.isAllowedStreamUrl(
                        "http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv"
                )
        );

        String allowedUrl =
                "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x";
        assertStrictEquals(true, TikTokCommon.isSuccessfulStreamResponse(200, allowedUrl));
        assertStrictEquals(true, TikTokCommon.isSuccessfulStreamResponse(206, allowedUrl));
        assertStrictEquals(false, TikTokCommon.isSuccessfulStreamResponse(404, allowedUrl));

        assertStrictEquals(
                "technical_error",
                TikTokCommon.normalizeExtractorResult(
                        object("success", "false", "status", "offline"),
                        "streamlink",
                        "example_creator"
                ).get("status")
        );
        assertStrictEquals(
                "technical_error",
                TikTokCommon.normalizeExtractorResult(
                        object("success", true, "status", "live"),
                        "streamlink",
                        "example_creator"
                ).get("status")
        );

        Map<String, Object> offlineResult = TikTokCommon.normalizeExtractorResult(
                object("success", false, "status", "offline", "url", allowedUrl),
                "streamlink",
                "example_creator"
        );
        assertStrictEquals("offline", offlineResult.get("status"));
        assertStrictEquals(null, offlineResult.get("url"));

        assertStrictEquals(
                "live",
                TikTokCommon.normalizeExtractorResult(
                        object("success", true, "status", "live", "url", allowedUrl),
                        "streamlink",
                        "example_creator"
                ).get("status")
        );

        assertStrictEquals(
                "offline",
                TikTokCommon.classifyFinalFailure(List.of(
                        object("status", "offline"),
                        object("status", "dependency_missing")
                ))
        );

        assertStrictEquals(
                1,
                TikTokCommon.exitCodeForResult(
                        object("success", false, "status", "restricted")
                )
        );
        assertStrictEquals(
                2,
                TikTokCommon.exitCodeForResult(
                        object("success", false, "status", "technical_error")
                )
        );

        assertStrictEquals(
                "restricted",
                TikTokCommon.classifyDirectLiveState(object(
                        "username", "example_creator",
                        "currentPath", "/@example_creator/live",
                        "title", "Example (@example_creator) is LIVE - TikTok LIVE",
                        "bodyText", "Dieses LIVE enthält Themen, die unangenehm sein könnten.",
                        "successfulStreamResponse", false
                )).get("status")
        );
        assertStrictEquals(
                "offline",
                TikTokCommon.classifyDirectLiveState(object(
                        "username", "example_creator",
                        "currentPath", "/@example_creator/live",
                        "title", "Example (@example_creator) is LIVE - TikTok LIVE",
                        "bodyText", "LIVE has ended",
                        "successfulStreamResponse", false
                )).get("status")
        );
        assertStrictEquals(
                "live",
                TikTokCommon.classifyDirectLiveState(object(
                        "username", "example_creator",
                        "currentPath", "/@example_creator/live",
                        "title", "Example (@example_creator) is LIVE - TikTok LIVE",
                        "bodyText", "Suggested LIVE creators",
                        "successfulStreamResponse", true
                )).get("status")
        );

        try (Playwright playwright = Playwright.create()) {
            Browser browser = playwright.chromium().launch(
                    new BrowserType.LaunchOptions().setHeadless(true)
            );
            try {
                Page page = browser.newPage();
                page.setContent(
                        "<aside><a href=\"/@other_creator/live\"><span>LIVE</span></a></aside>"
                                + "<main><header><h1>example_creator</h1></header></main>"
                );
                String selectors = String.join(
                        ", ",
                        TikTokCommon.liveHrefSelectors("example_creator")
                );
                assertStrictEquals(
                        0,
                        page.locator(selectors).count(),
                        "sidebar LIVE for another account must not match"
                );
            } finally {
                browser.close();
            }
        }
    }

    public static void main(String[] args) {
        try {
            runTests();
        } catch (Throwable error) {
            error.printStackTrace(System.err);
            System.exit(1);
        }
    }
}
