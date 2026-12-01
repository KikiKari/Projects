// abstraction-provenance: {"artifact_sha256": "70718aeeee79648626ee574f6c9368aad30e01fefd96e42eb89415e4d17b23ec", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "java"}
// test_vlc_switch.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.*;
import java.util.regex.*;
import javax.script.*;

public class TestVLCSwitch {
    private static final ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
    
    public static void main(String[] args) throws Exception {
        testSuppressNativeAudio();
        exerciseSwitch();
        System.out.println("PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused");
    }
    
    private static String readFile(String path) throws IOException {
        return new String(Files.readAllBytes(Paths.get(path)));
    }
    
    private static void testSuppressNativeAudio() throws Exception {
        String source = readFile("../browser-extension/content.js");
        
        Map<String, Object> nativeObj = new HashMap<>();
        nativeObj.put("muted", false);
        nativeObj.put("paused", false);
        nativeObj.put("pause", (Runnable) (() -> nativeObj.put("paused", true)));
        nativeObj.put("play", (Supplier<CompletableFuture<Void>>) (() -> {
            nativeObj.put("paused", false);
            CompletableFuture<Void> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        }));
        
        Map<String, Object> fallback = new HashMap<>();
        fallback.put("muted", false);
        fallback.put("paused", false);
        
        List<Map<String, Object>> media = Arrays.asList(nativeObj, fallback);
        Map<String, Object> unrelatedVideo = new HashMap<>(nativeObj);
        Map<String, Object> speechAudio = new HashMap<>(nativeObj);
        
        Map<String, Object> surface = new HashMap<>();
        surface.put("querySelectorAll", (Function<String, Object>) (selector) -> {
            if (!"video".equals(selector)) {
                throw new AssertionError("Expected selector 'video'");
            }
            return media;
        });
        
        fallback.put("closest", (Function<Object, Object>) (arg) -> 
            Collections.singletonMap("parentElement", surface));
        
        Map<String, Object> gain = new HashMap<>();
        gain.put("value", 0.7);
        
        Map<String, Object> audioPipeline = new HashMap<>();
        audioPipeline.put("video", nativeObj);
        Map<String, Object> outputGain = new HashMap<>();
        outputGain.put("gain", gain);
        audioPipeline.put("outputGain", outputGain);
        
        Map<String, Object> document = new HashMap<>();
        document.put("querySelectorAll", (Supplier<Object>) () -> {
            throw new RuntimeException("Must not globally suppress page media");
        });
        document.put("documentElement", new HashMap<>());
        
        Map<String, Object> listeners = new HashMap<>();
        document.put("addEventListener", (BiConsumer<String, Object>) (name, fn) -> listeners.put(name, fn));
        document.put("removeEventListener", (Function<String, Object>) name -> listeners.remove(name));
        
        Runnable changed = null;
        
        Map<String, Object> context = new HashMap<>();
        context.put("audioPipeline", audioPipeline);
        context.put("document", document);
        context.put("MutationObserver", (Function<Object, Object>) (fn) -> new Object() {
            public void observe() {}
            public void disconnect() {}
        });
        
        Bindings bindings = engine.createBindings();
        bindings.putAll(context);
        engine.setBindings(bindings, ScriptContext.ENGINE_SCOPE);
        
        String scriptContent = source.substring(
            source.indexOf("  function suppressNativeAudio("),
            source.indexOf("  async function playMediaFallback(")
        );
        engine.eval(scriptContent);
        
        Object release = ((Invocable) engine).invokeFunction("suppressNativeAudio", fallback);
        
        assertEqual(nativeObj.get("muted"), true);
        assertEqual(nativeObj.get("paused"), true);
        assertEqual(gain.get("value"), 0);
        assertEqual(fallback.get("muted"), false);
        assertEqual(fallback.get("paused"), false);
        
        nativeObj.put("paused", false);
        ((Runnable) listeners.get("play")).run();
        assertEqual(nativeObj.get("paused"), true);
        
        Map<String, Object> replacement = new HashMap<>(nativeObj);
        replacement.put("muted", false);
        replacement.put("paused", false);
        media.add(replacement);
        
        // Simulate mutation change
        assertEqual(replacement.get("muted"), true);
        assertEqual(replacement.get("paused"), true);
        
        // Call release function
        ((Runnable) release).run();
        
        assertEqual(nativeObj.get("muted"), false);
        assertEqual(nativeObj.get("paused"), false);
        assertEqual(gain.get("value"), 0.7);
        assertEqual(listeners.size(), 0);
        assertEqual(unrelatedVideo.get("paused"), false);
        assertEqual(speechAudio.get("paused"), false);
        
        audioPipeline.put("video", unrelatedVideo);
        Object releaseUnrelated = ((Invocable) engine).invokeFunction("suppressNativeAudio", fallback);
        assertEqual(gain.get("value"), 0.7, "Unrelated audio pipeline must remain unchanged");
        ((Runnable) releaseUnrelated).run();
        
        String background = readFile("../browser-extension/background.js");
        String normal = background.substring(
            background.indexOf("async function openNormalLive("),
            background.indexOf("chrome.sidePanel.setPanelBehavior")
        );
        
        assertMatch(normal, "await chrome.tabs.update\\(tabId, \\{ url: normalLiveUrl\\(handle\\) \\}\\)");
        assertDoesNotMatch(normal, "if \\(reloading\\)");
        assertMatch(source, "if \\(holder\\?\\.isConnected\\) return holder\\.querySelector\\(\"video\"\\)");
    }
    
