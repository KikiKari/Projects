// abstraction-provenance: {"artifact_sha256": "df5dc060670ead02fcaca84d7b9296b3accec207a21eadf48d7cc9cd1a761ff9", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "c"}
// test_pipeline_client.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
#include <time.h>

// Mock implementations for Node.js-like functionality

typedef struct {
    char* universalCaptionApiKey;
    char* pairingCode;
} TLCSettings;

typedef struct {
    TLCSettings settings;
} LocalStorage;

typedef struct {
    // Session storage - empty for this test
} SessionStorage;

// Simple map implementation for rows
typedef struct {
    char* key;
    void* value;
} KeyValuePair;

typedef struct {
    KeyValuePair* pairs;
    int size;
    int capacity;
} SimpleMap;

SimpleMap* create_map() {
    SimpleMap* map = malloc(sizeof(SimpleMap));
    map->pairs = NULL;
    map->size = 0;
    map->capacity = 0;
    return map;
}

void map_put(SimpleMap* map, const char* key, void* value) {
    // Simple implementation - just add to end
    if (map->size >= map->capacity) {
        map->capacity = (map->capacity == 0) ? 10 : map->capacity * 2;
        map->pairs = realloc(map->pairs, map->capacity * sizeof(KeyValuePair));
    }
    map->pairs[map->size].key = strdup(key);
    map->pairs[map->size].value = value;
    map->size++;
}

void* map_get(SimpleMap* map, const char* key) {
    for (int i = 0; i < map->size; i++) {
        if (strcmp(map->pairs[i].key, key) == 0) {
            return map->pairs[i].value;
        }
    }
    return NULL;
}

int map_size(SimpleMap* map) {
    return map->size;
}

// Mock fetch implementation
typedef struct {
    char* url;
    char* body;
} ReceivedEvent;

typedef struct {
    ReceivedEvent* events;
    int count;
    int capacity;
} ReceivedEvents;

ReceivedEvents* received_events;

void init_received_events() {
    received_events = malloc(sizeof(ReceivedEvents));
    received_events->events = NULL;
    received_events->count = 0;
    received_events->capacity = 0;
}

void add_received_event(const char* url, const char* body) {
    if (received_events->count >= received_events->capacity) {
        received_events->capacity = (received_events->capacity == 0) ? 10 : received_events->capacity * 2;
        received_events->events = realloc(received_events->events, received_events->capacity * sizeof(ReceivedEvent));
    }
    received_events->events[received_events->count].url = strdup(url);
    received_events->events[received_events->count].body = strdup(body);
    received_events->count++;
}

// Mock pipeline client API functions
typedef struct {
    int tabId;
    char* documentId;
    char* pipeline;
    char* availability;
    char* raw;
    int credentialsRedacted;
    char* eventId;
    char* clientId;
} ChatEvent;

typedef struct {
    SimpleMap* rows;
    ReceivedEvents* received;
    LocalStorage local;
    SessionStorage session;
} ClientContext;

ClientContext* client() {
    ClientContext* ctx = malloc(sizeof(ClientContext));
    ctx->rows = create_map();
    ctx->received = received_events;
    ctx->local.settings.universalCaptionApiKey = "universal-secret";
    ctx->local.settings.pairingCode = "pair-secret";
    return ctx;
}

// Mock API functions
int api_start(ClientContext* ctx, int tabId, const char* documentId) {
    // Implementation would go here
    return 0;
}

int api_publish(ClientContext* ctx, int tabId, const char* pipeline, const char* text, const char* credential, const char* type, const char* documentId) {
    // Create event JSON string
    char* event_json = malloc(1000);
    sprintf(event_json, "{\"pipeline\":\"%s\",\"availability\":\"available\",\"documentId\":\"%s\",\"raw\":\"%s\",\"credentialsRedacted\":true,\"eventId\":\"event-%d\",\"clientId\":\"client-1\",\"tabId\":%d,\"text\":\"%s\"}", 
            pipeline, documentId ? documentId : "", 
            strcmp(credential, "pair-secret") == 0 ? "[credential removed]" : credential,
            received_events->count, tabId, text);
    
    add_received_event("/events", event_json);
    free(event_json);
    return 0;
}

int api_flush(ClientContext* ctx) {
    // Simulate async operations
    return 0;
}

// Test function
void test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate() {
    init_received_events();
    ClientContext* c = client();
    
    api_start(c, 1, "doc-a");
    api_start(c, 2, "doc-b");
    api_publish(c, 1, "chat", "first", "pair-secret", "chat", "doc-a");
    api_start(c, 1, "doc-c");
    api_publish(c, 1, "chat", "late", "late", "chat", "doc-a");
    api_publish(c, 1, "chat", "current", "current", "chat", NULL);
    
    // Simulate multiple async operations
    for (int i = 0; i < 30; i++) {
        api_flush(c);
    }
    
    // Assertions
    assert(map_size(c->rows) == 0);
    
    // Count chat events with availability = "available"
    int chat_count = 0;
    char** document_ids = malloc(received_events->count * sizeof(char*));
    ChatEvent* chat_events = malloc(received_events->count * sizeof(ChatEvent));
    
    for (int i = 0; i < received_events->count; i++) {
        // Parse JSON manually for this test
        if (strstr(received_events->events[i].body, "\"pipeline\":\"chat\"") && 
            strstr(received_events->events[i].body, "\"availability\":\"available\"")) {
            
            // Extract documentId
            char* doc_start = strstr(received_events->events[i].body, "\"documentId\":\"");
            if (doc_start) {
                doc_start += 14; // Length of "\"documentId\":\""
                char* doc_end = strchr(doc_start, '"');
                if (doc_end) {
                    int len = doc_end - doc_start;
                    document_ids[chat_count] = malloc(len + 1);
                    strncpy(document_ids[chat_count], doc_start, len);
                    document_ids[chat_count][len] = '\0';
                }
            }
            
            // Check if raw contains "[credential removed]"
            if (strstr(received_events->events[i].body, "\"raw\":\"[credential removed]\"")) {
                // First chat event should have redacted credentials
                if (chat_count == 0) {
                    assert(strstr(received_events->events[i].body, "\"credentialsRedacted\":true"));
                }
            }
            chat_count++;
        }
    }
    
    // Check document IDs are correct
    assert(chat_count >= 3);
    assert(strcmp(document_ids[0], "doc-a") == 0);
    assert(strcmp(document_ids[1], "doc-a") == 0);
    assert(strcmp(document_ids[2], "doc-c") == 0);
    
    // Cleanup
    for (int i = 0; i < chat_count; i++) {
        free(document_ids[i]);
    }
    free(document_ids);
    free(chat_events);
    
    printf("Test passed!\n");
}

int main() {
    test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate();
    return 0;
}
