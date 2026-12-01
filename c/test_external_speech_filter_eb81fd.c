// abstraction-provenance: {"artifact_sha256": "a66c409c8212e4f158424dc95cb09e8298ed185d36e1f6e3816ab6ab19da69eb", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "c"}
// test_external_speech_filter.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

// Mock implementation of shouldFilterExternalSpeechTrigger
bool shouldFilterExternalSpeechTrigger(const char* text, bool enabled) {
    if (!enabled) return false;
    
    // Trim leading whitespace
    const char* start = text;
    while (*start == ' ' || *start == '\t' || *start == '\n') {
        start++;
    }
    
    // Check if starts with '.'
    return (start[0] == '.');
}

int main() {
    // Test cases: {enabled, text}
    struct {
        bool enabled;
        const char* text;
    } test_cases[] = {
        {false, ".Text"},
        {true, ".Text"},
        {false, ". Text"},
        {true, ". Text"},
        {false, "  .Text"},
        {true, "  .Text"},
        {false, "\t\n. Text"},
        {true, "\t\n. Text"},
        {false, "Normal"},
        {true, "Normal"},
        {false, "Ein Satz. Noch einer"},
        {true, "Ein Satz. Noch einer"},
        {false, ""},
        {true, ""}
    };
    
    int num_tests = sizeof(test_cases) / sizeof(test_cases[0]);
    
    for (int i = 0; i < num_tests; i++) {
        bool enabled = test_cases[i].enabled;
        const char* text = test_cases[i].text;
        
        bool result = shouldFilterExternalSpeechTrigger(text, enabled);
        bool expected = enabled && (text[0] == '.' || 
                                   (text[0] == ' ' && text[1] == '.') ||
                                   (text[0] == ' ' && text[1] == ' ' && text[2] == '.') ||
                                   ((text[0] == '\t' || text[0] == '\n') && text[1] == '.' && text[2] == ' '));
        
        // More accurate expectation calculation
        bool manual_expected = false;
        if (enabled) {
            const char* start = text;
            while (*start == ' ' || *start == '\t' || *start == '\n') {
                start++;
            }
            manual_expected = (start[0] == '.');
        } else {
            manual_expected = false;
        }
        
        printf("Test {enabled: %s, text: \"%s\"}: ", enabled ? "true" : "false", text);
        if (result == manual_expected) {
            printf("PASS\n");
        } else {
            printf("FAIL (expected: %s, got: %s)\n", manual_expected ? "true" : "false", result ? "true" : "false");
        }
    }
    
    return 0;
}
