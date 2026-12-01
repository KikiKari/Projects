// abstraction-provenance: {"artifact_sha256": "6f035dca27bd042f7173c962c4d989f0a140ed8c3cb44c14ebdaa2ff42553654", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "java"}
// test_sidepanel_player_guard.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutionException;
import java.util.function.Consumer;
import java.util.regex.Pattern;
import javax.script.ScriptContext;
import javax.script.ScriptEngine;
import javax.script.ScriptEngineManager;
import javax.script.ScriptException;
import javax.script.SimpleScriptContext;

public class TestSidePanelPlayerGuard {

    private static String source;
    private static int start;
    private static int end;

    public static void main(String[] args) {
        try {
            loadSource();
            findFunctionBounds();
            runTests();
            System.out.println("PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered");
        } catch (Exception e) {
            System.err.println(e.getMessage());
            System.exit(1);
        }
    }

    private static void loadSource() throws IOException {
        String currentDir = Paths.get("").toAbsolutePath().toString();
        String sourcePath = Paths.get(currentDir, "../browser-extension/sidepanel.js").toString();
        source = new String(Files.readAllBytes(Paths.get(sourcePath)));
    }

    private static void findFunctionBounds() {
        start = source.indexOf("  async function refreshPlayer()");
        end = source.indexOf("  function setButtonBusy", start);
        if (start < 0 || end <= start) {
            throw new RuntimeException("Function bounds not found");
        }
    }

    private static void runTests() throws ScriptException, InterruptedException, ExecutionException {
        List<Object> rendered = new ArrayList<>();
        CompletableFuture<Void> pending = new CompletableFuture<>();
        
        ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
        ScriptContext context = new SimpleScriptContext();
        
        context.setAttribute("activeTabId", 1, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("activeIsTikTok", true, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("playerContextGeneration", 0, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("calls", 0, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("reply", null, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("rendered", rendered, ScriptContext.ENGINE_SCOPE);
        
        context.setAttribute("send", (Consumer<Void>) v -> {
            int currentCalls = (Integer) context.getAttribute("calls");
            context.setAttribute("calls", currentCalls + 1, ScriptContext.ENGINE_SCOPE);
            CompletableFuture<Object> future = new CompletableFuture<>();
            context.setAttribute("reply", future, ScriptContext.ENGINE_SCOPE);
            pending.complete(null);
        }, ScriptContext.ENGINE_SCOPE);
        
        context.setAttribute("renderPlayer", (Consumer<Object>) state -> rendered.add(state), ScriptContext.ENGINE_SCOPE);
        
        engine.setContext(context);
        
        // Execute the function code
        engine.eval(source.substring(start, end));
        
        // Call refreshPlayer and wait for completion
        engine.eval("refreshPlayer();");
        ((CompletableFuture<?>) context.getAttribute("reply")).get();
        
        context.setAttribute("activeTabId", 2, ScriptContext.ENGINE_SCOPE);
        
        // Resolve the promise with player state
        CompletableFuture<Object> replyFuture = (CompletableFuture<Object>) context.getAttribute("reply");
        replyFuture.complete(java.util.Map.of("response", java.util.Map.of("playerState", java.util.Map.of("playing", true))));
        
        // Wait for the pending operation
        pending.get();
        
        // Check that rendered length is 0 (old tab response ignored)
        if (rendered.size() != 0) {
            throw new RuntimeException("Old tab response must be ignored");
        }
        
        context.setAttribute("activeIsTikTok", false, ScriptContext.ENGINE_SCOPE);
        
        // Call refreshPlayer again
        engine.eval("refreshPlayer();");
        
        // Check calls count
        if (!context.getAttribute("calls").equals(1)) {
            throw new RuntimeException("Non-TikTok tabs must not be polled");
        }
        
        context.setAttribute("activeIsTikTok", true, ScriptContext.ENGINE_SCOPE);
        
        // Create new pending future
        pending = new CompletableFuture<>();
        context.setAttribute("reply", pending, ScriptContext.ENGINE_SCOPE);
        
        // Call refreshPlayer
        engine.eval("refreshPlayer();");
        
        // Resolve with playing state
        replyFuture = (CompletableFuture<Object>) context.getAttribute("reply");
        replyFuture.complete(java.util.Map.of("response", java.util.Map.of("playerState", java.util.Map.of("playing", true))));
        
        pending.get();
        
        // Check rendered length
        if (rendered.size() != 1) {
            throw new RuntimeException("Current tab response must render");
        }
        
        // Create another pending future
        pending = new CompletableFuture<>();
        
        // Update context
        context.setAttribute("activeTabId", 3, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("playerContextGeneration", 1, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("activeTabId", 2, ScriptContext.ENGINE_SCOPE);
        context.setAttribute("playerContextGeneration", 2, ScriptContext.ENGINE_SCOPE);
        
        // Resolve with playing false
        replyFuture = (CompletableFuture<Object>) context.getAttribute("reply");
        replyFuture.complete(java.util.Map.of("response", java.util.Map.of("playerState", java.util.Map.of("playing", false))));
        
        pending.get();
        
        // Check rendered length again
        if (rendered.size() != 1) {
            throw new RuntimeException("Returning to the same tab must not revive an old response");
        }
        
        // Check source for context invalidation pattern
        if (!Pattern.compile("async function refresh\\(\\)\\s*\\{\\s*playerContextGeneration\\+\\+;").matcher(source).find()) {
            throw new RuntimeException("Context invalidation must precede asynchronous tab lookup");
        }
    }
}
