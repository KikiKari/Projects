// abstraction-provenance: {"artifact_sha256": "ed4a132b9896410602545fd07bc0c710ac88c5127776ffde396eedac55a2b714", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "java"}
// test_status_overview_player.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.AfterEach;
import static org.junit.jupiter.api.Assertions.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.*;
import java.net.URL;
import java.nio.file.*;
import java.nio.charset.*;
import javax.script.*;

public class TestStatusOverviewPlayer {

    private final ScheduledExecutorService scheduler = Executors.newScheduledThreadPool(1);
    private final List<Runnable> timeouts = new ArrayList<>();

    @AfterEach
    void cleanup() {
        timeouts.forEach(Runnable::run);
        timeouts.clear();
    }

    static class Element {
        String tag;
        Map<String, Object> style = new HashMap<>();
        List<Element> children = new ArrayList<>();
        Map<String, Set<Runnable>> listeners = new HashMap<>();
        boolean muted = false;
        boolean paused = true;
        String src = "";
        double currentTime = 0;

        Element(String tag) {
            this.tag = tag;
        }

        void append(Element... nodes) {
            children.addAll(Arrays.asList(nodes));
        }

        void addEventListener(String name, Runnable fn) {
            listeners.computeIfAbsent(name, k -> new HashSet<>()).add(fn);
        }

        void removeEventListener(String name, Runnable fn) {
            if (listeners.containsKey(name)) {
                listeners.get(name).remove(fn);
            }
        }

        void emit(String name) {
            if (listeners.containsKey(name)) {
                for (Runnable fn : new ArrayList<>(listeners.get(name))) {
                    fn.run();
                }
            }
        }

        void pause() {
            paused = true;
        }

        void removeAttribute(String attr) {
            src = "";
        }

        CompletableFuture<Void> play() {
            paused = false;
            return CompletableFuture.runAsync(() -> {
                try {
                    Thread.sleep(1); // Minimal delay to simulate async behavior
                    if (src.contains("bad")) {
                        emit("error");
                    } else {
                        currentTime += 1;
                        emit("playing");
                        emit("timeupdate");
                    }
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                }
            }, scheduler);
        }
    }

    @Test
    public void testNineIndependentTilesStartMutedAndTryNextSource() throws Exception {
        Element grid = new Element("main");
        Element[] changeRef = new Element[1];
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 0; i < 9; i++) {
            Map<String, Object> media1 = new HashMap<>();
            media1.put("protocol", "hls");
            media1.put("url", "https://example.test/bad.m3u8");
            Map<String, Object> media2 = new HashMap<>();
            media2.put("protocol", "hls");
            media2.put("url", "https://example.test/good.m3u8");
            Map<String, Object> row = new HashMap<>();
            row.put("handle", "user" + i);
            row.put("status", "online");
            row.put("checkedAt", System.currentTimeMillis());
            row.put("media", Arrays.asList(media1, media2));
            rows.add(row);
        }

        Map<String, Object> context = createContext(grid, rows, changeRef);

        String source = new String(Files.readAllBytes(Paths.get("../browser-extension/status-overview-player.js")), StandardCharsets.UTF_8);
        ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
        engine.setBindings(createBindings(context), ScriptContext.ENGINE_SCOPE);
        engine.eval(source);

        Thread.sleep(20);
        assertEquals(29, grid.children.size());
        for (int i = 0; i < 9; i++) {
            assertTrue(grid.children.get(i).children.get(1).muted);
            assertTrue(grid.children.get(i).children.get(1).src.contains("good"));
            assertTrue(grid.children.get(i).children.get(2).textContent.contains("abgespielt"));
        }

        rows.set(0, createOfflineRow());
        Map<String, Object> changeData = new HashMap<>();
        Map<String, Object> emptyMap = new HashMap<>();
        changeData.put("tlc-overview-row-0", emptyMap);
        triggerChange(changeRef[0], changeData, "session");
        Thread.sleep(10);

