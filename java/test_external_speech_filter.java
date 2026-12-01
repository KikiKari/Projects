// abstraction-provenance: {"artifact_sha256": "99e8ecfc44c82f50d12f500a569691d8a0bd1dadba677ab27600e27cd999f380", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "java"}
// test_external_speech_filter.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import static org.junit.jupiter.api.Assertions.*;

public class TestExternalSpeechFilter {

    // Mock implementation of the required functions from content-core.js
    private static boolean shouldFilterExternalSpeechTrigger(String text, boolean enabled) {
        return shouldFilterExternalSpeechTrigger(text, enabled, ".");
    }
    
    private static boolean shouldFilterExternalSpeechTrigger(String text, boolean enabled, String prefixes) {
        if (!enabled) return false;
        String trimmed = text.trim();
        if (trimmed.isEmpty()) return false;
        return prefixes.indexOf(trimmed.charAt(0)) != -1;
    }
    
    private static String normalizeExternalSpeechTriggerCharacters(String input) {
        if (input == null) return ".";
        StringBuilder result = new StringBuilder();
        for (int i = 0; i < input.length() && result.length() < 5; i++) {
            char c = input.charAt(i);
            if (c != ' ' && c != '"' && c != '\'') {
                result.append(c);
            }
        }
        return result.toString();
    }

    @ParameterizedTest
    @ValueSource(strings = {".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""})
    void testFilter(String text) {
        boolean expected = !text.trim().isEmpty() && text.trim().charAt(0) == '.';
        assertEquals(expected, shouldFilterExternalSpeechTrigger(text, true));
        assertFalse(shouldFilterExternalSpeechTrigger(text, false));
    }

    @Test
    void testIndividualLiteralPrefixes() {
        String[] prefixes = {".", ",", "-"};
        String[] positiveCases = {".Hallo", ",Hallo", "- Hallo", "  , Hallo"};
        String[] negativeCases = {"Hallo, zusammen.", "Normal-Text", "Hallo", "."};

        for (String prefix : prefixes) {
            for (String text : positiveCases) {
                assertTrue(shouldFilterExternalSpeechTrigger(text, true, ".-,"));
            }
        }

        for (String text : negativeCases) {
            assertFalse(shouldFilterExternalSpeechTrigger(text, true, ",-"));
        }

        assertTrue(shouldFilterExternalSpeechTrigger(";Hallo", true, ";"));
        assertTrue(shouldFilterExternalSpeechTrigger("[Hallo", true, "["));
        assertFalse(shouldFilterExternalSpeechTrigger("Hallo", true, "["));
        
        // Test with disabled flag
        for (String text : positiveCases) {
            assertFalse(shouldFilterExternalSpeechTrigger(text, false, ".-,"));
        }
    }

    @Test
    void testUnicodeAndNormalization() {
        assertEquals(".", normalizeExternalSpeechTriggerCharacters(null));
        assertEquals("", normalizeExternalSpeechTriggerCharacters(""));
        assertEquals(".,-;:", normalizeExternalSpeechTriggerCharacters(".,-;:!"));
        assertEquals(".,-", normalizeExternalSpeechTriggerCharacters(" a1 \"'.,- "));
        assertEquals("😀😁😂😃😄", normalizeExternalSpeechTriggerCharacters("😀😁😂😃😄😅"));
        assertTrue(shouldFilterExternalSpeechTrigger("😀Hallo", true, "😀"));
        assertFalse(shouldFilterExternalSpeechTrigger(".Hallo", true, ""));
        assertFalse(shouldFilterExternalSpeechTrigger(".Hallo", true, ","));
    }
}
