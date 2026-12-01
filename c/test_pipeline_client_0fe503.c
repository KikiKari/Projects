// abstraction-provenance: {"artifact_sha256": "a9b9f47e8d068ef33af54ff9b82972c75a53da1ac80535235f9b1ed0aab81f11", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "c"}
// test_pipeline_client.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

// Mocking basic structures and functions to simulate JavaScript environment

typedef struct {
    char* key;
    void* value;
} KeyValuePair;

typedef struct {
    KeyValuePair* items;
    int count;
    int capacity;
} StorageData;

typedef struct {
    char* eventId;
    char* pipeline;
    char* availability;
    char* documentId;
    char* raw;
    int credentialsRedacted;
    char* tabId;
    char* clientId;
} ReceivedEvent;

typedef struct {
    ReceivedEvent* events;
    int count;
    int capacity;
} ReceivedEvents;

typedef struct {
    char* key;
    void* value;
} Row;

typedef struct {
    Row* rows;
    int count;
    int capacity;
} RowsMap;

typedef struct {
    StorageData local;
    StorageData session;
    RowsMap rows_map;
    ReceivedEvents received;
} ClientContext;

ClientContext* client() {
    ClientContext* ctx = malloc(sizeof(ClientContext));
    memset(ctx, 0, sizeof(ClientContext));

    // Initialize local storage with settings
    ctx->local.capacity = 2;
    ctx->local.items = malloc(ctx->local.capacity * sizeof(KeyValuePair));
    ctx->local.items[0].key = strdup("tlc-settings");
    ctx->local.items[0].value = malloc(sizeof(char*) * 2);
    ((char**)ctx->local.items[0].value)[0] = strdup("universal-secret");
    ((char**)ctx->local.items[0].value)[1] = strdup("pair-secret");

    // Initialize rows map
    ctx->rows_map.capacity = 10;
    ctx->rows_map.rows = malloc(ctx->rows_map.capacity * sizeof(Row));
    ctx->rows_map.count = 0;

    // Initialize received events
    ctx->received.capacity = 10;
    ctx->received.events = malloc(ctx->received.capacity * sizeof(ReceivedEvent));
    ctx->received.count = 0;

    return ctx;
}

void api_start(ClientContext* ctx, int tabId, const char* documentId) {
    // Simulate starting a tab/document
    printf("Starting tab %d with document %s\n", tabId, documentId);
}

void api_publish(ClientContext* ctx, int tabId, const char* pipeline, const char* text, const char* credential, const char* type, const char* documentId) {
    // Simulate publishing an event
    if (ctx->received.count >= ctx->received.capacity) {
        ctx->received.capacity *= 2;
        ctx->received.events = realloc(ctx->received.events, ctx->received.capacity * sizeof(ReceivedEvent));
    }

    ReceivedEvent* event = &ctx->received.events[ctx->received.count++];
    event->eventId = malloc(50);
    snprintf(event->eventId, 50, "event-%d", ctx->received.count);
    event->pipeline = strdup(pipeline);
    event->availability = strdup("available");
    event->documentId = strdup(documentId);
    event->raw = strdup(text);
    event->credentialsRedacted = (strcmp(credential, "pair-secret") == 0) ? 1 : 0;
    event->tabId = malloc(20);
    snprintf(event->tabId, 20, "tab-%d", tabId);
    event->clientId = strdup("client-1");

    printf("Publishing event: %s\n", text);
}

void api_flush(ClientContext* ctx) {
    // Simulate flushing events
    printf("Flushing events...\n");
}

int main() {
    ClientContext* c = client();

    api_start(c, 1, "doc-a");
    api_start(c, 2, "doc-b");
    api_publish(c, 1, "chat", "first", "pair-secret", "chat", "doc-a");
    api_start(c, 1, "doc-c");
    api_publish(c, 1, "chat", "late", "late", "chat", "doc-a");
    api_publish(c, 1, "chat", "current", "current", "chat", "doc-c");

    // Simulate event loop with delays
    for (int i = 0; i < 30; i++) {
        // In a real implementation, this would be replaced with actual async handling
        api_flush(c);
    }

    // Assertions
    assert(c->rows_map.count == 0);

    int chat_count = 0;
    ReceivedEvent* chats[3];
    for (int i = 0; i < c->received.count; i++) {
        if (strcmp(c->received.events[i].pipeline, "chat") == 0 && strcmp(c->received.events[i].availability, "available") == 0) {
            chats[chat_count++] = &c->received.events[i];
        }
    }

    assert(chat_count == 3);
    assert(strcmp(chats[0]->documentId, "doc-a") == 0);
    assert(strcmp(chats[1]->documentId, "doc-a") == 0);
    assert(strcmp(chats[2]->documentId, "doc-c") == 0);
    assert(strcmp(chats[0]->raw, "[credential removed]") == 0);
    assert(chats[0]->credentialsRedacted == 1);

    ReceivedEvent* b = NULL;
    for (int i = 0; i < c->received.count; i++) {
        if (strcmp(c->received.events[i].documentId, "doc-b") == 0) {
            b = &c->received.events[i];
            break;
        }
    }
    assert(b != NULL);
    assert(strcmp(chats[0]->tabId, b->tabId) != 0);
    assert(strcmp(chats[0]->clientId, b->clientId) == 0);

    // Check unique event IDs
    int unique_ids = 1;
    for (int i = 0; i < c->received.count; i++) {
        for (int j = i + 1; j < c->received.count; j++) {
            if (strcmp(c->received.events[i].eventId, c->received.events[j].eventId) == 0) {
                unique_ids = 0;
                break;
            }
        }
        if (!unique_ids) break;
    }
    assert(unique_ids);

    printf("All assertions passed!\n");

    // Cleanup
    free(c->local.items[0].value);
    free(c->local.items[0].key);
    free(c->local.items);
    free(c->rows_map.rows);
    for (int i = 0; i < c->received.count; i++) {
        free(c->received.events[i].eventId);
        free(c->received.events[i].pipeline);
        free(c->received.events[i].availability);
        free(c->received.events[i].documentId);
        free(c->received.events[i].raw);
        free(c->received.events[i].tabId);
        free(c->received.events[i].clientId);
    }
    free(c->received.events);
    free(c);

    return 0;
}
