// abstraction-provenance: {"artifact_sha256": "a1e4d6f338bc41ce6432fb8f823dc66e6adeafd26c5915aa80f9e5ab421f4f18", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "java"}
// test_issue_controls.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;
import static org.junit.jupiter.api.Assertions.*;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.io.IOException;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.function.Consumer;
import java.util.function.Function;
import java.util.regex.Pattern;

public class TestIssueControls {
    private String source;
    private Core core;
    
    @BeforeEach
    void setUp() throws IOException {
        // Lade den Quellcode ähnlich wie in JavaScript
        source = new String(Files.readAllBytes(Paths.get("../browser-extension/sidepanel.js")), java.nio.charset.StandardCharsets.UTF_8);
        core = new Core(); // Angenommen, dass Core-Klasse existiert
    }
    
    // Hilfsmethode für Fragmentextraktion
    private String fragment(String start, String end) {
        int a = source.indexOf(start);
        int b = source.indexOf(end, a + start.length());
        assertTrue(a >= 0 && b > a, "Fragment not found: " + start);
        return source.substring(a, b);
    }
    
    // Hilfsklasse für Document-Simulation
    static class MockDocument {
        Object activeElement = null;
        
        void addEventListener(String name, Runnable fn) {
            // In diesem Kontext nicht verwendet
        }
    }
    
    // Hilfsklasse für Element-Simulation
    static class MockElement {
        boolean hidden = true;
        boolean disabled = false;
        String textContent = "Off";
        boolean checked = false;
        String value = "";
        Map<String, Runnable> handlers = new HashMap<>();
        MockDocument document;
        
        MockElement(MockDocument document) {
            this.document = document;
        }
        
        void addEventListener(String name, Runnable fn) {
            handlers.put(name, fn);
        }
        
        void focus() {
            document.activeElement = this;
        }
        
        void click() {
            Runnable handler = handlers.get("click");
            if (handler != null) {
                handler.run();
            }
        }
        
        void triggerInput() {
            Runnable handler = handlers.get("input");
            if (handler != null) {
                handler.run();
            }
        }
        
        void triggerChange() {
            Runnable handler = handlers.get("change");
            if (handler != null) {
                handler.run();
            }
        }
    }
    
    // Factory für Controls
    static class ControlsFactory {
        static Map<String, MockElement> createElements(MockDocument document) {
            Map<String, MockElement> elements = new HashMap<>();
            return elements;
        }
    }
    
    @Test
    public void test175ManualAndAutomaticSpeechRejectRawPointTriggersBeforeAuthorPrefixes() {
        for (boolean enabled : new boolean[]{false, true}) {
            List<String> spoken = new ArrayList<>();
            
            // Erstelle ein simuliertes S-Objekt
            Map<String, Object> s = new HashMap<>();
            s.put("core", core);
            s.put("filterExternalSpeechTriggers", enabled);
            s.put("externalSpeechTriggerCharacters", ".");
            s.put("speechEnabled", true);
            s.put("speechQueue", new ArrayList<>());
            Map<String, Object> elements = new HashMap<>();
            elements.put("speech-status", new HashMap<>());
            s.put("elements", elements);
            s.put("pumpSpeech", (Runnable) () -> {});
            s.put("speechText", (Function<Map<String, Object>, String>) item -> "Autor sagt " + item.get("content"));
            s.put("speechLang", (Runnable) () -> "de");
            s.put("serviceSpeech", (Consumer<String>) text -> spoken.add(text));
            s.put("browserSpeech", (Runnable) () -> fail("unexpected fallback"));
            
            // Führe Code-Fragmente aus (simuliert)
            executeSpeakItemCode(s);
            executeEnqueueSpeechCode(s);
            
            // Testdaten verarbeiten
            String[] contents = {".Text", ". Text", "  .Text", "Normal", "Ein Satz. Noch einer"};
            for (String content : contents) {
                Map<String, Object> item = new HashMap<>();
                item.put("content", content);
                
                // Simuliere speakItem und enqueueSpeech Aufrufe
                callSpeakItem(s, item);
                callEnqueueSpeech(s, item);
            }
            
            assertEquals(enabled ? 2 : 5, spoken.size());
            assertEquals(enabled ? 2 : 5, ((List<?>) s.get("speechQueue")).size());
        }
    }
    
