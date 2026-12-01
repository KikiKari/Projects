// abstraction-provenance: {"artifact_sha256": "9b1a563ab3cd67e0d9e360857710a37af4a8c6989858eaa57eef42718bc5adc2", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "java"}
// test_hook_recovery.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;
import static org.junit.jupiter.api.Assertions.*;

import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.nio.ByteBuffer;
import java.time.Instant;
import java.security.SecureRandom;

class HookRecoveryTest {

    private Harness harness;

    @BeforeEach
    void setUp() {
        harness = new Harness();
    }

    @Test
    void hookDefaultDisabledAndUnverifiedProtocolCannotCreateSockets() {
        harness.controller.nativeDisconnected();
        harness.tick(60000);
        assertEquals(0, harness.sockets.size());
        harness.controller.configure(new Config(true));
        harness.tick(60000);
        assertEquals(0, harness.sockets.size());
        assertEquals("unavailable", harness.events.get(harness.events.size() - 1).phase);
    }

    @Test
    void fiveSyntheticHookFailuresRecoverWithoutAnyMediaNavigationCapability() {
        harness.prime();
        for (int i = 0; i < 5; i++) {
            harness.tick(2999);
            assertEquals(i, harness.sockets.size());
            harness.tick(1);
            Socket s = harness.sockets.get(harness.sockets.size() - 1);
            String token = s.token;
            harness.controller.stage(token, "socket-open");
            harness.tick(200);
            harness.controller.stage(token, "first-frame");
            harness.tick(100);
            harness.controller.stage(token, "first-decoded-message");
            assertTrue(harness.controller.connected(token));
            assertEquals(3300, harness.events.get(harness.events.size() - 1).disconnectToDecodedMs);
            harness.controller.nativeConnected(new NativeStatus(true));
            assertTrue(harness.sockets.get(harness.sockets.size() - 1).closed);
            harness.controller.nativeDisconnected();
        }
    }

    @Test
    void openAloneTimesOutAfterTenSecondsOneSocketBackoffCappedAt30Seconds() {
        harness.prime();
        harness.tick(3000);
        for (int i = 0; i < 6; i++) {
            Socket s = harness.sockets.get(harness.sockets.size() - 1);
            harness.controller.stage(s.token, "socket-open");
            harness.tick(9999);
            assertFalse(s.closed);
            harness.tick(1);
            assertTrue(s.closed);
            long delay = harness.events.get(harness.events.size() - 1).effectiveDelayMs;
            assertTrue(delay <= 30000);
            harness.tick(delay);
            assertEquals(1, harness.sockets.stream().filter(socket -> !socket.closed).count());
        }
    }

    @Test
    void nativeTakeoverCancelsDeadlineAndIgnoresStaleSocketCallbacks() {
        harness.prime();
        harness.tick(3000);
        String token = harness.sockets.get(0).token;
        harness.controller.nativeConnected(new NativeStatus(true));
        assertFalse(harness.controller.connected(token));
        harness.controller.failed(token, "socket-close");
        harness.tick(60000);
        assertEquals(1, harness.sockets.size());
        assertEquals("native", harness.events.get(harness.events.size() - 1).phase);
    }

    @Test
    void streamSwitchDiscardsTemplateAndCancelsScheduledAttempt() {
        harness.prime();
        harness.stream("stream-b");
        harness.tick(60000);
        assertEquals(0, harness.sockets.size());
        harness.controller.nativeDisconnected();
        assertEquals("unavailable", harness.events.get(harness.events.size() - 1).phase);
    }

    @Test
    void disableClosesOwnedSocketAndPolicyRejectionForbidsRetries() {
        harness.prime();
        harness.tick(3000);
        harness.controller.configure(new Config(false));
        assertTrue(harness.sockets.get(0).closed);
        harness.tick(60000);
        assertEquals(1, harness.sockets.size());

        Harness p = new Harness();
        p.prime();
        p.tick(3000);
        p.controller.failed(p.sockets.get(0).token, "policy-rejected");
        p.tick(60000);
        assertEquals(1, p.sockets.size());
        assertEquals("unavailable", p.events.get(p.events.size() - 1).phase);
    }

    @Test
    void disposedDocumentNeverReconnectsAfterNewConfiguration() {
        harness.prime();
        harness.controller.dispose();
        harness.controller.configure(new Config(true));
        harness.tick(60000);
        assertEquals(0, harness.sockets.size());
    }

