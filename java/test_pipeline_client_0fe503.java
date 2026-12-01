// abstraction-provenance: {"artifact_sha256": "df3b8ced3c0c7f51dd9a118355ac05eff0802e435783efdded0f8cec29cf678f", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "java"}
// test_pipeline_client.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.function.Consumer;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

public class TestPipelineClient {

    private static class Storage {
        private final Map<String, Object> data;

        public Storage(Map<String, Object> data) {
            this.data = data;
        }

        public CompletableFuture<Map<String, Object>> get(Object keys) {
            Set<String> keySet = keys instanceof String ? Collections.singleton((String) keys) : new HashSet<>((List<String>) keys);
            Map<String, Object> result = new HashMap<>();
            for (String key : keySet) {
                result.put(key, data.get(key));
            }
            return CompletableFuture.completedFuture(result);
        }

        public CompletableFuture<Void> set(Map<String, Object> values) {
            data.putAll(values);
            return CompletableFuture.completedFuture(null);
        }
    }

    private static class DatabaseRow {
        public String eventId;
        public String documentId;
        public String pipeline;
        public String availability;
        public Object raw;
        public boolean credentialsRedacted;
        public String tabId;
        public String clientId;

        // Deep copy constructor
        public DatabaseRow(DatabaseRow other) {
            this.eventId = other.eventId;
            this.documentId = other.documentId;
            this.pipeline = other.pipeline;
            this.availability = other.availability;
            this.raw = other.raw; // In a real scenario, you might need deep copy logic here
            this.credentialsRedacted = other.credentialsRedacted;
            this.tabId = other.tabId;
            this.clientId = other.clientId;
        }
    }

    private static class IndexedDB {
        private final Map<String, DatabaseRow> rows = new ConcurrentHashMap<>();

        public Transaction transaction() {
            return new Transaction(rows);
        }

        public static class Transaction {
            private final Map<String, DatabaseRow> rows;

            public Transaction(Map<String, DatabaseRow> rows) {
                this.rows = rows;
            }

            public ObjectStore objectStore() {
                return new ObjectStore(rows);
            }

            public static class ObjectStore {
                private final Map<String, DatabaseRow> rows;

                public ObjectStore(Map<String, DatabaseRow> rows) {
                    this.rows = rows;
                }

                public CompletableFuture<Void> put(DatabaseRow row) {
                    rows.put(row.eventId, new DatabaseRow(row));
                    return CompletableFuture.completedFuture(null);
                }

                public CompletableFuture<Void> delete(String id) {
                    rows.remove(id);
                    return CompletableFuture.completedFuture(null);
                }

                public CompletableFuture<List<DatabaseRow>> getAll() {
                    List<DatabaseRow> result = rows.values().stream()
                            .map(DatabaseRow::new)
                            .collect(Collectors.toList());
                    return CompletableFuture.completedFuture(result);
                }
            }
        }
    }

    private static class ClientContext {
        public TLCPipelines TLCPipelines;
        public Map<String, Object> local;
        public Map<String, Object> session;
        public List<Map<String, Object>> received;
        public Map<String, DatabaseRow> rows;

        public ClientContext() {
            this.local = new HashMap<>();
            this.local.put("tlc-settings", Map.of(
                    "universalCaptionApiKey", "universal-secret",
                    "pairingCode", "pair-secret"
            ));
            this.session = new HashMap<>();
            this.received = new ArrayList<>();
            this.rows = new ConcurrentHashMap<>();
        }
    }

    private static class TLCPipelines {
        // This would be implemented based on the actual pipeline-client.js logic
        // For now, we'll provide stub methods to satisfy the test

        public CompletableFuture<Void> start(int tabId, String documentId) {
            // Implementation would go here
            return CompletableFuture.completedFuture(null);
        }

        public CompletableFuture<Void> publish(int tabId, String pipeline, Map<String, Object> data, String credential, String availability) {
            return publish(tabId, pipeline, data, credential, availability, null);
        }

        public CompletableFuture<Void> publish(int tabId, String pipeline, Map<String, Object> data, String credential, String availability, String documentId) {
            // Implementation would go here
            return CompletableFuture.completedFuture(null);
        }

        public CompletableFuture<Void> flush() {
            // Implementation would go here
            return CompletableFuture.completedFuture(null);
        }
    }

    private ClientContext client() {
        ClientContext context = new ClientContext();

        // Simulate loading and running pipeline-client.js
        // In Java, we can't directly execute JavaScript, so we'll need to implement
        // the equivalent functionality or use a JavaScript engine like Nashorn (deprecated)
        // or GraalVM's JS engine. For this example, we'll simulate the behavior.

        context.TLCPipelines = new TLCPipelines();

        return context;
    }

    @Test
    public void oneKeyTwoTabsReloadAndDelayedOldDocumentEventsStaySeparate() throws Exception {
        ClientContext c = client();
        
        // Execute the test steps
        c.TLCPipelines.start(1, "doc-a").join();
        c.TLCPipelines.start(2, "doc-b").join();
        
        Map<String, Object> chatData1 = new HashMap<>();
        chatData1.put("text", "first");
        c.TLCPipelines.publish(1, "chat", chatData1, "pair-secret", "chat", "doc-a").join();
        
        c.TLCPipelines.start(1, "doc-c").join();
        
        Map<String, Object> chatData2 = new HashMap<>();
        chatData2.put("text", "late");
        c.TLCPipelines.publish(1, "chat", chatData2, "late", "chat", "doc-a").join();
        
        Map<String, Object> chatData3 = new HashMap<>();
        chatData3.put("text", "current");
        c.TLCPipelines.publish(1, "chat", chatData3, "current", "chat").join();
        
        // Simulate event loop processing
        for (int i = 0; i < 30; i++) {
            Thread.sleep(1); // Allow asynchronous operations to complete
            c.TLCPipelines.flush().join();
        }
        
        // Assertions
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
        
        Set<Object> eventIds = c.received.stream()
                .map(row -> row.get("eventId"))
                .collect(Collectors.toSet());
        assertEquals(eventIds.size(), c.received.size());
    }
}
