// abstraction-provenance: {"artifact_sha256": "2e76163055014c3bdc17e80f025bb83425942fd78cdccd75f4f4c20edba4d8d0", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "java"}
// test-skill-contract.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.*;
import java.nio.file.*;
import java.io.IOException;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Regression checks for /tiktok_live_mon routing and monitor actions.
 */
public class MonitorSkillContractTests {

    private static String text;
    private static String normalizedText;

    private static final Path SKILL = Paths.get("").toAbsolutePath().getParent().resolve("SKILL.md");
    private static final String DISPATCHER = 
        "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
        "tiktok_dispatch.py url @name --quality auto --json";
    private static final String CONTROLLER = 
        "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
        "tiktok-monitorctl.sh";

    @BeforeAll
    public static void setUpClass() throws IOException {
        text = Files.readString(SKILL);
        normalizedText = text.replaceAll("\\s+", " ").trim();
    }

    @Test
    public void testBareHandleUsesDispatcherAsFirstToolCall() {
        assertTrue(normalizedText.contains("dispatcher exec must be the first tool call"),
            "Should contain 'dispatcher exec must be the first tool call'");
        assertTrue(text.contains(DISPATCHER), "Should contain DISPATCHER");
        assertTrue(text.contains("A bare handle never starts a daemon"), 
            "Should contain 'A bare handle never starts a daemon'");
    }

    @Test
    public void testSlashCommandBypassesTheModel() {
        String[] expectedPhrases = {
            "command-dispatch: tool",
            "command-tool: tiktok_live_mon_command",
            "command-arg-mode: raw"
        };
        
        for (String expected : expectedPhrases) {
            assertTrue(text.contains(expected), "Should contain: " + expected);
        }
    }

    @Test
    public void testNoPreliminaryPlaywrightOrDependencyProbe() {
        String[] expectedPhrases = {
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        };
        
        for (String expected : expectedPhrases) {
            assertTrue(normalizedText.contains(expected), "Should contain: " + expected);
        }
    }

    @Test
    public void testDirectExecWithoutShellWrapper() {
        String[] expectedPhrases = {
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        };
        
        for (String expected : expectedPhrases) {
            assertTrue(normalizedText.contains(expected), "Should contain: " + expected);
        }
    }

    @Test
    public void testSuccessJsonWinsOverTrailingDiagnostics() {
        String[] expectedPhrases = {
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        };
        
        for (String expected : expectedPhrases) {
            assertTrue(normalizedText.contains(expected), "Should contain: " + expected);
        }
    }

    @Test
    public void testRunningDispatcherIsPolledWithoutRestart() {
        String[] expectedPhrases = {
            "Start exactly one dispatcher exec per request",
            "do not rerun exec",
            "sessionId: \"NAME\"",
            "Continue polling that same name until completion"
        };
        
        for (String expected : expectedPhrases) {
            assertTrue(text.contains(expected), "Should contain: " + expected);
        }
    }

    @Test
    public void testMonitorActionsRemainControllerBacked() {
        String[] actions = {"start", "status", "stop"};
        
        for (String action : actions) {
            assertTrue(text.contains(CONTROLLER + " " + action + " @name"), 
                "Should contain controller action: " + action);
        }
        
        assertTrue(text.contains("prevents duplicate active monitors"), 
            "Should contain 'prevents duplicate active monitors'");
        assertTrue(text.contains("Without the current word `start`"), 
            "Should contain 'Without the current word `start`'");
    }

    @Test
    public void testOneShotResponseContractCoversAllStatuses() {
        String legacy = "@<handle> is currently " +
            "<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\n" +
            "VLC/MPV: not available\n" +
            "Method: <method>";
            
        assertTrue(text.contains(legacy), "Should contain legacy response format");
        
        String liveFormat = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>";
        assertTrue(text.contains(liveFormat), "Should contain live response format");

        String[] streamUrlPhrases = {
            "Stream-URLs:",
            "<label> (HLS):",
            "<label> (FLV):",
            "exactly one URL and nothing else",
            "No raw URL appears in plain text"
        };
        
        String singleSpacedText = text.replaceAll("\\s+", " ");
        for (String expected : streamUrlPhrases) {
            assertTrue(singleSpacedText.contains(expected), "Should contain: " + expected);
        }

        String[] statuses = {
            "live", "offline", "restricted", "overloaded",
            "dependency_missing", "technical_error"
        };
        
        for (String status : statuses) {
            assertTrue(text.contains(status), "Should contain status: " + status);
        }
    }

    @Test
    public void testInvalidCurrentInputIsNotTakenFromHistory() {
        assertTrue(text.contains("Derive the action, handle, hours, and poll interval only"), 
            "Should contain derivation instruction");
        assertTrue(text.contains("Never take them from"), 
            "Should contain 'Never take them from'");
    }
}