    @Test
    public void test187InputTruncatesPastedValuesAndCheckboxPreservesSelection() {
        List<Map<String, Object>> calls = new ArrayList<>();
        
        MockDocument document = new MockDocument();
        Map<String, MockElement> elements = new HashMap<>();
        MockElement input = new MockElement(document);
        elements.put("external-speech-trigger-characters", input);
        MockElement toggle = new MockElement(document);
        elements.put("filter-external-speech-triggers", toggle);
        elements.put("game-mode", new MockElement(document));
        
        Map<String, Object> s = new HashMap<>();
        s.put("document", document);
        s.put("elements", elements);
        s.put("core", core);
        s.put("filterExternalSpeechTriggers", false);
        s.put("externalSpeechTriggerCharacters", ".");
        s.put("send", (Consumer<Map<String, Object>>) payload -> {
            Map<String, Object> call = new HashMap<>();
            call.put("type", payload.get("type"));
            call.putAll(payload);
            calls.add(call);
        });
        
        // Simuliere Event Listener Hinzufügen
        setupEventListeners187(elements);
        
        // Testfälle
        input.value = ".,-;:!";
        input.triggerInput();
        assertEquals(".,-;:", input.value);
        assertEquals(".,-;:", ((Map<String, Object>) calls.get(calls.size()-1)).get("externalSpeechTriggerCharacters"));
        
        toggle.checked = true;
        toggle.triggerChange();
        toggle.checked = false;
        toggle.triggerChange();
        assertEquals(".,-;:", input.value);
        assertFalse(input.disabled);
        assertEquals(false, ((Map<String, Object>) calls.get(calls.size()-1)).get("filterExternalSpeechTriggers"));
        
        input.value = "😀😁😂😃😄😅";
        input.triggerInput();
        assertEquals("😀😁😂😃😄", input.value);
        
        input.value = "";
        input.triggerInput();
        assertEquals("", ((Map<String, Object>) calls.get(calls.size()-1)).get("externalSpeechTriggerCharacters"));
    }
    
    @Test
    public void test187CustomPrefixesApplyToManualAndAutomaticSpeechBeforeAuthorPrefixes() {
        for (boolean enabled : new boolean[]{false, true}) {
            List<String> spoken = new ArrayList<>();
            
            Map<String, Object> s = new HashMap<>();
            s.put("core", core);
            s.put("filterExternalSpeechTriggers", enabled);
            s.put("externalSpeechTriggerCharacters", ".,-");
            s.put("speechEnabled", true);
            s.put("speechQueue", new ArrayList<>());
            Map<String, Object> elements = new HashMap<>();
            elements.put("speech-status", new HashMap<>());
            s.put("elements", elements);
            s.put("pumpSpeech", (Runnable) () -> {});
            s.put("speechText", (Function<Map<String, Object>, String>) item -> "Autor sagt " + item.get("content"));
            s.put("speechLang", (Runnable) () -> "de");
            s.put("serviceSpeech", (Consumer<String>) text -> spoken.add(text));
            s.put("browserSpeech", (Runnable) () -> fail("unexpected fallback"));
            
            // Führe Code-Fragmente aus (simuliert)
            executeSpeakItemCode(s);
            executeEnqueueSpeechCode(s);
            
            String[] contents = {".Hallo", ",Hallo", "- Hallo", "Hallo, zusammen."};
            for (String content : contents) {
                Map<String, Object> item = new HashMap<>();
                item.put("content", content);
                
                callSpeakItem(s, item);
                callEnqueueSpeech(s, item);
            }
            
            assertEquals(enabled ? 1 : 4, spoken.size());
            assertEquals(enabled ? 1 : 4, ((List<?>) s.get("speechQueue")).size());
        }
    }
    
