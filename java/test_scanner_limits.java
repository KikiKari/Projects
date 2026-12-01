// abstraction-provenance: {"artifact_sha256": "5145980f3e61f30b555d6dba1381734bb911a69c7eadea1e402cfd81acf55d1b", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "java"}
// test_scanner_limits.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;
import javax.script.*;

public class TestScannerLimits {
    private static final String ROOT = Paths.get("").toAbsolutePath().getParent().toString();
    private static final Object[][] SOURCES = {
        {"browser-extension/content.js", "  function explicitCardSummary", true},
        {"mobile-shared/webview-bridge.js", "  function primaryVideo", false}
    };

    public static void main(String[] args) throws Exception {
        for (Object[] sourceData : SOURCES) {
            String file = (String) sourceData[0];
            String end = (String) sourceData[1];
            boolean browser = (Boolean) sourceData[2];

            String sourceContent = readFile(Paths.get(ROOT, file).toString());
            int startIndex = sourceContent.indexOf("  async function scanRecommendations(run)");
            int endIndex = sourceContent.indexOf(end, startIndex);
            String code = sourceContent.substring(startIndex, endIndex);

            if (code.length() <= 100) {
                throw new AssertionError("Code length must be > 100");
            }

            for (int n : Arrays.asList(1, 50, 51, 299, 300, 301)) {
                List<Object> updates = new ArrayList<>();
                List<Card> cards = IntStream.range(0, 301)
                    .mapToObj(i -> new Card("creator" + i))
                    .collect(Collectors.toList());

                Run run = new Run(Math.min(n, 300), "https://www.tiktok.com/@creator/live", "test", false);

                ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
                Bindings bindings = engine.createBindings();

                // Setup context similar to VM context
                bindings.put("root", new HashMap<>());
                bindings.put("scrollX", 0);
                bindings.put("scrollY", 0);
                bindings.put("innerHeight", 800);
                bindings.put("location", new Location(run.sourceUrl));
                bindings.put("Date", new Date());
                bindings.put("MouseEvent", MouseEvent.class);
                bindings.put("setTimeout", (ScriptEngineFunction) fn -> {
                    try {
                        fn.call();
                    } catch (ScriptException e) {
                        e.printStackTrace();
                    }
                    return 1;
                });
                bindings.put("window", new Window());
                bindings.put("scrollTo", (Runnable) () -> {});
                bindings.put("scrollBy", (Runnable) () -> {});
                bindings.put("activeRecommendationScan", run);
                bindings.put("RECOMMENDATION_SCAN_MAX_ROUNDS", 12);
                bindings.put("RECOMMENDATION_SCAN_MAX_MS", 45000);
                
                // Mock core module
                bindings.put("core", new Object());
                
                bindings.put("recommendationCards", (ScriptEngineSupplier) () -> cards);
                bindings.put("recommendationItem", (ScriptEngineFunction2) (e, p) -> 
                    new RecommendationItem(((Card)e).handle, (Integer)p, "x".repeat(300)));
                bindings.put("text", String.class);
                bindings.put("emit", (ScriptEngineConsumer2) (type, p) -> updates.add(cloneObject(p)));
                bindings.put("emitRecommendationProgress", (ScriptEngineConsumer3) (r, status, items) -> 
                    updates.add(cloneObject(Map.of("status", status, "items", items))));

                engine.setBindings(bindings, ScriptContext.GLOBAL_SCOPE);
                
                engine.eval(code);
                Invocable invocable = (Invocable) engine;
                invocable.invokeFunction("scanRecommendations", run);

                Map<String, Object> lastUpdate = (Map<String, Object>) updates.get(updates.size() - 1);
                if (!"complete".equals(lastUpdate.get("status"))) {
                    throw new AssertionError("Expected status 'complete'");
                }
                
                List<?> items = (List<?>) lastUpdate.get("items");
                if (items.size() != Math.min(n, 300)) {
                    throw new AssertionError("Expected " + Math.min(n, 300) + " items, got " + items.size());
                }
                
                Map<String, Object> lastItem = (Map<String, Object>) items.get(items.size() - 1);
                if ((Integer) lastItem.get("position") != Math.min(n, 300)) {
                    throw new AssertionError("Expected position " + Math.min(n, 300) + ", got " + lastItem.get("position"));
                }
            }
            
            System.out.println("PASS synthetic production scan loop: " + file + "; 1,50,51,299,300,301");
        }
    }

    private static String readFile(String path) throws IOException {
        return new String(Files.readAllBytes(Paths.get(path)));
    }

    private static Object cloneObject(Object obj) {
        // Simple cloning implementation - in real scenario would need deep clone
        return obj;
    }

    static class Card {
        String handle;
        Card(String handle) {
            this.handle = handle;
        }
        public void scrollIntoView() {}
        public void dispatchEvent() {}
    }

    static class Run {
        int limit;
        String sourceUrl;
        String runId;
        boolean cancelled;
        
        Run(int limit, String sourceUrl, String runId, boolean cancelled) {
            this.limit = limit;
            this.sourceUrl = sourceUrl;
            this.runId = runId;
            this.cancelled = cancelled;
        }
    }

    static class Location {
        String href;
        Location(String href) {
            this.href = href;
        }
    }

    static class MouseEvent {}

    static class Window {
        int scrollX = 0;
        int scrollY = 0;
        int innerHeight = 800;
        public void scrollTo() {}
        public void scrollBy() {}
    }

    static class RecommendationItem {
        String handle;
        int position;
        String title;
        
        RecommendationItem(String handle, int position, String title) {
            this.handle = handle;
            this.position = position;
            this.title = title;
        }
    }

    @FunctionalInterface
    interface ScriptEngineFunction {
        void call() throws ScriptException;
    }

    @FunctionalInterface
    interface ScriptEngineFunction2 {
        Object call(Object arg1, Object arg2);
    }

    @FunctionalInterface
    interface ScriptEngineSupplier {
        Object get();
    }

    @FunctionalInterface
    interface ScriptEngineConsumer2 {
        void accept(Object arg1, Object arg2);
    }

    @FunctionalInterface
    interface ScriptEngineConsumer3 {
        void accept(Object arg1, Object arg2, Object arg3);
    }
}
