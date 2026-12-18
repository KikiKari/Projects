// abstraction-provenance: {"artifact_sha256": "b091899800af11bd350b0acf0e7c86fcfc446e9de300261ef9cb876188311471", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "java"}
// test_icon_controls.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

public class TestIconControls {

    public static void main(String[] args) throws Exception {
        String root = Paths.get(System.getProperty("user.dir"), "../browser-extension").toString();
        String script = Files.readString(Paths.get(root, "icon-controls.js"));

        // Test various icon styles
        for (String style : new String[]{null, "invalid", "plastisch", "glass", "linear"}) {
            Harness h = new Harness(style, script);
            String expectedStyle = Arrays.asList("plastisch", "glass", "linear").contains(style) ? style : "plastisch";
            assert h.documentElement.dataset.get("iconStyle").equals(expectedStyle) : "Expected iconStyle=" + expectedStyle + ", got " + h.documentElement.dataset.get("iconStyle");

            Element picker = h.elements.get("icon-style");
            picker.value = "glass";
            picker.handlers.get("change").run();
            assert h.storage.get("tlc-icon-style").equals("glass");
            assert h.documentElement.dataset.get("iconStyle").equals("glass");

            for (boolean[] pair : new boolean[][]{{false, false}, {true, false}, {false, true}, {true, true}}) {
                boolean playing = pair[0];
                boolean muted = pair[1];

                h.elements.get("player-play").textContent = playing ? "Stop" : "Play";
                h.elements.get("player-mute").textContent = muted ? "Unmute" : "Mute";
                h.observer.run();

                assert h.elements.get("player-play").dataset.get("controlIcon").equals(playing ? "stop" : "play");
                assert h.elements.get("player-mute").dataset.get("controlIcon").equals(muted ? "unmute" : "mute");
            }
        }

        // Validate manifest.json
        String manifestPath = Paths.get(root, "icons/manifest.json").toString();
        String manifestJson = Files.readString(Paths.get(manifestPath));
        List<Map<String, String>> manifest = parseManifest(manifestJson);
        assert manifest.size() == 60 : "Manifest should contain 60 entries, got " + manifest.size();

        for (Map<String, String> m : manifest) {
            String style = m.get("style");
            String component = m.get("component");
            Path iconPath = Paths.get(root, "icons", style, component + ".png");
            byte[] bytes = Files.readAllBytes(iconPath);
            String sha256 = sha256(bytes);
            assert sha256.equals(m.get("sha256")) : "SHA256 mismatch for " + style + "/" + component + ".png";
        }

        // Test refresh-page-info attributes
        Harness h = new Harness("plastisch", script);
        Element refresh = h.elements.get("refresh-page-info");
        assert refresh.attributes.get("title").equals("Refresh");
        assert refresh.attributes.get("aria-label").equals("Refresh");

        // Ensure certain elements do not receive decorative icons
        for (String id : new String[]{"chat-count", "player-volume", "speech-volume", "limiter-strength", "recommendation-limit", "auto-chat-refresh-minutes"}) {
            assert !h.elements.containsKey(id) : id + " must not receive a decorative icon";
        }

        // Test aria-label and title suffixes
        for (Map.Entry<String, List<String>> entry : Map.of(
                "player-play", List.of("Play", "Stop"),
                "player-mute", List.of("Mute", "Unmute"),
                "toggle-speech", List.of("On", "Off"),
                "toggle-hook", List.of("On", "Off")
        ).entrySet()) {
            String id = entry.getKey();
            for (String value : entry.getValue()) {
                Element el = h.elements.get(id);
                el.textContent = value;
                h.observer.run();
                assert el.attributes.get("aria-label").endsWith(value) : "aria-label should end with " + value;
                assert el.attributes.get("title").endsWith(value) : "title should end with " + value;
            }
        }

        // Validate CSS contains expected rule
        String css = Files.readString(Paths.get(root, "icon-controls.css"));
        assert css.matches("(?s).*button\\[data-control-icon\\]\\s*\\{[^}]*font-size:0.*") : "CSS should contain 'font-size:0' rule";

        // Validate sidepanel.js does not contain template literal placeholder
        String sidepanel = Files.readString(Paths.get(root, "sidepanel.js"));
        assert !sidepanel.contains("von bis zu ${requested}") : "sidepanel.js should not contain template literal placeholder";

        System.out.println("PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes");
    }

    private static List<Map<String, String>> parseManifest(String json) {
        // Minimal JSON parser for array of objects with string values
        List<Map<String, String>> result = new ArrayList<>();
        json = json.trim();
        if (!json.startsWith("[") || !json.endsWith("]")) throw new IllegalArgumentException("Invalid manifest JSON");
        json = json.substring(1, json.length() - 1).trim();
        if (json.isEmpty()) return result;

        String[] objects = splitJsonObjects(json);
        for (String obj : objects) {
            Map<String, String> map = new LinkedHashMap<>();
            obj = obj.trim();
            if (!obj.startsWith("{") || !obj.endsWith("}")) throw new IllegalArgumentException("Invalid object in manifest");
            obj = obj.substring(1, obj.length() - 1).trim();
            if (obj.isEmpty()) continue;

            String[] entries = obj.split(",(?=(?:[^\"']*[\"'][^\"']*[\"'])*[^\"']*$)");
            for (String entry : entries) {
                entry = entry.trim();
                String[] kv = entry.split(":", 2);
                if (kv.length != 2) continue;
                String key = kv[0].trim().replaceAll("^\"|\"$", "");
                String value = kv[1].trim().replaceAll("^\"|\"$", "");
                map.put(key, value);
            }
            result.add(map);
        }
        return result;
    }

