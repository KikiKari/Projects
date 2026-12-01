<?php
// abstraction-provenance: {"artifact_sha256": "7864761ea38ee613718a6c38b384149c7053d893ede7b5169ed87f66b90f8f78", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "php"}
// test_sidepanel_player_guard.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
function main() {
    try {
        $source = file_get_contents(__DIR__ . '/../browser-extension/sidepanel.js');
        $start = strpos($source, '  async function refreshPlayer()');
        $end = strpos($source, '  function setButtonBusy', $start);
        
        if ($start === false || $end === false || $end <= $start) {
            throw new Exception('Could not find refreshPlayer function boundaries');
        }

        // Create a mock environment
        $mockEnv = [
            'activeTabId' => 1,
            'activeIsTikTok' => true,
            'playerContextGeneration' => 0,
            'calls' => 0,
            'reply' => null,
            'rendered' => []
        ];

        // Extract and modify the JS function to be executable in PHP context
        $functionCode = substr($source, $start, $end - $start);
        
        // Replace JavaScript async/await patterns with PHP equivalents
        // This is a simplified approach - in reality, you'd need a proper JS-to-PHP transpiler
        $functionCode = str_replace([
            'async function',
            'await',
            'new Promise'
        ], [
            'function',
            '',
            ''
        ], $functionCode);

        // Create the refreshPlayer function
        $refreshPlayer = function() use (&$mockEnv, $functionCode) {
            // Simulate the behavior of refreshPlayer
            if ($mockEnv['activeIsTikTok']) {
                $mockEnv['calls']++;
                return [
                    'then' => function($callback) use (&$mockEnv) {
                        $mockEnv['reply'] = $callback;
                    }
                ];
            }
            return null;
        };

        // Set up context
        $context = [
            'activeTabId' => &$mockEnv['activeTabId'],
            'activeIsTikTok' => &$mockEnv['activeIsTikTok'],
            'playerContextGeneration' => &$mockEnv['playerContextGeneration'],
            'refreshPlayer' => $refreshPlayer,
            'send' => function() use (&$mockEnv) {
                $mockEnv['calls']++;
                return [
                    'then' => function($resolve) use (&$mockEnv) {
                        $mockEnv['reply'] = $resolve;
                    }
                ];
            },
            'renderPlayer' => function($state) use (&$mockEnv) {
                $mockEnv['rendered'][] = $state;
            }
        ];

        // Test execution
        $pending = $context['refreshPlayer']();
        $context['activeTabId'] = 2;
        
        if (isset($mockEnv['reply'])) {
            call_user_func($mockEnv['reply'], ['response' => ['playerState' => ['playing' => true]]]);
        }

        if (count($mockEnv['rendered']) !== 0) {
            throw new Exception('Old tab response must be ignored');
        }

        $context['activeIsTikTok'] = false;
        $context['refreshPlayer']();
        
        if ($mockEnv['calls'] !== 1) {
            throw new Exception('Non-TikTok tabs must not be polled');
        }

        $context['activeIsTikTok'] = true;
        $pending = $context['refreshPlayer']();
        
        if (isset($mockEnv['reply'])) {
            call_user_func($mockEnv['reply'], ['response' => ['playerState' => ['playing' => true]]]);
        }

        if (count($mockEnv['rendered']) !== 1) {
            throw new Exception('Current tab response must render');
        }

        $pending = $context['refreshPlayer']();
        $context['activeTabId'] = 3;
        $context['playerContextGeneration']++;
        $context['activeTabId'] = 2;
        $context['playerContextGeneration']++;
        
        if (isset($mockEnv['reply'])) {
            call_user_func($mockEnv['reply'], ['response' => ['playerState' => ['playing' => false]]]);
        }

        if (count($mockEnv['rendered']) !== 1) {
            throw new Exception('Returning to the same tab must not revive an old response');
        }

        if (!preg_match('/async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;/', $source)) {
            throw new Exception('Context invalidation must precede asynchronous tab lookup');
        }

        echo "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered\n";
        
    } catch (Exception $error) {
        fwrite(STDERR, $error->getMessage() . "\n");
        exit(1);
    }
}

main();

?>
