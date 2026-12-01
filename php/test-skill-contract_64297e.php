<?php
// abstraction-provenance: {"artifact_sha256": "aabc63e6cb16aa1c1c0e90c1f3ec97575b61da05ece91584a4f49ccd468befd4", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "php"}
// test-skill-contract.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Regression checks for the documented /tiktok_live normal flow.
 */

class SkillContractTests extends PHPUnit\Framework\TestCase {
    private static $text;
    private static $normalizedText;

    public static function setUpBeforeClass(): void {
        $skillPath = dirname(__DIR__) . '/SKILL.md';
        self::$text = file_get_contents($skillPath);
        self::$normalizedText = preg_replace('/\s+/', ' ', self::$text);
    }

    private function assertInString($needle, $haystack, $message = '') {
        if (empty($message)) {
            $message = "Failed asserting that '$needle' is contained in text";
        }
        $this->assertStringContainsString($needle, $haystack, $message);
    }

    public function testDispatcherIsTheDocumentedFirstAction() {
        $canonicalCommand = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json";
        
        $this->assertInString("Make the existing dispatcher the first action", self::$text);
        $this->assertInString("first tool call of the request", self::$normalizedText);
        $this->assertEquals(2, substr_count(self::$text, $canonicalCommand));
    }

    public function testSlashCommandBypassesTheModel() {
        $expectedStrings = [
            "command-dispatch: tool",
            "command-tool: tiktok_live_command",
            "command-arg-mode: raw"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$text, "Failed asserting that '$expected' is contained in text");
        }
    }

    public function testNoPreliminaryPlaywrightOrDependencyProbe() {
        $expectedStrings = [
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$normalizedText, "Failed asserting that '$expected' is contained in normalized text");
        }
    }

    public function testDirectExecWithoutShellWrapper() {
        $expectedStrings = [
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$normalizedText, "Failed asserting that '$expected' is contained in normalized text");
        }
    }

    public function testSuccessJsonWinsOverTrailingDiagnostics() {
        $expectedStrings = [
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$normalizedText, "Failed asserting that '$expected' is contained in normalized text");
        }
    }

    public function testAutoHostAndBoundedNodeFallback() {
        $canonicalCommand = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json";
        $nodeCommand = $canonicalCommand;
        
        $expectedStrings = [
            "tools.exec.host=auto",
            "omit both the `host` and `node` fields",
            "retry exactly once",
            "least-loaded connected paired node",
            "host=node",
            $nodeCommand,
            "Never replace it with"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$text, "Failed asserting that '$expected' is contained in text");
        }
        
        $this->assertInString("`technical_error`, `dependency_missing`, or `overloaded`", self::$normalizedText);
        $this->assertStringNotContainsString("host=gateway", self::$text);
        $this->assertInString("Never start a second node retry", self::$text);
        $this->assertInString("never\nchange the global exec host", self::$text);
        $this->assertInString("runtime block occurs before the Node allowlist", self::$text);
        $this->assertEquals(2, substr_count(self::$text, $canonicalCommand));
    }

    public function testPublicContractCoversLegacyAndRichFormats() {
        $legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>";
        
        $this->assertInString($legacy, self::$text);
        $this->assertInString("@<handle> is currently LIVE on TikTok.\nTitel: <room.title>", self::$text);
        
        $expectedStrings = [
            "Stream-URLs:",
            "<label> (HLS):",
            "<label> (FLV):",
            "Live seit: <HH:MM UTC> (<Xh Ym>)",
            "exactly one URL and nothing else",
            "degrades to the legacy three lines including the `VLC/MPV:` URL",
            "No raw URL appears in plain text"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$normalizedText, "Failed asserting that '$expected' is contained in normalized text");
        }
    }

    public function testExistingCapabilitiesArePreserved() {
        $capabilities = [
            "Node", "browser", "file", "directory", "configuration",
            "dependency", "diagnostic tools remain available"
        ];
        
        foreach ($capabilities as $capability) {
            $this->assertInString($capability, self::$text, "Failed asserting that '$capability' is contained in text");
        }
    }

    public function testNoResponseFlagIsDocumented() {
        $this->assertStringNotContainsString("--response", self::$text);
    }

    public function testAtomicOutputAndSynchronizedAudio() {
        $expectedStrings = [
            "send it atomically",
            "Preserve every returned URL byte-for-byte",
            "channel voice output set to `always`",
            "Do not invoke the `tts` tool",
            "do not emit `[[tts:text]]` wrappers",
            "visible text remains the authoritative source"
        ];
        
        foreach ($expectedStrings as $expected) {
            $this->assertInString($expected, self::$normalizedText, "Failed asserting that '$expected' is contained in normalized text");
        }
    }
}

// Run the tests if this file is executed directly
if (basename(__FILE__) == basename($_SERVER['SCRIPT_NAME'])) {
    require_once 'vendor/autoload.php';
    $suite = new PHPUnit\Framework\TestSuite();
    $suite->addTestSuite('SkillContractTests');
    $result = PHPUnit\TextUI\TestRunner::run($suite);
}
?>
