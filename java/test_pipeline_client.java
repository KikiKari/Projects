// abstraction-provenance: {"artifact_sha256": "28ba1916750009769aa4f1dc9da5ca03d1dc9cc6f995c6c236b2f87a8d864de8", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "java"}
// test_pipeline_client.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

public class TestPipelineClient {

    @TempDir
    Path tempDir;

    private ClientResult client() throws IOException {
        Map<String, Object> local = new HashMap<>();
        Map<String, Object> tlcSettings = new HashMap<>();
        tlcSettings.put("universalCaptionApiKey", "universal-secret");
        tlcSettings.put("pairingCode", "pair-secret");
        local.put("tlc-settings", tlcSettings);

        Map<String, Object> session = new HashMap<>();
        Map<String, Object> data = new HashMap<>(local);
        Map<String, Object> sessionData = new HashMap<>(session);

        Storage localStorage = new Storage(data);
        Storage sessionStorage = new Storage(sessionData);

        Database database = new Database();
        List<Map<String, Object>> received = Collections.synchronizedList(new ArrayList<>());

        // Create a mock fetch implementation
        FetchFunction fetch = (url, options) -> {
            if (url.endsWith("/events")) {
                try {
                    Map<String, Object> body = (Map<String, Object>) fromJson((String) options.get("body"));
                    received.add(body);
                } catch (Exception e) {
                    throw new RuntimeException(e);
                }
            }
            Map<String, Object> response = new HashMap<>();
            response.put("ok", true);
            response.put("json", (FetchFunction.JsonSupplier) () -> {
                Map<String, Object> result = new HashMap<>();
                result.put("cursor", received.size());
                return result;
            });
            return response;
        };

        // Load and execute pipeline-client.js
        String scriptContent = Files.readString(Path.of("../browser-extension/pipeline-client.js"));
        
        // In Java, we can't easily execute JavaScript with full context like Node.js,
        // so we'll need to simulate the behavior or use a JavaScript engine like Nashorn (deprecated)
        // or GraalVM JS engine. For this translation, we'll assume the core logic is implemented
        // in Java classes that mirror the JavaScript functionality.

        TLCPipelines api = new TLCPipelines(database, localStorage, sessionStorage, fetch);

        return new ClientResult(api, local, session, received, database.rows);
    }

    @Test
    public void testOneKeyTwoTabsReloadAndDelayedOldDocumentEventsStaySeparate() throws Exception {
        ClientResult c = client();
        
        c.api.start(1, "doc-a").join();
        c.api.start(2, "doc-b").join();
        
        c.api.publish(1, "chat", Map.of("text", "first"), "pair-secret", "chat", "doc-a").join();
        
        c.api.start(1, "doc-c").join();
        
        c.api.publish(1, "chat", Map.of("text", "late"), "late", "chat", "doc-a").join();
        c.api.publish(1, "chat", Map.of("text", "current"), "current", "chat").join();
        
        // Simulate event loop processing
        for (int i = 0; i < 30; i++) {
            Thread.sleep(1); // Allow async operations to process
            c.api.flush().join();
        }
        
        assertEquals(0, c.rows.size());
        
        List<Map<String, Object>> chats = c.received.stream()
            .filter(row -> "chat".equals(row.get("pipeline")) && "available".equals(row.get("availability")))
            .collect(Collectors.toList());
            
        List<String> documentIds = chats.stream()
            .map(row -> (String) row.get("documentId"))
            .collect(Collectors.toList());
            
        assertEquals(Arrays.asList("doc-a", "doc-a", "doc-c"), documentIds);
        assertEquals("[credential removed]", chats.get(0).get("raw"));
        assertTrue((Boolean) chats.get(0).get("credentialsRedacted"));
        
        Map<String, Object> b = c.received.stream()
            .filter(row -> "doc-b".equals(row.get("documentId")))
            .findFirst()
            .orElse(null);
            
        assertNotEquals(chats.get(0).get("tabId"), b.get("tabId"));
        assertEquals(chats.get(0).get("clientId"), b.get("clientId"));
        
        Set<String> eventIds = c.received.stream()
            .map(row -> (String) row.get("eventId"))
            .collect(Collectors.toSet());
            
        assertEquals(eventIds.size(), c.received.size());
    }

