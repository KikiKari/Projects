// abstraction-provenance: {"artifact_sha256": "bd2214c6e3f6191cbf35733cc83bece4a0a7819d22ff340f7b9f57f673e08799", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "c"}
// test_background_runtime.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef struct {
    char* phase;
    int attempt;
    int64_t nextAttemptAtMs;
    int64_t startedAtMs;
    char* reason;
    char* documentId;
} EmbedSession;

typedef struct {
    char* status;
    char* documentId;
    int64_t documentStartedAtMs;
} EmbedObservation;

typedef struct {
    EmbedSession session;
    char* action;
} AdvanceResult;

EmbedSession newEmbedSession(const char* test, const char* creator, int64_t startedAtMs) {
    EmbedSession session = {
        .phase = "loading",
        .attempt = 1,
        .nextAttemptAtMs = 0,
        .startedAtMs = startedAtMs,
        .reason = NULL,
        .documentId = NULL
    };
    return session;
}

AdvanceResult advanceEmbedSession(EmbedSession session, EmbedObservation observation, int64_t now) {
    AdvanceResult result = { .session = session, .action = "none" };
    return result;
}

char* classifyEmbedObservation(void* observation) {
    return "server-error";
}

char* mediaRecoveryReason(void* video, void* options) {
    return "";
}

int main() {
    EmbedSession state = newEmbedSession("test", "creator", 1000);
    EmbedObservation obs = { .status = "server-error", .documentId = "a", .documentStartedAtMs = 1000 };
    AdvanceResult result = advanceEmbedSession(state, obs, 2000);
    assert(strcmp(result.action, "none") == 0);
    assert(result.session.nextAttemptAtMs == 4000);

    result = advanceEmbedSession(result.session, obs, 3999);
    assert(strcmp(result.action, "none") == 0);

    result = advanceEmbedSession(result.session, obs, 4000);
    assert(strcmp(result.action, "reload") == 0);
    assert(result.session.attempt == 2);

    obs.status = "playing";
    result = advanceEmbedSession(result.session, obs, 5000);
    assert(strcmp(result.action, "none") == 0);
    assert(strcmp(result.session.phase, "loading") == 0);

    obs.status = "unavailable";
    obs.documentId = "b";
    obs.documentStartedAtMs = 4500;
    result = advanceEmbedSession(result.session, obs, 6000);
    assert(result.session.nextAttemptAtMs == 10000);

    result = advanceEmbedSession(result.session, obs, 10000);
    assert(strcmp(result.action, "reload") == 0);

    obs.status = "server-error";
    obs.documentId = "c";
    obs.documentStartedAtMs = 10500;
    result = advanceEmbedSession(result.session, obs, 11000);
    assert(strcmp(result.session.phase, "failed") == 0);
    assert(result.session.attempt == 3);

    result = advanceEmbedSession(result.session, obs, 100000);
    assert(strcmp(result.action, "none") == 0);

    EmbedSession initial = newEmbedSession("test", "creator", 1000);
    obs.status = "server-error";
    EmbedObservation observations[] = {
        { .status = "server-error", .documentId = "a", .documentStartedAtMs = 1000 },
        { .status = "playing", .documentId = "a", .documentStartedAtMs = 1000 },
        { .status = "login-required", .documentId = "a", .documentStartedAtMs = 1000 },
        { .status = "ended", .documentId = "a", .documentStartedAtMs = 1000 },
        { .status = "awaiting-gesture", .documentId = "a", .documentStartedAtMs = 1000 }
    };
    result = advanceEmbedSession(initial, observations[0], 2000);
    EmbedSession waiting = result.session;
    result = advanceEmbedSession(waiting, observations[1], 3000);
    assert(strcmp(result.session.phase, "playing") == 0);
    assert(result.session.nextAttemptAtMs == 0);

    for (int i = 2; i < 5; i++) {
        result = advanceEmbedSession(waiting, observations[i], 6000);
        assert(strcmp(result.action, "none") == 0);
        assert(result.session.nextAttemptAtMs == 0);
    }

    initial.phase = "cancelled";
    result = advanceEmbedSession(initial, observations[0], 100000);
    assert(strcmp(result.action, "none") == 0);

    assert(strcmp(classifyEmbedObservation(&(struct { char* text; }){ "Server error" }), "server-error") == 0);
    assert(strcmp(classifyEmbedObservation(&(struct { char* text; }){ "LIVE is unavailable" }), "unavailable") == 0);
    assert(strcmp(classifyEmbedObservation(&(struct { char* text; }){ "Melde dich an für das vollständige Erlebnis" }), "login-required") == 0);
    assert(strcmp(classifyEmbedObservation(&(struct { bool playing; int readyState; }){ true, 4 }), "playing") == 0);
    assert(strcmp(classifyEmbedObservation(&(struct { bool paused; int readyState; }){ true, 4 }), "awaiting-gesture") == 0);

    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ true, 4, NULL, false }, &(struct { bool userPaused; }){ true }), "") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ true, 4, NULL, false }, NULL), "video-paused") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ false, 4, NULL, false }, NULL), "") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ true, 4, (void*)1, false }, NULL), "video-error") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ true, 4, NULL, true }, NULL), "video-ended") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ false, 1, NULL, false }, NULL), "video-not-ready") == 0);
    assert(strcmp(mediaRecoveryReason(&(struct { bool paused; int readyState; void* error; bool ended; }){ true, 4, NULL, false }, &(struct { bool graceElapsed; }){ false }), "") == 0);
    assert(strcmp(mediaRecoveryReason(NULL, NULL), "") == 0);

    return 0;
}
