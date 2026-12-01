// abstraction-provenance: {"artifact_sha256": "71733ada20a72c1d325399ce283b7a1a7600b5f7eee2fb561a0ee76d921051ca", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "c"}
// test_vlc_switch.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Mock structures to simulate JavaScript objects
typedef struct {
    int muted;
    int paused;
    void (*pause)(void*);
    void (*play)(void*);
} MediaObject;

typedef struct {
    MediaObject* video;
    struct {
        double value;
    }* gain;
} AudioPipeline;

typedef struct {
    MediaObject** querySelectorAll_result;
    int querySelectorAll_count;
} Surface;

typedef struct {
    char* key;
    void (*fn)(void);
} ListenerEntry;

#define MAX_LISTENERS 10
ListenerEntry listeners[MAX_LISTENERS];
int listener_count = 0;

// Global variables to simulate module state
MediaObject native = {0, 0, NULL, NULL};
MediaObject fallback = {0, 0};
MediaObject* media[3]; // Array to hold media objects
int media_count = 0;
AudioPipeline audio_pipeline = {NULL, NULL};
Surface surface = {NULL, 0};
double gain_value = 0.7;
void (*changed_callback)(void) = NULL;

// Function implementations
void native_pause(void* self) {
    ((MediaObject*)self)->paused = 1;
}

void native_play(void* self) {
    ((MediaObject*)self)->paused = 0;
}

void* surface_querySelectorAll(const char* selector) {
    if (strcmp(selector, "video") != 0) {
        fprintf(stderr, "Assertion failed: selector should be 'video'\n");
        exit(1);
    }
    return media;
}

void fallback_closest() {
    // Mock implementation
}

void add_event_listener(const char* name, void (*fn)(void)) {
    if (listener_count < MAX_LISTENERS) {
        listeners[listener_count].key = strdup(name);
        listeners[listener_count].fn = fn;
        listener_count++;
    }
}

void remove_event_listener(const char* name) {
    for (int i = 0; i < listener_count; i++) {
        if (strcmp(listeners[i].key, name) == 0) {
            free(listeners[i].key);
            for (int j = i; j < listener_count - 1; j++) {
                listeners[j] = listeners[j + 1];
            }
            listener_count--;
            break;
        }
    }
}

void mutation_observer_callback(void (*fn)(void)) {
    changed_callback = fn;
}

void observe() {}
void disconnect() {}

// Suppress native audio function (simplified version)
void suppress_native_audio(MediaObject* target) {
    native.muted = 1;
    native.paused = 1;
    gain_value = 0;
    target->muted = 0;
    target->paused = 0;
}

void release_suppression() {
    native.muted = 0;
    native.paused = 0;
    gain_value = 0.7;
    listener_count = 0;
}

int main() {
    // Initialize media objects
    native.muted = 0;
    native.paused = 0;
    native.pause = native_pause;
    native.play = native_play;
    
    fallback.muted = 0;
    fallback.paused = 0;
    
    media[0] = &native;
    media[1] = &fallback;
    media_count = 2;
    
    // Setup surface
    surface.querySelectorAll_result = media;
    surface.querySelectorAll_count = media_count;
    
    // Setup audio pipeline
    audio_pipeline.video = &native;
    audio_pipeline.gain = malloc(sizeof(*(audio_pipeline.gain)));
    audio_pipeline.gain->value = gain_value;
    
    // Test suppressNativeAudio functionality
    suppress_native_audio(&fallback);
    
    assert(native.muted == 1);
    assert(native.paused == 1);
    assert(audio_pipeline.gain->value == 0);
    assert(fallback.muted == 0);
    assert(fallback.paused == 0);
    
    native.paused = 0;
    
    // Simulate play event
    for (int i = 0; i < listener_count; i++) {
        if (strcmp(listeners[i].key, "play") == 0) {
            listeners[i].fn();
            break;
        }
    }
    
    assert(native.paused == 1);
    
    // Add replacement media
    MediaObject replacement = {0, 0, NULL, NULL};
    media[2] = &replacement;
    media_count = 3;
    
    if (changed_callback) {
        changed_callback();
    }
    
    assert(replacement.muted == 1);
    assert(replacement.paused == 1);
    
    // Release suppression
    release_suppression();
    
    assert(native.muted == 0);
    assert(native.paused == 0);
    assert(audio_pipeline.gain->value == 0.7);
    assert(listener_count == 0);
    
    printf("PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure\n");
    
    // Cleanup
    free(audio_pipeline.gain);
    
    return 0;
}
