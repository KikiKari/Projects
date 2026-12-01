// abstraction-provenance: {"artifact_sha256": "4817f10d851c449539306d88ef34cb62428bf5b6cafacfd2e34b455667a5745b", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "java"}
// test_external_speech_filter.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.Arguments;
import org.junit.jupiter.params.provider.MethodSource;
import java.util.stream.Stream;
import static org.junit.jupiter.api.Assertions.assertEquals;

public class TestExternalSpeechFilter {

    public static boolean shouldFilterExternalSpeechTrigger(String text, boolean enabled) {
        return enabled && text.trim().startsWith(".");
    }

    static Stream<Arguments> testData() {
        String[] texts = {".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""};
        Boolean[] enabledValues = {false, true};
        
        return Stream.of(enabledValues)
            .flatMap(enabled -> 
                Stream.of(texts).map(text -> Arguments.of(enabled, text))
            );
    }

    @ParameterizedTest(name = "{0},{1}")
    @MethodSource("testData")
    void testFilter(Boolean enabled, String text) {
        assertEquals(shouldFilterExternalSpeechTrigger(text, enabled), 
                     enabled && text.trim().startsWith("."));
    }
}
