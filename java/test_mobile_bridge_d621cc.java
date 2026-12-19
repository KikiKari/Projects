// abstraction-provenance: {"artifact_sha256": "c6feb34c81cfbbc89bcf95b1ccd66bba811d2ec9cf8af3f06f131739a677be17", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "java"}
// test_mobile_bridge.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import javax.script.Compilable;
import javax.script.ScriptEngine;
import javax.script.ScriptEngineManager;
import javax.script.ScriptException;

public class TestMobileBridge {
    public static void main(String[] args) {
        // In Node.js, __dirname is the directory of the script.
        // In Java, we use the current working directory as an approximation.
        Path scriptDir = Paths.get(System.getProperty("user.dir"));
        Path root = scriptDir.resolve("..").normalize();
        Path bridgePath = root.resolve("mobile-shared/webview-bridge.js");

        String source;
        try {
            source = new String(Files.readAllBytes(bridgePath), StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new AssertionError("Failed to read bridge file: " + bridgePath, e);
        }

        // Syntax check: compile the script without executing it.
        ScriptEngineManager manager = new ScriptEngineManager();
        ScriptEngine engine = manager.getEngineByName("JavaScript");
        if (engine == null) {
            engine = manager.getEngineByName("nashorn");
        }
        if (engine == null) {
            throw new IllegalStateException("No JavaScript engine available for syntax check");
        }
        if (!(engine instanceof Compilable)) {
            throw new IllegalStateException("JavaScript engine does not support compilation");
        }
        try {
            ((Compilable) engine).compile(source);
        } catch (ScriptException e) {
            throw new AssertionError("Syntax error in " + bridgePath, e);
        }

        assertTrue(source.contains("location.hostname !== \"www.tiktok.com\""), "Missing origin check");
        assertTrue(source.contains("root.top === root"), "Missing top frame check");
        assertTrue(source.contains("if (!isTop) return"), "Missing isTop guard");
        assertTrue(source.contains("MAX_MESSAGE_BYTES = 64 * 1024"), "Missing MAX_MESSAGE_BYTES");
        assertTrue(source.contains("MAX_AUDIO_SECONDS = 12"), "Missing MAX_AUDIO_SECONDS");
        assertTrue(source.contains("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"), "Missing QUICK_RECOVER_RELOAD_COOLDOWN_MS");
        assertTrue(source.contains("ALLOWED_COMMANDS"), "Missing ALLOWED_COMMANDS");
        assertTrue(source.contains("\"set-auto-reconnect\""), "Missing set-auto-reconnect command");
        assertTrue(source.contains("\"set-limiter\""), "Missing set-limiter command");
        assertTrue(source.contains("\"scan-recommendations\""), "Missing scan-recommendations command");
        assertTrue(source.contains("\"cancel-recommendation-scan\""), "Missing cancel-recommendation-scan command");
        assertTrue(source.contains("MAX_MEDIA_URLS = 12"), "Missing MAX_MEDIA_URLS");
        assertTrue(source.contains("const mediaUrls = new Map()"), "Missing mediaUrls map");
        assertTrue(source.contains("emit(\"media-url\""), "Missing media-url emit");
        assertTrue(source.contains("addEventListener(\"message\""), "Missing message event listener");
        assertTrue(!source.contains(".send ="), "Should not override .send");
        assertTrue(!source.contains("document.cookie"), "Should not access document.cookie");
        assertTrue(!source.contains("localStorage"), "Should not use localStorage");
        assertTrue(source.contains("FORCE_RETURN_KEY = \"tlc-force-return\""), "Missing FORCE_RETURN_KEY");
        assertTrue(source.contains("sessionStorage.getItem(FORCE_RETURN_KEY)"), "Missing sessionStorage.getItem(FORCE_RETURN_KEY)");
        assertTrue(!source.contains("sessionStorage.clear"), "Should not call sessionStorage.clear");
        assertTrue(!source.contains("innerHTML"), "Should not use innerHTML");

        Path parent = root.resolve("..").normalize();
        String iosRootEnv = System.getenv("TLC_IOS_ROOT");
        Path iosBase = iosRootEnv != null ? Paths.get(iosRootEnv) : parent;
        Path iosCopy = iosBase.resolve("mobile/ios/Resources/webview-bridge.js");

        String androidRootEnv = System.getenv("TLC_ANDROID_ROOT");
        Path androidBase = androidRootEnv != null ? Paths.get(androidRootEnv) : parent;
        Path androidCopy = androidBase.resolve("mobile/android/app/src/main/res/raw/webview_bridge.js");

        for (Path copy : new Path[]{iosCopy, androidCopy}) {
            String copySource;
            try {
                copySource = new String(Files.readAllBytes(copy), StandardCharsets.UTF_8);
            } catch (IOException e) {
                throw new AssertionError("Failed to read bridge copy: " + copy, e);
            }
            if (!copySource.equals(source)) {
                throw new AssertionError("Bridge copy drifted: " + copy);
            }
        }

        System.out.println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");
    }

    private static void assertTrue(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
