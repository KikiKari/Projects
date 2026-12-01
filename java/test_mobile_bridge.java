// abstraction-provenance: {"artifact_sha256": "79457bc9b6ec710ff6aa4c018577ac7cfe2213af6446c23899abd854268db333", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "java"}
// test_mobile_bridge.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.List;

public class TestMobileBridge {
    public static void main(String[] args) throws IOException {
        // Entsprechend dem ursprünglichen __dirname, verwenden wir das aktuelle Arbeitsverzeichnis
        Path root = Paths.get("").toAbsolutePath().getParent();
        Path bridgePath = root.resolve("mobile-shared").resolve("webview-bridge.js");
        
        String source = new String(Files.readAllBytes(bridgePath));

        // Prüfe, ob der Quelltext bestimmte Inhalte enthält
        assertContains(source, "location.hostname !== \"www.tiktok.com\"");
        assertContains(source, "root.top === root");
        assertContains(source, "if (!isTop) return");
        assertContains(source, "MAX_MESSAGE_BYTES = 64 * 1024");
        assertContains(source, "MAX_AUDIO_SECONDS = 12");
        assertContains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400");
        assertContains(source, "ALLOWED_COMMANDS");
        assertContains(source, "\"set-auto-reconnect\"");
        assertContains(source, "\"set-limiter\"");
        assertContains(source, "\"scan-recommendations\"");
        assertContains(source, "\"cancel-recommendation-scan\"");
        assertContains(source, "MAX_MEDIA_URLS = 12");
        assertContains(source, "const mediaUrls = new Map()");
        assertContains(source, "emit(\"media-url\"");
        assertContains(source, "addEventListener(\"message\"");
        assertNotContains(source, ".send =");
        assertNotContains(source, "document.cookie");
        assertNotContains(source, "localStorage");
        assertContains(source, "FORCE_RETURN_KEY = \"tlc-force-return\"");
        assertContains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)");
        assertNotContains(source, "sessionStorage.clear");
        assertNotContains(source, "innerHTML");

        // Prüfe Kopien auf anderen Plattformen
        List<Path> copies = Arrays.asList(
            root.getParent().resolve("mobile").resolve("ios").resolve("Resources").resolve("webview-bridge.js"),
            root.getParent().resolve("mobile").resolve("android").resolve("app").resolve("src").resolve("main").resolve("res").resolve("raw").resolve("webview_bridge.js")
        );

        for (Path copy : copies) {
            String copyContent = new String(Files.readAllBytes(copy));
            if (!copyContent.equals(source)) {
                throw new AssertionError("Bridge copy drifted: " + copy.toString());
            }
        }

        System.out.println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");
    }

    private static void assertContains(String source, String substring) {
        if (!source.contains(substring)) {
            throw new AssertionError("Source does not contain: " + substring);
        }
    }

    private static void assertNotContains(String source, String substring) {
        if (source.contains(substring)) {
            throw new AssertionError("Source should not contain: " + substring);
        }
    }
}
