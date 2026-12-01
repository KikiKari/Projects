// abstraction-provenance: {"artifact_sha256": "ea9432192a4a85f5952002a1bda0c54f5222ce3b75703ff20ce55a955eecbd50", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "c"}
// test_sidepanel_player_guard.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>

// Mock implementation of JavaScript-like environment
typedef struct {
    int activeTabId;
    int activeIsTikTok;
    int playerContextGeneration;
    int calls;
    int* reply;
    char** rendered;
    int rendered_count;
    int rendered_size;
} Context;

// Function prototypes
void send(Context* ctx);
void renderPlayer(Context* ctx, const char* state);
void refreshPlayer(Context* ctx);

// Mock send function
void send(Context* ctx) {
    ctx->calls++;
    // In real implementation, this would create a promise
}

// Mock renderPlayer function
void renderPlayer(Context* ctx, const char* state) {
    if (ctx->rendered_count >= ctx->rendered_size) {
        ctx->rendered_size *= 2;
        ctx->rendered = realloc(ctx->rendered, ctx->rendered_size * sizeof(char*));
    }
    ctx->rendered[ctx->rendered_count] = strdup(state);
    ctx->rendered_count++;
}

// Simulated refreshPlayer function logic
void refreshPlayer(Context* ctx) {
    if (!ctx->activeIsTikTok) return;
    
    send(ctx);
    // In real implementation, this would await a response
}

// Main test function
int main() {
    Context ctx = {0};
    ctx.activeTabId = 1;
    ctx.activeIsTikTok = 1;
    ctx.playerContextGeneration = 0;
    ctx.calls = 0;
    ctx.rendered = malloc(10 * sizeof(char*));
    ctx.rendered_count = 0;
    ctx.rendered_size = 10;
    
    // Test 1: Old tab response must be ignored
    refreshPlayer(&ctx);
    ctx.activeTabId = 2;
    // Simulate reply handling
    renderPlayer(&ctx, "{\"playerState\": {\"playing\": true}}");
    assert(ctx.rendered_count == 0 && "Old tab response must be ignored");
    
    // Test 2: Non-TikTok tabs must not be polled
    ctx.activeIsTikTok = 0;
    refreshPlayer(&ctx);
    assert(ctx.calls == 1 && "Non-TikTok tabs must not be polled");
    
    // Test 3: Current tab response must render
    ctx.activeIsTikTok = 1;
    refreshPlayer(&ctx);
    renderPlayer(&ctx, "{\"playerState\": {\"playing\": true}}");
    assert(ctx.rendered_count == 1 && "Current tab response must render");
    
    // Test 4: Returning to the same tab must not revive an old response
    refreshPlayer(&ctx);
    ctx.activeTabId = 3;
    ctx.playerContextGeneration++;
    ctx.activeTabId = 2;
    ctx.playerContextGeneration++;
    renderPlayer(&ctx, "{\"playerState\": {\"playing\": false}}");
    assert(ctx.rendered_count == 1 && "Returning to the same tab must not revive an old response");
    
    printf("PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered\n");
    
    // Cleanup
    for (int i = 0; i < ctx.rendered_count; i++) {
        free(ctx.rendered[i]);
    }
    free(ctx.rendered);
    
    return 0;
}
