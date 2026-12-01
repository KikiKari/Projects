// abstraction-provenance: {"artifact_sha256": "15613e41d9690d7d28c3930bf777d1d9ac290b6f203f9b9f9b3048df9e8b3f13", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "java"}
// test-skill-contract.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.*;
import java.nio.file.*;
import java.io.IOException;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

public class SkillContractTests {
    private static String text;
    private static String normalizedText;
    private static final Path SKILL = Paths.get("SKILL.md").toAbsolutePath();
    private static final String CANONICAL_COMMAND = 
        "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
        "tiktok_dispatch.py url @handle --quality auto --json";
    private static final String NODE_COMMAND = CANONICAL_COMMAND;

    @BeforeAll
    public static void setUpClass() throws IOException {
        text = Files.readString(SKILL);
        normalizedText = text.replaceAll("\\s+", " ").trim();
    }

    @Test
    public void testDispatcherIsTheDocumentedFirstAction() {
        assertTrue(text.contains("Make the existing dispatcher the first action"));
        assertTrue(normalizedText.contains("first tool call of the request"));
        assertEquals(2, countOccurrences(text, CANONICAL_COMMAND));
    }

    @Test
    public void testSlashCommandBypassesTheModel() {
        String[] expected = {
            "command-dispatch: tool",
            "command-tool: tiktok_live_command",
            "command-arg-mode: raw"
        };
        
        for (String exp : expected) {
            assertTrue(text.contains(exp), "Expected: " + exp);
        }
    }

    @Test
    public void testNoPreliminaryPlaywrightOrDependencyProbe() {
        String[] expected = {
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        };
        
        for (String exp : expected) {
            assertTrue(normalizedText.contains(exp), "Expected: " + exp);
        }
    }

    @Test
    public void testDirectExecWithoutShellWrapper() {
        String[] expected = {
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        };
        
        for (String exp : expected) {
            assertTrue(normalizedText.contains(exp), "Expected: " + exp);
        }
    }

    @Test
    public void testSuccessJsonWinsOverTrailingDiagnostics() {
        String[] expected = {
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        };
        
        for (String exp : expected) {
            assertTrue(normalizedText.contains(exp), "Expected: " + exp);
        }
    }

    @Test
    public void testAutoHostAndBoundedNodeFallback() {
        String[] expected = {
            "tools.exec.host=auto",
            "omit both the `host` and `node` fields",
            "retry exactly once",
            "least-loaded connected paired node",
            "host=node",
            NODE_COMMAND,
            "Never replace it with"
        };
        
        for (String exp : expected) {
            assertTrue(text.contains(exp), "Expected: " + exp);
        }
        
        assertTrue(normalizedText.contains("`technical_error`, `dependency_missing`, or `overloaded`"));
        assertFalse(text.contains("host=gateway"));
        assertTrue(text.contains("Never start a second node retry"));
        assertTrue(text.contains("never\nchange the global exec host"));
        assertTrue(text.contains("runtime block occurs before the Node allowlist"));
        assertEquals(2, countOccurrences(text, CANONICAL_COMMAND));
    }

    @Test
    public void testPublicContractCoversLegacyAndRichFormats() {
        String legacy = "@<handle> is currently " +
            "<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\n" +
            "VLC/MPV: not available\n" +
            "Method: <validated method>";
            
        assertTrue(text.contains(legacy));
        assertTrue(text.contains("@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"));
        
        String[] expected = {
            "Stream-URLs:",
            "<label> (HLS):",
            "<label> (FLV):",
            "Live seit: <HH:MM UTC> (<Xh Ym>)",
            "exactly one URL and nothing else",
            "degrades to the legacy three lines including the `VLC/MPV:` URL",
            "No raw URL appears in plain text"
        };
        
        for (String exp : expected) {
            assertTrue(normalizedText.contains(exp), "Expected: " + exp);
        }
    }

    @Test
    public void testExistingCapabilitiesArePreserved() {
        String[] capabilities = {
            "Node", "browser", "file", "directory", "configuration",
            "dependency", "diagnostic tools remain available"
        };
        
        for (String capability : capabilities) {
            assertTrue(text.contains(capability), "Capability: " + capability);
        }
    }

    @Test
    public void testNoResponseFlagIsDocumented() {
        assertFalse(text.contains("--response"));
    }

    @Test
    public void testAtomicOutputAndSynchronizedAudio() {
        String[] expected = {
            "send it atomically",
            "Preserve every returned URL byte-for-byte",
            "channel voice output set to `always`",
            "Do not invoke the `tts` tool",
            "do not emit `[[tts:text]]` wrappers",
            "visible text remains the authoritative source"
        };
        
        for (String exp : expected) {
            assertTrue(normalizedText.contains(exp), "Expected: " + exp);
        }
    }

    private int countOccurrences(String haystack, String needle) {
        return haystack.length() - haystack.replace(needle, "").length();
    }
}
