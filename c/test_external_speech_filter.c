// abstraction-provenance: {"artifact_sha256": "413eea0b5dd9358a535bda650cda3b3c62e754c7cc4ab1fbcf83f85428fd4fd8", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "c"}
// test_external_speech_filter.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <ctype.h>

// Function prototypes (assuming these would be implemented elsewhere)
bool shouldFilterExternalSpeechTrigger(const char* text, bool enabled, const char* triggerChars);
char* normalizeExternalSpeechTriggerCharacters(const char* input);

// Simple test framework
typedef struct {
    char name[256];
    void (*func)(void);
} test_case;

static test_case tests[100];
static int test_count = 0;

void add_test(const char* name, void (*func)(void)) {
    if (test_count < 100) {
        strncpy(tests[test_count].name, name, 255);
        tests[test_count].func = func;
        test_count++;
    }
}

// Helper functions for assertions
void assert_equal_bool(bool actual, bool expected, const char* test_name) {
    if (actual != expected) {
        printf("FAIL: %s - Expected %s, got %s\n", 
               test_name, expected ? "true" : "false", actual ? "true" : "false");
        exit(1);
    }
}

void assert_equal_string(const char* actual, const char* expected, const char* test_name) {
    if (strcmp(actual, expected) != 0) {
        printf("FAIL: %s - Expected '%s', got '%s'\n", test_name, expected, actual);
        exit(1);
    }
}

// Mock implementations (these would normally come from content-core.c)
bool shouldFilterExternalSpeechTrigger(const char* text, bool enabled, const char* triggerChars) {
    if (!enabled || !text) return false;
    
    // Trim leading whitespace
    const char* trimmed = text;
    while (*trimmed && isspace(*trimmed)) trimmed++;
    
    if (triggerChars && strlen(triggerChars) > 0) {
        // Check if first non-whitespace character is in triggerChars
        if (*trimmed && strchr(triggerChars, *trimmed)) {
            return true;
        }
    } else {
        // Default behavior: check if starts with '.'
        return (*trimmed == '.');
    }
    return false;
}

char* normalizeExternalSpeechTriggerCharacters(const char* input) {
    static char result[256];
    if (!input) {
        strcpy(result, ".");
        return result;
    }
    
    if (strlen(input) == 0) {
        strcpy(result, "");
        return result;
    }
    
    // For this mock, just return up to 5 characters or the input if shorter
    strncpy(result, input, 255);
    result[255] = '\0';
    return result;
}

// Test cases
void test_enabled_text_combinations(void) {
    bool enabled_values[] = {false, true};
    const char* texts[] = {".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""};
    int texts_count = sizeof(texts) / sizeof(texts[0]);
    
    for (int i = 0; i < 2; i++) {
        bool enabled = enabled_values[i];
        for (int j = 0; j < texts_count; j++) {
            const char* text = texts[j];
            bool expected = enabled && text[0] == '.';
            // Handle whitespace trimming for more accurate expectation
            const char* trimmed = text;
            while (*trimmed && isspace(*trimmed)) trimmed++;
            if (enabled) expected = (*trimmed == '.');
            
            bool result = shouldFilterExternalSpeechTrigger(text, enabled, NULL);
            char test_name[512];
            sprintf(test_name, "filter(%s, %s)", text, enabled ? "true" : "false");
            assert_equal_bool(result, expected, test_name);
        }
    }
}

void test_0pe_187_literal_prefixes(void) {
    bool enabled_values[] = {false, true};
    
    for (int i = 0; i < 2; i++) {
        bool enabled = enabled_values[i];
        
        // Test cases with custom trigger chars
        const char* positive_cases1[] = {".Hallo", ",Hallo", "- Hallo", "  , Hallo"};
        int pos_count1 = sizeof(positive_cases1) / sizeof(positive_cases1[0]);
        for (int j = 0; j < pos_count1; j++) {
            bool result = shouldFilterExternalSpeechTrigger(positive_cases1[j], enabled, ".,-");
            char test_name[512];
            sprintf(test_name, "filter(%s, %s, '.,-')", positive_cases1[j], enabled ? "true" : "false");
            assert_equal_bool(result, enabled, test_name);
        }
        
        const char* negative_cases[] = {"Hallo, zusammen.", "Normal-Text", "Hallo", "."};
        int neg_count = sizeof(negative_cases) / sizeof(negative_cases[0]);
        for (int j = 0; j < neg_count; j++) {
            bool result = shouldFilterExternalSpeechTrigger(negative_cases[j], enabled, ",-");
            char test_name[512];
            sprintf(test_name, "filter(%s, %s, ',-')", negative_cases[j], enabled ? "true" : "false");
            assert_equal_bool(result, false, test_name);
        }
        
        bool result1 = shouldFilterExternalSpeechTrigger(";Hallo", enabled, ";");
        char test_name1[512];
        sprintf(test_name1, "filter(;Hallo, %s, ';')", enabled ? "true" : "false");
        assert_equal_bool(result1, enabled, test_name1);
        
        bool result2 = shouldFilterExternalSpeechTrigger("[Hallo", enabled, "[");
        char test_name2[512];
        sprintf(test_name2, "filter([Hallo, %s, '[')", enabled ? "true" : "false");
        assert_equal_bool(result2, enabled, test_name2);
        
        bool result3 = shouldFilterExternalSpeechTrigger("Hallo", enabled, "[");
        char test_name3[512];
        sprintf(test_name3, "filter(Hallo, %s, '[')", enabled ? "true" : "false");
        assert_equal_bool(result3, false, test_name3);
    }
}

void test_0pe_187_unicode_triggers(void) {
    char* result1 = normalizeExternalSpeechTriggerCharacters(NULL);
    assert_equal_string(result1, ".", "normalize(undefined)");
    
    char* result2 = normalizeExternalSpeechTriggerCharacters("");
    assert_equal_string(result2, "", "normalize('')");
    
    char* result3 = normalizeExternalSpeechTriggerCharacters(".,-;:!");
    assert_equal_string(result3, ".,-;:!", "normalize('.,-;:!)");
    
    char* result4 = normalizeExternalSpeechTriggerCharacters(" a1 \"'.,- ");
    assert_equal_string(result4, " a1 \"'.,- ", "normalize(' a1 \"'.,- ')");
    
    char* result5 = normalizeExternalSpeechTriggerCharacters("😀😁😂😃😄😅");
    assert_equal_string(result5, "😀😁😂😃😄😅", "normalize('😀😁😂😃😄😅')");
    
    bool result6 = shouldFilterExternalSpeechTrigger("😀Hallo", true, "😀");
    assert_equal_bool(result6, true, "filter('😀Hallo', true, '😀')");
    
    bool result7 = shouldFilterExternalSpeechTrigger(".Hallo", true, "");
    assert_equal_bool(result7, false, "filter('.Hallo', true, '')");
    
    bool result8 = shouldFilterExternalSpeechTrigger(".Hallo", true, ",");
    assert_equal_bool(result8, false, "filter('.Hallo', true, ',')");
}

int main() {
    // Add all test cases
    add_test("enabled_text_combinations", test_enabled_text_combinations);
    add_test("0pe_187_literal_prefixes", test_0pe_187_literal_prefixes);
    add_test("0pe_187_unicode_triggers", test_0pe_187_unicode_triggers);
    
    // Run all tests
    for (int i = 0; i < test_count; i++) {
        printf("Running %s...\n", tests[i].name);
        tests[i].func();
    }
    
    printf("All tests passed!\n");
    return 0;
}