        assertTrue(grid.children.get(0).hidden);
        assertTrue(grid.children.get(1).children.get(1).src.contains("good"));
    }

    @Test
    public void testRetrySwitchesOnlyRequestedTileAndTriesRemainingSources() throws Exception {
        Element grid = new Element("main");
        Element[] changeRef = new Element[1];
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 0; i < 9; i++) {
            Map<String, Object> media1 = new HashMap<>();
            media1.put("protocol", "hls");
            media1.put("url", "https://example.test/" + i + "-first.m3u8");
            Map<String, Object> media2 = new HashMap<>();
            media2.put("protocol", "hls");
            media2.put("url", "https://example.test/" + i + "-bad.m3u8");
            Map<String, Object> media3 = new HashMap<>();
            media3.put("protocol", "hls");
            media3.put("url", "https://example.test/" + i + "-next.m3u8");
            Map<String, Object> row = new HashMap<>();
            row.put("handle", "user" + i);
            row.put("status", "online");
            row.put("checkedAt", System.currentTimeMillis() - 600000);
            row.put("media", Arrays.asList(media1, media2, media3));
            rows.add(row);
        }
        for (Map<String, Object> row : rows) {
            row.put("checkedAt", System.currentTimeMillis());
        }

        Map<String, Object> context = createContext(grid, rows, changeRef);
        String source = new String(Files.readAllBytes(Paths.get("../browser-extension/status-overview-player.js")), StandardCharsets.UTF_8);
        ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
        engine.setBindings(createBindings(context), ScriptContext.ENGINE_SCOPE);
        engine.eval(source);

        Thread.sleep(20);
        String untouched = grid.children.get(1).children.get(1).src;
        assertTrue(grid.children.get(0).children.get(1).src.contains("first"));

        Map<String, Object> newValue1 = new HashMap<>();
        newValue1.put("handle", "user0");
        newValue1.put("nonce", 1);
        Map<String, Object> retryData1 = new HashMap<>();
        retryData1.put("newValue", newValue1);
        Map<String, Object> changeData1 = new HashMap<>();
        changeData1.put("tlc-overview-retry-0", retryData1);
        triggerChange(changeRef[0], changeData1, "session");
        Thread.sleep(20);

        assertTrue(grid.children.get(0).children.get(1).src.contains("next"));
        assertEquals(untouched, grid.children.get(1).children.get(1).src);

        Map<String, Object> newValue2 = new HashMap<>();
        newValue2.put("handle", "other");
        newValue2.put("nonce", 2);
        Map<String, Object> retryData2 = new HashMap<>();
        retryData2.put("newValue", newValue2);
        Map<String, Object> changeData2 = new HashMap<>();
        changeData2.put("tlc-overview-retry-0", retryData2);
        triggerChange(changeRef[0], changeData2, "session");
        Thread.sleep(10);
        assertTrue(grid.children.get(0).children.get(1).src.contains("next"));

        Map<String, Object> mediaOnly = new HashMap<>();
        mediaOnly.put("protocol", "hls");
        mediaOnly.put("url", "https://example.test/only.m3u8");
        ((Map<String, Object>)rows.get(0)).put("media", Arrays.asList(mediaOnly));
        ((Map<String, Object>)rows.get(0)).put("checkedAt", System.currentTimeMillis());
        Map<String, Object> rowData = new HashMap<>();
        rowData.put("tlc-overview-row-0", new HashMap<>());
        triggerChange(changeRef[0], rowData, "session");
        Thread.sleep(10);

        Map<String, Object> newValue3 = new HashMap<>();
        newValue3.put("handle", "user0");
        newValue3.put("nonce", 3);
        Map<String, Object> retryData3 = new HashMap<>();
        retryData3.put("newValue", newValue3);
        Map<String, Object> changeData3 = new HashMap<>();
        changeData3.put("tlc-overview-retry-0", retryData3);
        triggerChange(changeRef[0], changeData3, "session");
        Thread.sleep(10);
        assertTrue(grid.children.get(0).children.get(1).src.contains("only"));
    }

    @Test
    public void testSelectsFirstOnlineEntriesAmong20() throws Exception {
        Element grid = new Element("main");
        Element[] changeRef = new Element[1];
        Map<String, Object> config = new HashMap<>();
        config.put("interval", 5);
        config.put("expanded", true);
        config.put("grid2", true);
        config.put("reverse", false);
        config.put("autoSort", true);

        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 0; i < 20; i++) {
            Map<String, Object> media = new HashMap<>();
            media.put("protocol", "hls");
            media.put("url", "https://example.test/" + i + ".m3u8");
            Map<String, Object> row = new HashMap<>();
            row.put("handle", "user" + i);
            row.put("status", i % 2 == 1 ? "online" : "offline");
            row.put("checkedAt", System.currentTimeMillis());
            row.put("media", Arrays.asList(media));
            rows.add(row);
        }

        Map<String, Object> context = createContextWithConfig(grid, rows, config, changeRef);
        String source = new String(Files.readAllBytes(Paths.get("../browser-extension/status-overview-player.js")), StandardCharsets.UTF_8);
        ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
        engine.setBindings(createBindings(context), ScriptContext.ENGINE_SCOPE);
        engine.eval(source);

        Thread.sleep(20);
        List<Integer> shown = getShownIndices(grid);
        assertEquals(Arrays.asList(1, 3, 5, 7), shown);

        config.put("reverse", true);
        Map<String, Object> configChange = new HashMap<>();
        configChange.put("tlc-overview-config", new HashMap<>());
        triggerChange(changeRef[0], configChange, "local");
        Thread.sleep(20);
        shown = getShownIndices(grid);
        assertEquals(Arrays.asList(13, 15, 17, 19), shown);
        assertEquals("0", grid.children.get(19).style.get("order"));

        config.put("grid2", false);
        triggerChange(changeRef[0], configChange, "local");
        Thread.sleep(20);
        shown = getShownIndices(grid);
        assertEquals(9, shown.size());
        assertEquals("0", grid.children.get(19).style.get("order"));

        config.put("expanded", false);
        triggerChange(changeRef[0], configChange, "local");
        Thread.sleep(20);
        shown = getShownIndices(grid);
        assertEquals(Arrays.asList(1, 3, 5, 7), shown);
    }

    private Map<String, Object> createContext(Element grid, List<Map<String, Object>> rows, Element[] changeRef) {
        Map<String, Object> chrome = new HashMap<>();
        Map<String, Object> runtime = new HashMap<>();
        Map<String, Object> sendMessageResult = new HashMap<>();
        sendMessageResult.put("ok", true);
        Map<String, Object> config = new HashMap<>();
        config.put("interval", 5);
        sendMessageResult.put("config", config);
        sendMessageResult.put("rows", rows);
        runtime.put("sendMessage", (Supplier<Map<String, Object>>) (() -> sendMessageResult));
        chrome.put("runtime", runtime);
        
        Map<String, Object> storage = new HashMap<>();
        Map<String, Object> onChanged = new HashMap<>();
        onChanged.put("addListener", (Consumer<Runnable>) (fn -> changeRef[0] = new Element("change") {{
            addEventListener("change", fn);
        }}));
        storage.put("onChanged", onChanged);
        chrome.put("storage", storage);

        Map<String, Object> document = new HashMap<>();
        document.put("getElementById", (Function<String, Element>) (id -> grid));
        document.put("createElement", (Function<String, Element>) (tag -> new Element(tag)));

        Map<String, Object> window = new HashMap<>();
        window.put("addEventListener", (BiConsumer<String, Runnable>) ((name, fn) -> {}));

        Map<String, Object> context = new HashMap<>();
        context.put("document", document);
        context.put("chrome", chrome);
        context.put("window", window);
        context.put("URL", new URL("http://localhost"));
        context.put("Date", Date.class);
        context.put("Promise", CompletableFuture.class);
        context.put("Number", Number.class);
        context.put("String", String.class);
        context.put("Array", Arrays.class);
        context.put("JSON", new ScriptEngineManager().getEngineByName("javascript").getFactory().getScriptEngine().eval("JSON"));
        context.put("Object", Object.class);
        context.put("setTimeout", (BiFunction<Runnable, Integer, Void>) ((fn, delay) -> {
            timeouts.add(() -> {
                try {
                    Thread.sleep(delay);
                    fn.run();
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                }
            });
            return null;
        }));
        context.put("clearTimeout", (Consumer<Void>) (timer -> {}));
        
        return context;
    }

    private Map<String, Object> createContextWithConfig(Element grid, List<Map<String, Object>> rows, Map<String, Object> config, Element[] changeRef) {
        Map<String, Object> context = createContext(grid, rows, changeRef);
        ((Map<String, Object>) ((Map<String, Object>) context.get("chrome")).get("runtime"))
            .put("sendMessage", (Supplier<Map<String, Object>>) (() -> {
                Map<String, Object> result = new HashMap<>();
                result.put("ok", true);
                result.put("config", config);
                result.put("rows", rows);
                return result;
            }));
        context.put("Map", Map.class);
        return context;
    }

    private Bindings createBindings(Map<String, Object> context) {
        SimpleBindings bindings = new SimpleBindings();
        for (Map.Entry<String, Object> entry : context.entrySet()) {
            bindings.put(entry.getKey(), entry.getValue());
        }
        return bindings;
    }

    private void triggerChange(Element element, Map<String, Object> changes, String area) {
        if (element != null) {
            element.emit("change");
        }
    }

    private Map<String, Object> createOfflineRow() {
        Map<String, Object> row = new HashMap<>();
        row.put("handle", "user0");
        row.put("status", "offline");
        row.put("checkedAt", System.currentTimeMillis());
        row.put("media", new ArrayList<>());
        return row;
    }

    private List<Integer> getShownIndices(Element grid) {
        List<Integer> result = new ArrayList<>();
        for (int i = 0; i < Math.min(20, grid.children.size()); i++) {
            if (!grid.children.get(i).hidden) {
                result.add(i);
            }
        }
        return result;
    }

    // Helper field to simulate textContent
    static class ElementWithText extends Element {
        String textContent = "";
        ElementWithText(String tag) {
            super(tag);
        }
    }
}
