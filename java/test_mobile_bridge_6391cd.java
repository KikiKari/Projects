// abstraction-provenance: {"artifact_sha256": "6d898dc94520d9104403f9375ed5a2a63a6665e4229c17e8b3e7be6101a98aad", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "java"}
// test_mobile_bridge.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.List;

public final class TestMobileBridge {

    public static void main(String[] args) throws IOException {
        // Entspricht __dirname im Node-Test: das Arbeitsverzeichnis beim Start.
        Path scriptDir = Paths.get(System.getProperty("user.dir")).toAbsolutePath().normalize();
        Path root = scriptDir.resolve("..").normalize();
        Path bridgePath = root.resolve("mobile-shared").resolve("webview-bridge.js");
        String source = new String(Files.readAllBytes(bridgePath), StandardCharsets.UTF_8);
        checkSyntax(source, bridgePath.toString());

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

        List<Path> copies = new ArrayList<>();
        String iosRoot = System.getenv("TLC_IOS_ROOT");
        if (iosRoot != null && !iosRoot.isEmpty()) {
            copies.add(Paths.get(iosRoot)
                    .resolve("mobile")
                    .resolve("ios")
                    .resolve("Resources")
                    .resolve("webview-bridge.js"));
        }
        copies.add(root.resolve("..")
                .resolve("mobile")
                .resolve("android")
                .resolve("app")
                .resolve("src")
                .resolve("main")
                .resolve("res")
                .resolve("raw")
                .resolve("webview_bridge.js"));

        for (Path copy : copies) {
            String copySource = new String(Files.readAllBytes(copy), StandardCharsets.UTF_8);
            if (!copySource.equals(source)) {
                throw new AssertionError("Bridge copy drifted: " + copy);
            }
        }

        System.out.println("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards");
    }

    private static void assertContains(String source, String needle) {
        if (!source.contains(needle)) {
            throw new AssertionError("Erwarteter Marker fehlt: " + needle);
        }
    }

    private static void assertNotContains(String source, String needle) {
        if (source.contains(needle)) {
            throw new AssertionError("Unerwuenschter Marker gefunden: " + needle);
        }
    }

    // Java bringt keinen JavaScript-Parser mit; statt "new vm.Script(...)" wird der
    // Quelltext lexikalisch geprueft: Strings, Templates, Kommentare und Regexe
    // muessen sauber geschlossen sein und alle Klammern balanciert.
    private static void checkSyntax(String source, String filename) {
        Deque<Character> stack = new ArrayDeque<>();
        int i = 0;
        int n = source.length();
        char prev = '\0';
        while (i < n) {
            char c = source.charAt(i);
            if (c == '/' && i + 1 < n && source.charAt(i + 1) == '/') {
                while (i < n && source.charAt(i) != '\n') {
                    i++;
                }
                continue;
            }
            if (c == '/' && i + 1 < n && source.charAt(i + 1) == '*') {
                int end = source.indexOf("*/", i + 2);
                if (end < 0) {
                    throw new AssertionError("Nicht beendeter Blockkommentar in " + filename);
                }
                i = end + 2;
                continue;
            }
            if (c == '"' || c == '\'') {
                i = skipQuoted(source, i, c, filename);
                prev = c;
                continue;
            }
            if (c == '`') {
                i = skipTemplate(source, i, filename);
                prev = '`';
                continue;
            }
            if (c == '/' && startsRegex(prev)) {
                int next = skipRegex(source, i);
                if (next > i + 1) {
                    i = next;
                    prev = '/';
                    continue;
                }
            }
            if (c == '(' || c == '[' || c == '{') {
                stack.push(c);
            } else if (c == ')' || c == ']' || c == '}') {
                if (stack.isEmpty()) {
                    throw new AssertionError("Unerwartete schliessende Klammer '" + c + "' in " + filename);
                }
                char open = stack.pop();
                if (!matches(open, c)) {
                    throw new AssertionError("Klammerfehler in " + filename + ": '" + open + "' vs '" + c + "'");
                }
            }
            if (!Character.isWhitespace(c)) {
                prev = c;
            }
            i++;
        }
        if (!stack.isEmpty()) {
            throw new AssertionError("Nicht geschlossene Klammer '" + stack.peek() + "' in " + filename);
        }
    }

    private static boolean matches(char open, char close) {
        return (open == '(' && close == ')')
                || (open == '[' && close == ']')
                || (open == '{' && close == '}');
    }

    private static boolean startsRegex(char prev) {
        if (prev == '\0') {
            return true;
        }
        return "([{,;:=!&|?+-*%^~<>".indexOf(prev) >= 0;
    }

    private static int skipQuoted(String s, int start, char quote, String filename) {
        int i = start + 1;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\') {
                i += 2;
                continue;
            }
            if (c == quote) {
                return i + 1;
            }
            if (c == '\n') {
                throw new AssertionError("Nicht beendetes String-Literal in " + filename);
            }
            i++;
        }
        throw new AssertionError("Nicht beendetes String-Literal in " + filename);
    }

    private static int skipTemplate(String s, int start, String filename) {
        int i = start + 1;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\') {
                i += 2;
                continue;
            }
            if (c == '`') {
                return i + 1;
            }
            i++;
        }
        throw new AssertionError("Nicht beendetes Template-Literal in " + filename);
    }

    private static int skipRegex(String s, int start) {
        int i = start + 1;
        boolean inClass = false;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\') {
                i += 2;
                continue;
            }
            if (c == '\n') {
                return -1;
            }
            if (inClass) {
                if (c == ']') {
                    inClass = false;
                }
            } else if (c == '[') {
                inClass = true;
            } else if (c == '/') {
                return i + 1;
            }
            i++;
        }
        return -1;
    }
}