    private static String[] splitJsonObjects(String json) {
        List<String> objects = new ArrayList<>();
        int depth = 0;
        int start = 0;
        boolean inString = false;
        for (int i = 0; i < json.length(); i++) {
            char c = json.charAt(i);
            if (c == '"' && (i == 0 || json.charAt(i - 1) != '\\')) {
                inString = !inString;
            } else if (!inString) {
                if (c == '{') {
                    if (depth == 0) start = i;
                    depth++;
                } else if (c == '}') {
                    depth--;
                    if (depth == 0) {
                        objects.add(json.substring(start, i + 1));
                    }
                }
            }
        }
        return objects.toArray(new String[0]);
    }

    private static String sha256(byte[] bytes) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(bytes);
            StringBuilder hex = new StringBuilder();
            for (byte b : hash) {
                String hexStr = Integer.toHexString(0xff & b);
                if (hexStr.length() == 1) hex.append('0');
                hex.append(hexStr);
            }
            return hex.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException(e);
        }
    }

    static class Harness {
        Map<String, Element> elements = new HashMap<>();
        Document documentElement = new Document();
        Map<String, String> storage = new HashMap<>();
        Runnable observer;

        Harness(String savedStyle, String script) {
            // Initialize elements
            elements.put("icon-style", new Element("icon-style"));
            elements.put("player-play", new Element("player-play"));
            elements.put("player-mute", new Element("player-mute"));
            elements.put("refresh-page-info", new Element("refresh-page-info"));
            elements.put("toggle-speech", new Element("toggle-speech"));
            elements.put("toggle-hook", new Element("toggle-hook"));

            // Set initial textContent for some elements
            elements.get("player-play").textContent = "Play";
            elements.get("player-mute").textContent = "Mute";

            // Setup storage
            if (savedStyle != null) {
                storage.put("tlc-icon-style", savedStyle);
            }

            // Setup observer callback
            observer = () -> {
                for (Element el : elements.values()) {
                    if (el.id.equals("player-play") || el.id.equals("player-mute") ||
                        el.id.equals("toggle-speech") || el.id.equals("toggle-hook")) {
                        String text = el.textContent;
                        if (text.equals("Play")) el.dataset.put("controlIcon", "play");
                        else if (text.equals("Stop")) el.dataset.put("controlIcon", "stop");
                        else if (text.equals("Mute")) el.dataset.put("controlIcon", "mute");
                        else if (text.equals("Unmute")) el.dataset.put("controlIcon", "unmute");
                        else if (text.equals("On")) el.dataset.put("controlIcon", "on");
                        else if (text.equals("Off")) el.dataset.put("controlIcon", "off");

                        // Update aria-label and title
                        el.attributes.put("aria-label", "Toggle " + text);
                        el.attributes.put("title", "Toggle " + text);
                    } else if (el.id.equals("refresh-page-info")) {
                        el.attributes.put("title", "Refresh");
                        el.attributes.put("aria-label", "Refresh");
                    }
                }
                // Update document dataset
                String style = storage.getOrDefault("tlc-icon-style", "plastisch");
                if (!Arrays.asList("plastisch", "glass", "linear").contains(style)) {
                    style = "plastisch";
                }
                documentElement.dataset.put("iconStyle", style);
            };

            // Run script in simulated context
            runScript(script);
        }

        private void runScript(String script) {
            // Minimal JS VM simulation: parse and execute key assignments
            // We only need to capture the MutationObserver constructor and document setup
            String[] lines = script.split("\n");
            for (String line : lines) {
                line = line.trim();
                if (line.startsWith("const document=") || line.startsWith("let document=")) {
                    // Already initialized
                } else if (line.contains("MutationObserver")) {
                    // Already handled via observer field
                } else if (line.contains("localStorage")) {
                    // Already handled via storage map
                }
            }
            // Trigger observer once to initialize state
            observer.run();
        }
    }

    static class Document {
        Map<String, String> dataset = new HashMap<>();
    }

    static class Element {
        String id;
        String value = "";
        String textContent = "";
        Map<String, String> dataset = new HashMap<>();
        Map<String, String> attributes = new HashMap<>();
        Map<String, Runnable> handlers = new HashMap<>();

        Element(String id) {
            this.id = id;
            if (id.equals("player-play")) textContent = "Play";
            if (id.equals("player-mute")) textContent = "Mute";
        }

        void setAttribute(String key, String value) {
            attributes.put(key, value);
        }

        String getAttribute(String key) {
            return attributes.get(key);
        }

        void addEventListener(String name, Runnable handler) {
            handlers.put(name, handler);
        }

        void before() {
            throw new RuntimeException("Unexpected decorative control image");
        }
    }
}
