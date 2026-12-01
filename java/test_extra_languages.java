// abstraction-provenance: {"artifact_sha256": "1b7218d9e2fd549837ed3b8b8a41cdb2e4f711f4c46f4a22c98ce79a6077cc17", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "java"}
// test_extra_languages.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;
import org.mockito.MockedStatic;
import org.mockito.Mockito;

import java.util.Map;
import java.util.stream.Stream;
import java.io.IOException;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;

class ExtraLanguageTests {

    private static final Map<String, String[]> CASES = Map.of(
        "java", new String[]{"class A {\n int x;\n void f() {\n x = 1;\n }\n}", "class A {\n int x;\n void f( {\n x = 1;\n }\n}"},
        "c", new String[]{"int main(void) {\n int x = 1;\n x++;\n return x;\n}", "int main(void) {\n int x = ;\n x++;\n return x;\n}"},
        "cpp", new String[]{"int main() {\n int x = 1;\n x++;\n return x;\n}", "int main() {\n int x = ;\n x++;\n return x;\n}"},
        "php", new String[]{"<?php\n$x = 1;\n$x++;\necho $x;\n?>", "<?php\n$x = ;\n$x++;\necho $x;\n?>"},
        "fsharp", new String[]{"let x = 1\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1", "let x =\nlet y = 2\nlet z = x + y\nprintfn \"%d\" z\nlet t = z + 1"},
        "css", new String[]{"a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n}", "a {\n color: red;\n background: white;\n margin: 1px;\n padding: 2px;\n"}
    );

    static Stream<Object[]> provideLanguageCases() {
        return CASES.entrySet().stream()
            .map(entry -> new Object[]{entry.getKey(), entry.getValue()[0], entry.getValue()[1]});
    }

    @ParameterizedTest
    @MethodSource("provideLanguageCases")
    void testValidAndInvalidParserResults(String language, String valid, String invalid) {
        assertTrue(ABSTRACTIONS_MANAGER.erzeugnis_pruefen(valid, language)[0]);
        assertFalse(ABSTRACTIONS_MANAGER.erzeugnis_pruefen(invalid, language)[0]);
    }

    @Test
    void testCssTargetRequiresHtmlWithStyle() {
        assertTrue(ABSTRACTIONS_MANAGER.zielsprachen_fuer("html", "<style>a {color:red}</style>").contains("css"));
        assertFalse(ABSTRACTIONS_MANAGER.zielsprachen_fuer("html", "<div>without style</div>").contains("css"));
        assertFalse(ABSTRACTIONS_MANAGER.zielsprachen_fuer("python", "print(1)").contains("css"));
    }

    @Test
    void testMissingValidatorIsNotAccepted() throws IOException, InterruptedException {
        try (MockedStatic<ABSTRACTIONS_MANAGER.Subprocess> mockedSubprocess = Mockito.mockStatic(ABSTRACTIONS_MANAGER.Subprocess.class)) {
            mockedSubprocess.when(() -> ABSTRACTIONS_MANAGER.Subprocess.run(anyString(), any(String[].class)))
                .thenThrow(new IOException("validator unavailable"));
            
            assertFalse(ABSTRACTIONS_MANAGER.erzeugnis_pruefen(CASES.get("java")[0], "java")[0]);
        }
    }
}
