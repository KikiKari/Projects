// abstraction-provenance: {"artifact_sha256": "2f90372dc3a8735031acfef3fd2960d4a0dac5a18c50a02099a91eb84c37940b", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "java"}
// test_mobile_bridge.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public class TestMobileBridge {
    private static void check(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static Path findRoot() throws IOException {
        Path current = Path.of("").toAbsolutePath().normalize();
        for (Path candidate = current; candidate != null; candidate = candidate.getParent()) {
            if (Files.isRegularFile(candidate.resolve("mobile-shared").resolve("webview-bridge.js"))) {
                return candidate;
            }
        }
        throw new IOException("Could not find mobile-shared/webview-bridge.js from " + current);
    }

    private static void checkJavaScriptSyntax(Path bridgePath) throws Exception {
        Process process = new ProcessBuilder("node", "--check", bridgePath.toString())
                .redirectErrorStream(true)
                .start();
        byte[] output = process.getInputStream().readAllBytes();
        int exitCode = process.waitFor();
        check(exitCode == 0, new String(output, StandardCharsets.UTF_8));
    }

    public static void main(String[] args) throws Exception {
        Path root = findRoot();
        Path bridgePath = root.resolve("mobile-shared").resolve("webview-bridge.js");
        String source = Files.readString(bridgePath, StandardCharsets.UTF_8);

        checkJavaScriptSyntax(bridgePath);

        check(source.contains("location.hostname !== \"www.tiktok.com\""), "Expected TikTok hostname guard");
        check(source.contains("root.top === root"), "Expected main-frame check");
        check(source.contains("if (!isTop) return"), "Expected non-main-frame return");
        check(source.contains("MAX_MESSAGE_BYTES = 64 * 1024"), "Expected message size limit");
        check(source.contains("MAX_AUDIO_SECONDS = 12"), "Expected audio duration limit");
        check(source.contains("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"), "Expected quick-recover cooldown");
        check(source.contains("ALLOWED_COMMANDS"), "Expected allowed commands");
        check(source.contains("\"set-auto-reconnect\""), "Expected set-auto-reconnect command");
        check(source.contains("\"set-limiter\""), "Expected set-limiter command");
        check(source.contains("\"scan-recommendations\""), "Expected scan-recommendations command");
        check(source.contains("\"cancel-recommendation-scan\""), "Expected cancel-recommendation-scan command");
        check(source.contains("MAX_MEDIA_URLS = 12"), "Expected media URL limit");
        check(source.contains("const mediaUrls = new Map()"), "Expected media URL map");
        check(source.contains("emit(\"media-url\""), "Expected media-url event");
        check(source.contains("addEventListener(\"message\""), "Expected message event listener");
        check(!source.contains(".send ="), "Unexpected send override");
        check(!source.contains("document.cookie"), "Unexpected cookie access");
        check(!source.contains("localStorage"), "Unexpected localStorage access");
        check(source.contains("FORCE_RETURN_KEY = \"tlc-force-return\""), "Expected force-return key");
        check(source.contains("sessionStorage.getItem(FORCE_RETURN_KEY)"), "Expected force-return storage lookup");
        check(!source.contains("sessionStorage.clear"), "Unexpected sessionStorage clearing");
        check(!source.contains("innerHTML"), "Unexpected innerHTML use");

        List<Path> copies = new ArrayList<>();
        copies.add(root.getParent().resolve("mobile").resolve("ios").resolve("Resources").resolve("webview-bridge.js"));

        String androidRoot = System.getenv("TLC_ANDROID_ROOT");
        if (androidRoot != null) {
            copies.add(Path.of(androidRoot, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"));
        }

        for (Path copy : copies) {
            String copySource = Files.readString(copy, StandardCharsets.UTF_8);
            check(source.equals(copySource), "Bridge copy drifted: " + copy);
        }

        System.out.println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");
    }
}