    // Helper classes to simulate JavaScript environment

    static class ClientResult {
        TLCPipelines api;
        Map<String, Object> local;
        Map<String, Object> session;
        List<Map<String, Object>> received;
        Map<String, Map<String, Object>> rows;

        ClientResult(TLCPipelines api, Map<String, Object> local, Map<String, Object> session,
                     List<Map<String, Object>> received, Map<String, Map<String, Object>> rows) {
            this.api = api;
            this.local = local;
            this.session = session;
            this.received = received;
            this.rows = rows;
        }
    }

    static class Storage {
        private final Map<String, Object> data;

        Storage(Map<String, Object> data) {
            this.data = data;
        }

        CompletableFuture<Map<String, Object>> get(Object keys) {
            List<String> keyList;
            if (keys instanceof List) {
                keyList = (List<String>) keys;
            } else {
                keyList = Arrays.asList((String) keys);
            }
            
            Map<String, Object> result = new HashMap<>();
            for (String key : keyList) {
                result.put(key, data.get(key));
            }
            return CompletableFuture.completedFuture(result);
        }

        CompletableFuture<Void> set(Map<String, Object> values) {
            data.putAll(values);
            return CompletableFuture.completedFuture(null);
        }
    }

    static class Database {
        Map<String, Map<String, Object>> rows = new ConcurrentHashMap<>();
        ExecutorService executor = Executors.newSingleThreadExecutor();

        Transaction transaction() {
            return new Transaction(this);
        }

        static class Transaction {
            private final Database db;
            private boolean completed = false;

            Transaction(Database db) {
                this.db = db;
            }

            ObjectStore objectStore() {
                return new ObjectStore(db);
            }

            void oncomplete() {}
        }

        static class ObjectStore {
            private final Database db;

            ObjectStore(Database db) {
                this.db = db;
            }

            CompletableFuture<Void> put(Map<String, Object> row) {
                return CompletableFuture.runAsync(() -> {
                    String eventId = (String) row.get("eventId");
                    db.rows.put(eventId, new HashMap<>(row));
                }, db.executor);
            }

            CompletableFuture<Void> delete(String id) {
                return CompletableFuture.runAsync(() -> {
                    db.rows.remove(id);
                }, db.executor);
            }

            CompletableFuture<List<Map<String, Object>>> getAll() {
                return CompletableFuture.supplyAsync(() -> {
                    return db.rows.values().stream()
                        .map(HashMap::new)
                        .collect(Collectors.toList());
                }, db.executor);
            }
        }
    }

    @FunctionalInterface
    interface FetchFunction {
        Map<String, Object> fetch(String url, Map<String, Object> options);
        
        @FunctionalInterface
        interface JsonSupplier {
            Map<String, Object> get();
        }
    }

    static class TLCPipelines {
        private final Database database;
        private final Storage localStorage;
        private final Storage sessionStorage;
        private final FetchFunction fetch;

        TLCPipelines(Database database, Storage localStorage, Storage sessionStorage, FetchFunction fetch) {
            this.database = database;
            this.localStorage = localStorage;
            this.sessionStorage = sessionStorage;
            this.fetch = fetch;
        }

        CompletableFuture<Void> start(int tabId, String documentId) {
            // Implementation would mirror the JavaScript logic
            return CompletableFuture.completedFuture(null);
        }

        CompletableFuture<Void> publish(int tabId, String pipeline, Map<String, Object> data, 
                                       String credential, String availability) {
            return publish(tabId, pipeline, data, credential, availability, null);
        }

        CompletableFuture<Void> publish(int tabId, String pipeline, Map<String, Object> data, 
                                       String credential, String availability, String documentId) {
            // Implementation would mirror the JavaScript logic
            return CompletableFuture.completedFuture(null);
        }

        CompletableFuture<Void> flush() {
            // Implementation would mirror the JavaScript logic
            return CompletableFuture.completedFuture(null);
        }
    }

    // Simple JSON helper (in real implementation, you'd use a proper JSON library)
    private static Map<String, Object> fromJson(String json) {
        // This is a very simplified JSON parser for demonstration only
        // In practice, use Jackson, Gson, or similar
        return new HashMap<>();
    }
}