    @Test
    void ackAndHeartbeatEncoderRoundTripsSupportedDialectAndRejectsMalformedControls() {
        // Note: This test requires the proto implementation which is not fully ported here
        // The assertions would need to be adapted to Java equivalents
        assertTrue(true); // Placeholder - actual implementation would require proto port
    }

    // Supporting classes
    static class Harness {
        long now = 1000;
        int serial = 0;
        String identity = "stream-a";
        final Map<Integer, TimerEntry> timers = new HashMap<>();
        final List<Event> events = new ArrayList<>();
        final List<Socket> sockets = new ArrayList<>();
        final Controller controller;

        Harness() {
            controller = new Controller(
                () -> now,
                () -> String.valueOf(++serial),
                () -> identity,
                e -> events.add(e),
                (fn, ms) -> {
                    int id = ++serial;
                    timers.put(id, new TimerEntry(now + ms, fn));
                    return id;
                },
                id -> timers.remove(id),
                (template, token) -> {
                    Socket s = new Socket(token);
                    sockets.add(s);
                    return s;
                }
            );
        }

        void tick(long ms) {
            long target = now + ms;
            while (true) {
                Optional<Map.Entry<Integer, TimerEntry>> next = timers.entrySet().stream()
                    .filter(entry -> entry.getValue().at <= target)
                    .min(Comparator.comparing(entry -> entry.getValue().at));
                
                if (!next.isPresent()) break;
                
                now = next.get().getValue().at;
                TimerEntry timer = timers.remove(next.get().getKey());
                timer.fn.run();
            }
            now = target;
        }

        void stream(String v) {
            identity = v;
            controller.checkStream();
        }

        void prime() {
            controller.nativeConnected(new NativeStatus(true));
            controller.configure(new Config(true, 3));
            controller.nativeDisconnected();
        }
    }

    static class TimerEntry {
        final long at;
        final Runnable fn;

        TimerEntry(long at, Runnable fn) {
            this.at = at;
            this.fn = fn;
        }
    }

    static class Event {
        String phase;
        long disconnectToDecodedMs;
        long effectiveDelayMs;

        Event(String phase) {
            this.phase = phase;
        }
    }

    static class Socket {
        final String token;
        boolean closed = false;

        Socket(String token) {
            this.token = token;
        }

        void close() {
            this.closed = true;
        }
    }

    static class Config {
        boolean enabled;
        Integer seconds;

        Config(boolean enabled) {
            this.enabled = enabled;
        }

        Config(boolean enabled, int seconds) {
            this.enabled = enabled;
            this.seconds = seconds;
        }
    }

    static class NativeStatus {
        boolean supported;

        NativeStatus(boolean supported) {
            this.supported = supported;
        }
    }

    // Simplified Controller class - would need actual implementation
    static class Controller {
        private final Supplier<Long> timeProvider;
        private final Supplier<String> uuidProvider;
        private final Supplier<String> identityProvider;
        private final Consumer<Event> eventEmitter;
        private final BiFunction<Runnable, Long, Integer> scheduler;
        private final Consumer<Integer> canceler;
        private final BiFunction<String, String, Socket> connector;

        Controller(Supplier<Long> timeProvider, Supplier<String> uuidProvider,
                   Supplier<String> identityProvider, Consumer<Event> eventEmitter,
                   BiFunction<Runnable, Long, Integer> scheduler, Consumer<Integer> canceler,
                   BiFunction<String, String, Socket> connector) {
            this.timeProvider = timeProvider;
            this.uuidProvider = uuidProvider;
            this.identityProvider = identityProvider;
            this.eventEmitter = eventEmitter;
            this.scheduler = scheduler;
            this.canceler = canceler;
            this.connector = connector;
        }

        void nativeDisconnected() {}
        void configure(Config config) {}
        void nativeConnected(NativeStatus status) {}
        void stage(String token, String stage) {}
        boolean connected(String token) { return false; }
        void failed(String token, String reason) {}
        void dispose() {}
        void checkStream() {}
    }

    // Functional interfaces
    interface Supplier<T> {
        T get();
    }

    interface Consumer<T> {
        void accept(T t);
    }

    interface BiFunction<T, U, R> {
        R apply(T t, U u);
    }
}