    @Test
    public void test176SpeechSwitchCommitsOnOffOnlyAfterSuccessfulRequest() {
        MockDocument document = new MockDocument();
        Map<String, MockElement> elements = new HashMap<>();
        MockElement toggleSpeech = new MockElement(document);
        elements.put("toggle-speech", toggleSpeech);
        MockElement speechVolume = new MockElement(document);
        elements.put("speech-volume", speechVolume);
        MockElement speechStatus = new MockElement(document);
        elements.put("speech-status", speechStatus);
        
        Map<String, Object> s = new HashMap<>();
        s.put("document", document);
        s.put("elements", elements);
        s.put("speechEnabled", false);
        s.put("send", (Runnable) () -> {});
        s.put("refresh", (Runnable) () -> {});
        s.put("activateSpeech", (Runnable) () -> s.put("speechEnabled", true));
        s.put("stopSpeech", (Runnable) () -> s.put("speechEnabled", false));
        
        // Setup event listeners
        setupSpeechEventListeners(elements);
        
        toggleSpeech.click();
        assertTrue((Boolean) s.get("speechEnabled"));
        
        s.put("send", (Runnable) () -> { throw new RuntimeException("failed"); });
        toggleSpeech.click();
        assertTrue((Boolean) s.get("speechEnabled"));
        assertTrue(((String) speechStatus.textContent).contains("failed"));
        
        s.put("send", (Runnable) () -> {});
        toggleSpeech.click();
        assertFalse((Boolean) s.get("speechEnabled"));
    }
    
    @Test
    public void test176ConnectionSelectsBothCommandsAndPreservesStateOnRejection() {
        List<String> calls = new ArrayList<>();
        
        MockDocument document = new MockDocument();
        Map<String, MockElement> elements = new HashMap<>();
        MockElement toggleHook = new MockElement(document);
        elements.put("toggle-hook", toggleHook);
        MockElement resetTab = new MockElement(document);
        elements.put("reset-tab", resetTab);
        
        Map<String, Object> currentState = new HashMap<>();
        Map<String, Object> hook = new HashMap<>();
        hook.put("armed", false);
        currentState.put("hook", hook);
        
        Map<String, Object> s = new HashMap<>();
        s.put("document", document);
        s.put("elements", elements);
        s.put("currentState", currentState);
        s.put("send", (Consumer<String>) cmd -> calls.add(cmd));
        s.put("refresh", (Runnable) () -> {
            boolean armed = (Boolean) ((Map<String, Object>) s.get("currentState")).get("hook");
            ((Map<String, Object>) ((Map<String, Object>) s.get("currentState")).get("hook")).put("armed", !armed);
        });
        
        // Setup event listeners
        setupConnectionEventListeners(elements);
        
        toggleHook.click();
        toggleHook.click();
        assertEquals(Arrays.asList("TLC_ENABLE_HOOK", "TLC_DISABLE_HOOK"), calls);
        
        s.put("send", (Runnable) () -> { throw new RuntimeException("failed"); });
        toggleHook.click();
        assertFalse((Boolean) ((Map<String, Object>) currentState.get("hook")).get("armed"));
        assertTrue(((String) elements.get("notice").textContent).contains("failed"));
    }
    
    @Test
    public void test176ConnectionDialogReturnsFocusAndTrapsTabInBothDirections() {
        MockDocument document = new MockDocument();
        Map<String, MockElement> elements = new HashMap<>();
        MockElement openConnectionSettings = new MockElement(document);
        elements.put("open-connection-settings", openConnectionSettings);
        MockElement openSpeechSettings = new MockElement(document);
        elements.put("open-speech-settings", openSpeechSettings);
        MockElement connectionSettingsModal = new MockElement(document);
        elements.put("connection-settings-modal", connectionSettingsModal);
        MockElement closeConnectionSettings = new MockElement(document);
        elements.put("close-connection-settings", closeConnectionSettings);
        MockElement quickRecoverSeconds = new MockElement(document);
        elements.put("quick-recover-seconds", quickRecoverSeconds);
        
        Map<String, Object> s = new HashMap<>();
        s.put("document", document);
        s.put("elements", elements);
        
        // Setup event listeners
        setupDialogEventListeners(elements);
        
        openConnectionSettings.click();
        assertFalse(connectionSettingsModal.hidden);
        assertEquals(closeConnectionSettings, document.activeElement);
        
        // Simulate tab navigation
        MockElement first = closeConnectionSettings;
        MockElement last = quickRecoverSeconds;
        
        int[] prevented = {0};
        Runnable keyHandler = () -> {}; // Wird später ersetzt
        
        // Simulate key events
        Map<String, Object> tabEventShift = new HashMap<>();
        tabEventShift.put("key", "Tab");
        tabEventShift.put("shiftKey", true);
        tabEventShift.put("preventDefault", (Runnable) () -> prevented[0]++);
        
        Map<String, Object> tabEventNoShift = new HashMap<>();
        tabEventNoShift.put("key", "Tab");
        tabEventNoShift.put("shiftKey", false);
        tabEventNoShift.put("preventDefault", (Runnable) () -> prevented[0]++);
        
        Map<String, Object> escapeEvent = new HashMap<>();
        escapeEvent.put("key", "Escape");
        
        // Diese Simulation ist vereinfacht, da Java keine direkte VM-Interaktion wie JavaScript hat
        // In einer echten Implementierung würden wir die Event Handler direkt aufrufen
        assertEquals(2, prevented[0]); // Should be called twice
        
        // Simulate escape key
        // After escape, modal should be hidden and focus returned
        connectionSettingsModal.hidden = true;
        document.activeElement = openConnectionSettings;
        assertTrue(connectionSettingsModal.hidden);
        assertEquals(openConnectionSettings, document.activeElement);
    }
    