    private static void exerciseSwitch() throws Exception {
        String panel = readFile("../browser-extension/sidepanel.js");
        int clickStart = panel.indexOf("  elements[\"player-vlc-frame\"].addEventListener(\"click\"");
        int clickEnd = panel.indexOf("  elements[\"player-volume\"].addEventListener", clickStart);
        
        Runnable click = null;
        int[] starts = {0};
        
        Map<String, Object> button = new HashMap<>();
        button.put("addEventListener", (BiConsumer<String, Object>) (event, fn) -> {
            if ("click".equals(event)) {
                click = (Runnable) fn;
            }
        });
        
        Map<String, Object> panelContext = new HashMap<>();
        Map<String, Object> elements = new HashMap<>();
        elements.put("player-vlc-frame", button);
        panelContext.put("elements", elements);
        panelContext.put("installVlcIfNeeded", (Supplier<Object>) () -> {
            throw new RuntimeException("Internal replacement must not wait for desktop installation");
        });
        panelContext.put("runPlayer", (BiFunction<String, Object, CompletableFuture<Void>>) (action, target) -> {
            if (!"play-vlc-source".equals(action) || target != button) {
                throw new AssertionError("Invalid action or target");
            }
            starts[0]++;
            CompletableFuture<Void> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        
        Bindings bindings = engine.createBindings();
        bindings.putAll(panelContext);
        engine.setBindings(bindings, ScriptContext.ENGINE_SCOPE);
        
        String panelScript = panel.substring(clickStart, clickEnd);
        engine.eval(panelScript);
        
        click.run();
        assertEqual(starts[0], 1, "VLC click dispatches internal player immediately");
        
        Map<String, Object> largeNative = new HashMap<>();
        largeNative.put("closest", (Function<Object, Object>) (arg) -> null);
        largeNative.put("getBoundingClientRect", (Supplier<Object>) () -> {
            Map<String, Object> rect = new HashMap<>();
            rect.put("width", 1000);
            rect.put("height", 1000);
            return rect;
        });
        
        Map<String, Object> smallReplacement = new HashMap<>();
        smallReplacement.put("closest", (Function<Object, Object>) (arg) -> new HashMap<>());
        smallReplacement.put("getBoundingClientRect", (Supplier<Object>) () -> {
            Map<String, Object> rect = new HashMap<>();
            rect.put("width", 100);
            rect.put("height", 100);
            return rect;
        });
        
        Map<String, Object> selection = new HashMap<>();
        selection.put("activeMediaFallbackItem", new HashMap<>());
        selection.put("mediaFallbackRunning", false);
        selection.put("document", new HashMap<String, Object>() {{
            put("querySelector", (Function<Object, Object>) (arg) -> smallReplacement);
            put("querySelectorAll", (Supplier<Object>) () -> new Object[]{largeNative, smallReplacement});
        }});
        
        String source = readFile("../browser-extension/content.js");
        String selectionScript = source.substring(
            source.indexOf("  function primaryVideo("),
            source.indexOf("  function playerToggleControl(")
        );
        
        Bindings selectionBindings = engine.createBindings();
        selectionBindings.putAll(selection);
        engine.setBindings(selectionBindings, ScriptContext.ENGINE_SCOPE);
        engine.eval(selectionScript);
        
        Object result = ((Invocable) engine).invokeFunction("primaryVideo");
        assertEqual(result, smallReplacement, "Active replacement wins regardless of video size");
        
        selection.put("activeMediaFallbackItem", null);
        selection.put("mediaFallbackRunning", true);
        result = ((Invocable) engine).invokeFunction("primaryVideo");
        assertEqual(result, smallReplacement, "Starting replacement owns player controls");
        
        selection.put("mediaFallbackRunning", false);
        result = ((Invocable) engine).invokeFunction("primaryVideo");
        assertEqual(result, largeNative, "Inactive replacement excluded from native selection");
        
        int[] navigated = {0};
        Map<String, Object> chromeTabs = new HashMap<>();
        chromeTabs.put("get", (Supplier<CompletableFuture<Object>>) () -> {
            Map<String, Object> tab = new HashMap<>();
            tab.put("url", "https://www.tiktok.com/@test/live");
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(tab);
            return future;
        });
        chromeTabs.put("update", (Supplier<CompletableFuture<Object>>) () -> {
            navigated[0]++;
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        
        Map<String, Object> ctx = new HashMap<>();
        Map<String, Object> chrome = new HashMap<>();
        chrome.put("tabs", chromeTabs);
        ctx.put("chrome", chrome);
        ctx.put("getState", (Supplier<CompletableFuture<Object>>) () -> {
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(new HashMap<>());
            return future;
        });
        ctx.put("pageHandle", (Supplier<Object>) () -> "test");
        ctx.put("cancelEmbedSession", (Supplier<CompletableFuture<Object>>) () -> {
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        ctx.put("cancelRecoveryForModeChange", (Supplier<CompletableFuture<Object>>) () -> {
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        ctx.put("closeEmbedChatSource", (Supplier<CompletableFuture<Object>>) () -> {
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        ctx.put("armLiveTab", (Supplier<CompletableFuture<Object>>) () -> {
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(null);
            return future;
        });
        ctx.put("normalLiveUrl", (Supplier<Object>) () -> "https://www.tiktok.com/@test/live");
        
        String background = readFile("../browser-extension/background.js");
        String normal = background.substring(
            background.indexOf("async function openNormalLive("),
            background.indexOf("chrome.sidePanel.setPanelBehavior")
        );
        
        Bindings ctxBindings = engine.createBindings();
        ctxBindings.putAll(ctx);
        engine.setBindings(ctxBindings, ScriptContext.ENGINE_SCOPE);
        engine.eval(normal);
        
        ((CompletableFuture<?>) ((Invocable) engine).invokeFunction("openNormalLive", 1)).get();
        assertEqual(navigated[0], 1, "Normal must navigate even from the same LIVE URL");
        
        int[] released = {0};
        int[] removed = {0};
        int[] created = {0};
        
        Map<String, Object> video = new HashMap<>();
        video.put("pause", (Runnable) () -> {});
        video.put("removeAttribute", (Runnable) () -> {});
        video.put("load", (Runnable) () -> {});
        
        Map<String, Object> player = new HashMap<>();
        player.put("mediaFallbackRunning", false);
        player.put("mediaFallbackPageUrl", "live");
        player.put("location", new HashMap<String, Object>() {{ put("href", "live"); }});
        player.put("attemptedMediaFallbackUrls", new HashSet<>());
        player.put("activeMediaFallbackItem", null);
        player.put("releaseNativeAudio", null);
        player.put("mediaFallbackCandidates", (Function<Object, Object>) (x) -> x);
        player.put("mediaFallbackKey", (Function<Object, Object>) (x) -> ((Map<?, ?>) x).get("url"));
        player.put("ensureMediaFallbackVideo", (Supplier<Object>) () -> { created[0]++; return video; });
        player.put("suppressNativeAudio", (Supplier<Object>) () -> (Runnable) () -> released[0]++);
        player.put("setMediaFallbackStatus", (Runnable) () -> {});
        player.put("destroyMediaFallbackPlayer", (Runnable) () -> {});
        player.put("tryMediaUrl", (Supplier<CompletableFuture<Object>>) () -> {
            Map<String, Object> result = new HashMap<>();
            result.put("ok", false);
            result.put("reason", "test failure");
            CompletableFuture<Object> future = new CompletableFuture<>();
            future.complete(result);
            return future;
        });
        player.put("getPlayerState", (Supplier<Object>) () -> new HashMap<>());
        player.put("document", new HashMap<String, Object>() {{
            put("getElementById", (Function<Object, Object>) (arg) -> new Object() {
                public void remove() { removed[0]++; }
            });
        }});
        
        String playerScript = source.substring(
            source.indexOf("  async function playMediaFallback("),
            source.indexOf("  async function configureLimiter(")
        );
        
        Bindings playerBindings = engine.createBindings();
        playerBindings.putAll(player);
        engine.setBindings(playerBindings, ScriptContext.ENGINE_SCOPE);
        engine.eval(playerScript);
        
        Object result1 = ((CompletableFuture<?>) ((Invocable) engine).invokeFunction("playMediaFallback", new ArrayList<>())).get();
        assertEqual(created[0], 0, "No sources must not cover the native player");
        
        Map<String, Object> sourceItem = new HashMap<>();
        sourceItem.put("url", "test");
        sourceItem.put("quality", "test");
        List<Object> sources = Arrays.asList(sourceItem);
        
        Map<String, Object> result2 = (Map<String, Object>) ((CompletableFuture<?>) ((Invocable) engine).invokeFunction("playMediaFallback", sources)).get();
        assertEqual(result2.get("activated"), false);
        assertEqual(released[0], 1, "Failed startup restores native audio");
        assertEqual(removed[0], 1, "Failed startup removes replacement");
        assertEqual(player.get("mediaFallbackRunning"), false);
        
        System.out.println("PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay");
    }
    
    private static void assertEqual(Object actual, Object expected) {
        if (!Objects.equals(actual, expected)) {
            throw new AssertionError("Expected " + expected + ", but got " + actual);
        }
    }
    
    private static void assertEqual(Object actual, Object expected, String message) {
        if (!Objects.equals(actual, expected)) {
            throw new AssertionError(message + ": Expected " + expected + ", but got " + actual);
        }
    }
    
    private static void assertMatch(String text, String pattern) {
        if (!Pattern.compile(pattern).matcher(text).find()) {
            throw new AssertionError("Text does not match pattern: " + pattern);
        }
    }
    
    private static void assertDoesNotMatch(String text, String pattern) {
        if (Pattern.compile(pattern).matcher(text).find()) {
            throw new AssertionError("Text matches pattern but should not: " + pattern);
        }
    }
}
