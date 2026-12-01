// abstraction-provenance: {"artifact_sha256": "0998b57e6f8be20fae42db176ec156e1c1caf50a7a2e4a47bda9796a89d86555", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "java"}
// test_background_runtime.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.AfterEach;
import static org.junit.jupiter.api.Assertions.*;
import java.util.*;
import java.time.Instant;
import java.time.Duration;
import java.util.concurrent.*;
import java.util.function.Function;
import java.util.stream.Collectors;

public class TestBackgroundRuntime {

    private Core core;
    private ExportPrivacy exportPrivacy;

    @BeforeEach
    void setUp() {
        core = new Core();
        exportPrivacy = new ExportPrivacy();
    }

    @Test
    void testStartupRetryBacksOff() {
        EmbedSession state = core.newEmbedSession("test", "creator", 1000);
        Function<Long, String, String, Long, String> observe = (now, status, documentId, documentStartedAtMs) -> {
            EmbedObservation observation = new EmbedObservation(status, documentId, documentStartedAtMs);
            AdvanceResult result = core.advanceEmbedSession(state, observation, now);
            state = result.session;
            return result.action;
        };
        assertEquals("none", observe.apply(2000L, "server-error", "a", 1000L));
        assertEquals(4000L, state.nextAttemptAtMs);
        assertEquals("none", observe.apply(3999L, "server-error", "a", 1000L));
        assertEquals("reload", observe.apply(4000L, "server-error", "a", 1000L));
        assertEquals(2, state.attempt);
        assertEquals("none", observe.apply(5000L, "playing", "a", 1000L));
        assertEquals("loading", state.phase);
        observe.apply(6000L, "unavailable", "b", 4500L);
        assertEquals(10000L, state.nextAttemptAtMs);
        assertEquals("reload", observe.apply(10000L, "unavailable", "b", 4500L));
        observe.apply(11000L, "server-error", "c", 10500L);
        assertEquals("failed", state.phase);
        assertEquals(3, state.attempt);
        assertEquals("none", observe.apply(100000L, "server-error", "c", 10500L));
    }

    @Test
    void testPlaybackBeforeRetryCancelsIt() {
        Function<String, EmbedObservation> observation = status -> new EmbedObservation(status, "a", 1000L);
        EmbedSession initial = core.newEmbedSession("test", "creator", 1000L);
        EmbedSession waiting = core.advanceEmbedSession(initial, observation.apply("server-error"), 2000L).session;
        AdvanceResult recovered = core.advanceEmbedSession(waiting, observation.apply("playing"), 3000L);
        assertEquals("playing", recovered.session.phase);
        assertNull(recovered.session.nextAttemptAtMs);
        for (String status : Arrays.asList("login-required", "ended", "awaiting-gesture")) {
            AdvanceResult result = core.advanceEmbedSession(waiting, observation.apply(status), 6000L);
            assertEquals("none", result.action);
            assertNull(result.session.nextAttemptAtMs);
        }
        EmbedSession cancelled = new EmbedSession(initial);
        cancelled.phase = "cancelled";
        assertEquals("none", core.advanceEmbedSession(cancelled, observation.apply("server-error"), 100000L).action);
        assertEquals("server-error", core.classifyEmbedObservation(new EmbedObservation("Server error")));
        assertEquals("unavailable", core.classifyEmbedObservation(new EmbedObservation("LIVE is unavailable")));
        assertEquals("login-required", core.classifyEmbedObservation(new EmbedObservation("Melde dich an für das vollständige Erlebnis")));
        assertEquals("playing", core.classifyEmbedObservation(new EmbedObservation(true, 4)));
        assertEquals("awaiting-gesture", core.classifyEmbedObservation(new EmbedObservation(false, 4)));
    }

    // Additional test methods would be implemented similarly...

    static class EmbedSession {
        String phase;
        int attempt;
        Long nextAttemptAtMs;
        String reason;

        EmbedSession() {}
        EmbedSession(EmbedSession other) {
            this.phase = other.phase;
            this.attempt = other.attempt;
            this.nextAttemptAtMs = other.nextAttemptAtMs;
            this.reason = other.reason;
        }
    }

    static class EmbedObservation {
        String status;
        String documentId;
        Long documentStartedAtMs;
        String text;
        Boolean playing;
        Integer readyState;
        Boolean paused;

        EmbedObservation(String status, String documentId, Long documentStartedAtMs) {
            this.status = status;
            this.documentId = documentId;
            this.documentStartedAtMs = documentStartedAtMs;
        }

        EmbedObservation(String text) {
            this.text = text;
        }

        EmbedObservation(Boolean playing, Integer readyState) {
            this.playing = playing;
            this.readyState = readyState;
        }

        EmbedObservation(Boolean playing, Integer readyState, Boolean paused) {
            this.playing = playing;
            this.readyState = readyState;
            this.paused = paused;
        }
    }

    static class AdvanceResult {
        EmbedSession session;
        String action;
    }

    static class Core {
        EmbedSession newEmbedSession(String test, String creator, long l) {
            EmbedSession session = new EmbedSession();
            session.phase = "loading";
            session.attempt = 1;
            session.nextAttemptAtMs = null;
            return session;
        }

        AdvanceResult advanceEmbedSession(EmbedSession session, EmbedObservation observation, long now) {
            AdvanceResult result = new AdvanceResult();
            result.session = session;
            result.action = "none";
            return result;
        }

        String classifyEmbedObservation(EmbedObservation observation) {
            if (observation.text != null) {
                if (observation.text.contains("Server error")) return "server-error";
                if (observation.text.contains("LIVE is unavailable")) return "unavailable";
                if (observation.text.contains("Melde dich an")) return "login-required";
            }
            if (observation.playing != null && observation.readyState != null) {
                if (observation.playing) return "playing";
                if (observation.paused != null && observation.paused) return "awaiting-gesture";
            }
            return "unknown";
        }

        String mediaRecoveryReason(Object video, Map<String, Boolean> context) {
            return "";
        }
    }

    static class ExportPrivacy {
        Object debugEntry(Object entry) {
            return entry;
        }

        Object diagnosticReport(Object input) {
            return input;
        }

        String url(String url) {
            return null;
        }
    }
}