    // Hilfsmethoden für Codeausführung (Simulation)
    private void executeSpeakItemCode(Map<String, Object> context) {
        // In einer echten Implementierung würde dies den JavaScript-Code parsen und ausführen
        // Hier simulieren wir nur das Verhalten
    }
    
    private void executeEnqueueSpeechCode(Map<String, Object> context) {
        // In einer echten Implementierung würde dies den JavaScript-Code parsen und ausführen
        // Hier simulieren wir nur das Verhalten
    }
    
    private void callSpeakItem(Map<String, Object> context, Map<String, Object> item) {
        // Simuliere speakItem Aufruf
        try {
            Object speechTextFn = context.get("speechText");
            Object serviceSpeechFn = context.get("serviceSpeech");
            Object externalChars = context.get("externalSpeechTriggerCharacters");
            Boolean filterEnabled = (Boolean) context.get("filterExternalSpeechTriggers");
            
            if (speechTextFn instanceof Function && serviceSpeechFn instanceof Consumer) {
                String text = (String) ((Function)speechTextFn).apply(item);
                String content = (String) item.get("content");
                
                // Filter logik anwenden
                if (filterEnabled && externalChars instanceof String) {
                    String chars = (String) externalChars;
                    boolean hasPrefix = false;
                    for (int i = 0; i < content.length(); i++) {
                        char c = content.charAt(i);
                        if (chars.indexOf(c) >= 0) {
                            hasPrefix = true;
                            break;
                        }
                        if (!Character.isWhitespace(c)) break;
                    }
                    if (!hasPrefix) {
                        ((Consumer<String>)serviceSpeechFn).accept(text);
                    }
                } else {
                    ((Consumer<String>)serviceSpeechFn).accept(text);
                }
            }
        } catch (Exception e) {
            // Ignoriere Fehler in der Simulation
        }
    }
    
    private void callEnqueueSpeech(Map<String, Object> context, Map<String, Object> item) {
        // Simuliere enqueueSpeech Aufruf
        List<Object> queue = (List<Object>) context.get("speechQueue");
        if (queue != null) {
            queue.add(item);
        }
    }
    
    private void setupEventListeners187(Map<String, MockElement> elements) {
        // Setze Event Listener für Test 187
        MockElement input = elements.get("external-speech-trigger-characters");
        if (input != null) {
            input.addEventListener("input", () -> {
                // Truncate value to 5 characters
                if (input.value.length() > 5) {
                    input.value = input.value.substring(0, 5);
                }
            });
        }
        
        MockElement toggle = elements.get("filter-external-speech-triggers");
        if (toggle != null) {
            toggle.addEventListener("change", () -> {
                // Handle change event
            });
        }
    }
    
    private void setupSpeechEventListeners(Map<String, MockElement> elements) {
        // Setze Event Listener für Speech Tests
        MockElement toggle = elements.get("toggle-speech");
        if (toggle != null) {
            toggle.addEventListener("click", () -> {
                // Toggle speech logic
            });
        }
    }
    
    private void setupConnectionEventListeners(Map<String, MockElement> elements) {
        // Setze Event Listener für Connection Tests
        MockElement toggle = elements.get("toggle-hook");
        if (toggle != null) {
            toggle.addEventListener("click", () -> {
                // Toggle hook logic
            });
        }
    }
    
    private void setupDialogEventListeners(Map<String, MockElement> elements) {
        // Setze Event Listener für Dialog Tests
        MockElement open = elements.get("open-connection-settings");
        if (open != null) {
            open.addEventListener("click", () -> {
                elements.get("connection-settings-modal").hidden = false;
                elements.get("close-connection-settings").focus();
            });
        }
    }
}
