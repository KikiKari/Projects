<?php
// abstraction-provenance: {"artifact_sha256": "a2c97c8ae0e054189a00123f9cd830c3ff07dbdcdf104f4189fea02561155a10", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "php"}
// test-skill-contract.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Regression checks for /tiktok_live_mon routing and monitor actions.
 */

class MonitorSkillContractTests extends PHPUnit\Framework\TestCase {
    private static string $text;
    private static string $normalizedText;

    public static function setUpBeforeClass(): void {
        $skillPath = dirname(__DIR__) . '/SKILL.md';
        self::$text = file_get_contents($skillPath);
        self::$normalizedText = preg_replace('/\s+/', ' ', self::$text);
    }

    public function testBareHandleUsesDispatcherAsFirstToolCall(): void {
        $this->assertStringContainsString(
            'dispatcher exec must be the first tool call',
            self::$normalizedText
        );
        $this->assertStringContainsString($this->getDispatcher(), self::$text);
        $this->assertStringContainsString('A bare handle never starts a daemon', self::$text);
    }

    public function testSlashCommandBypassesTheModel(): void {
        $expectedStrings = [
            'command-dispatch: tool',
            'command-tool: tiktok_live_mon_command',
            'command-arg-mode: raw'
        ];

        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, self::$text, "Expected: $expected");
        }
    }

    public function testNoPreliminaryPlaywrightOrDependencyProbe(): void {
        $expectedStrings = [
            'Before this dispatcher call, do not invoke or inspect',
            '`tiktok-check-profile.js`',
            'Do not attempt to install or repair browser dependencies',
            'failed preliminary tool call'
        ];

        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, self::$normalizedText, "Expected: $expected");
        }
    }

    public function testDirectExecWithoutShellWrapper(): void {
        $expectedStrings = [
            'Invoke that executable directly as the exec command',
            'Do not invoke `bash`',
            '`bash -lc`',
            'wrapper must not be attempted in the first place'
        ];

        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, self::$normalizedText, "Expected: $expected");
        }
    }

    public function testSuccessJsonWinsOverTrailingDiagnostics(): void {
        $expectedStrings = [
            'display the final stdout JSON before trailing stderr diagnostics',
            'regardless of its visual position',
            'the tool execution succeeded',
            'Never replace such a result with a generic tool-failure message',
            '`node_available`'
        ];

        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, self::$normalizedText, "Expected: $expected");
        }
    }

    public function testRunningDispatcherIsPolledWithoutRestart(): void {
        $expectedStrings = [
            'Start exactly one dispatcher exec per request',
            'do not rerun exec',
            'sessionId: "NAME"',
            'Continue polling that same name until completion'
        ];

        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, self::$text, "Expected: $expected");
        }
    }

    public function testMonitorActionsRemainControllerBacked(): void {
        $actions = ['start', 'status', 'stop'];
        
        foreach ($actions as $action) {
            $this->assertStringContainsString(
                $this->getController() . " $action @name", 
                self::$text, 
                "Action: $action"
            );
        }
        
        $this->assertStringContainsString('prevents duplicate active monitors', self::$text);
        $this->assertStringContainsString('Without the current word `start`', self::$text);
    }

    public function testOneShotResponseContractCoversAllStatuses(): void {
        $legacy = '@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.' . "\n" .
                  'VLC/MPV: not available' . "\n" .
                  'Method: <method>';
                  
        $this->assertStringContainsString($legacy, self::$text);
        $this->assertStringContainsString(
            '@<handle> is currently LIVE on TikTok.' . "\n" . 'Titel: <room.title>',
            self::$text
        );

        $expectedStrings = [
            'Stream-URLs:',
            '<label> (HLS):',
            '<label> (FLV):',
            'exactly one URL and nothing else',
            'No raw URL appears in plain text'
        ];

        $normalizedText = preg_replace('/\s+/', ' ', self::$text);
        
        foreach ($expectedStrings as $expected) {
            $this->assertStringContainsString($expected, $normalizedText, "Expected: $expected");
        }

        $statuses = [
            'live', 'offline', 'restricted', 'overloaded',
            'dependency_missing', 'technical_error'
        ];

        foreach ($statuses as $status) {
            $this->assertStringContainsString($status, self::$text, "Status: $status");
        }
    }

    public function testInvalidCurrentInputIsNotTakenFromHistory(): void {
        $this->assertStringContainsString(
            'Derive the action, handle, hours, and poll interval only', 
            self::$text
        );
        $this->assertStringContainsString('Never take them from', self::$text);
    }

    private function getDispatcher(): string {
        return '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json';
    }

    private function getController(): string {
        return '/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh';
    }
}

// Run tests if executed directly
if (basename(__FILE__) === basename($_SERVER['SCRIPT_NAME'])) {
    require_once 'vendor/autoload.php';
    $suite = new PHPUnit\Framework\TestSuite();
    $suite->addTestSuite('MonitorSkillContractTests');
    PHPUnit\TextUI\TestRunner::run($suite);
}
?>
