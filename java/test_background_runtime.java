// abstraction-provenance: {"artifact_sha256": "4b786f3f3dddb5e9dd3fe7f162b6e0383850bc8980c71462d59f55b6fa598700", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "java"}
// test_background_runtime.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;
import static org.junit.jupiter.api.Assertions.*;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.time.Instant;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;
import javax.script.ScriptEngine;
import javax.script.ScriptEngineManager;
import javax.script.ScriptException;

public class TestBackgroundRuntime {
    private String extensionPath;
    private Map<String, Object> core;
    private Map<String, Object> exportPrivacy;

    @BeforeEach
    public void setUp() throws IOException, ScriptException {
        extensionPath = Paths.get(System.getProperty("user.dir"), "../browser-extension").toAbsolutePath().toString();
        ScriptEngine engine = new ScriptEngineManager().getEngineByName("javascript");
        
        // Load JavaScript files
        String coreJs = Files.readString(Paths.get(extensionPath, "content-core.js"), StandardCharsets.UTF_8);
        String privacyJs = Files.readString(Paths.get(extensionPath, "export-privacy.js"), StandardCharsets.UTF_8);
        String backgroundJs = Files.readString(Paths.get(extensionPath, "background.js"), StandardCharsets.UTF_8);
        
        engine.eval(coreJs);
        engine.eval(privacyJs);
        core = (Map<String, Object>) engine.get("TLC_CONTENT_CORE");
        exportPrivacy = (Map<String, Object>) engine.get("TLC_EXPORT_PRIVACY");
    }

    @Test
    public void testStartupRetryBacksOffCapsAtThreeAttemptsAndIgnoresStaleDocuments() {
        Map<String, Object> state = (Map<String, Object>) core.get("newEmbedSession").apply(Arrays.asList("test", "creator", 1000));
        
        Function<Map<String, Object>, Object> observe = (params) -> {
            long now = (long) params.get("now");
            String status = (String) params.get("status");
            String documentId = params.containsKey("documentId") ? (String) params.get("documentId") : "a";
            long documentStartedAtMs = params.containsKey("documentStartedAtMs") ? (long) params.get("documentStartedAtMs") : 1000;
            
            Map<String, Object> observation = new HashMap<>();
            observation.put("status", status);
            observation.put("documentId", documentId);
            observation.put("documentStartedAtMs", documentStartedAtMs);
            
            Map<String, Object> result = (Map<String, Object>) core.get("advanceEmbedSession").apply(Arrays.asList(state, observation, now));
            state.clear();
            state.putAll((Map<String, Object>) result.get("session"));
            return result.get("action");
        };
        
        assertEquals("none", observe.apply(Map.of("now", 2000L, "status", "server-error")));
        assertEquals(4000L, state.get("nextAttemptAtMs"));
        assertEquals("none", observe.apply(Map.of("now", 3999L, "status", "server-error")));
        assertEquals("reload", observe.apply(Map.of("now", 4000L, "status", "server-error")));
        assertEquals(2, state.get("attempt"));
        assertEquals("none", observe.apply(Map.of("now", 5000L, "status", "playing")));
        assertEquals("loading", state.get("phase"));
        observe.apply(Map.of("now", 6000L, "status", "unavailable", "documentId", "b", "documentStartedAtMs", 4500L));
        assertEquals(10000L, state.get("nextAttemptAtMs"));
        assertEquals("reload", observe.apply(Map.of("now", 10000L, "status", "unavailable", "documentId", "b", "documentStartedAtMs", 4500L)));
        observe.apply(Map.of("now", 11000L, "status", "server-error", "documentId", "c", "documentStartedAtMs", 10500L));
        assertEquals("failed", state.get("phase"));
        assertEquals(3, state.get("attempt"));
        assertEquals("none", observe.apply(Map.of("now", 100000L, "status", "server-error", "documentId", "c", "documentStartedAtMs", 10500L)));
    }
    
    @Test
    public void testPlaybackBeforeRetryCancelsItWhileLoginEndedGestureNeverReload() {
        Function<String, Map<String, Object>> observation = (status) -> {
            Map<String, Object> obs = new HashMap<>();
            obs.put("status", status);
            obs.put("documentId", "a");
            obs.put("documentStartedAtMs", 1000L);
            return obs;
        };
        
        Map<String, Object> initial = (Map<String, Object>) core.get("newEmbedSession").apply(Arrays.asList("test", "creator", 1000));
        Map<String, Object> waiting = (Map<String, Object>) ((Map<String, Object>) core.get("advanceEmbedSession")
                .apply(Arrays.asList(initial, observation.apply("server-error"), 2000L))).get("session");
        Map<String, Object> recovered = (Map<String, Object>) core.get("advanceEmbedSession")
                .apply(Arrays.asList(waiting, observation.apply("playing"), 3000L));
                
        assertEquals("playing", ((Map<String, Object>) recovered.get("session")).get("phase"));
        assertNull(((Map<String, Object>) recovered.get("session")).get("nextAttemptAtMs"));
        
        for (String status : Arrays.asList("login-required", "ended", "awaiting-gesture")) {
            Map<String, Object> result = (Map<String, Object>) core.get("advanceEmbedSession")
                    .apply(Arrays.asList(waiting, observation.apply(status), 6000L));
            assertEquals("none", result.get("action"));
            assertNull(((Map<String, Object>) result.get("session")).get("nextAttemptAtMs"));
        }
        
        Map<String, Object> cancelledInitial = new HashMap<>(initial);
        cancelledInitial.put("phase", "cancelled");
        assertEquals("none", ((Map<String, Object>) core.get("advanceEmbedSession")
                .apply(Arrays.asList(cancelledInitial, observation.apply("server-error"), 100000L))).get("action"));
                
        assertEquals("server-error", core.get("classifyEmbedObservation").apply(Map.of("text", "Server error")));
        assertEquals("unavailable", core.get("classifyEmbedObservation").apply(Map.of("text", "LIVE is unavailable")));
        assertEquals("login-required", core.get("classifyEmbedObservation").apply(Map.of("text", "Melde dich an für das vollständige Erlebnis")));
        assertEquals("playing", core.get("classifyEmbedObservation").apply(Map.of("playing", true, "readyState", 4)));
        assertEquals("awaiting-gesture", core.get("classifyEmbedObservation").apply(Map.of("paused", true, "readyState", 4)));
    }
}
