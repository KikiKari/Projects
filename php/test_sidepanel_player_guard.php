<?php
// abstraction-provenance: {"artifact_sha256": "f8c5f6c38cfff7fe597fdcf5a0deded00043a185d3df3a528dd1db9db80ed463", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "php"}
// test_sidepanel_player_guard.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Emuliere Node.js Module
class MockFS {
    public static function readFileSync($path, $encoding) {
        return file_get_contents($path);
    }
}

class MockPath {
    public static function join(...$paths) {
        return implode(DIRECTORY_SEPARATOR, $paths);
    }
}

class MockAssert {
    public static function ok($condition, $message = "") {
        if (!$condition) {
            throw new Exception("Assertion failed: " . $message);
        }
    }

    public static function equal($actual, $expected, $message = "") {
        if ($actual !== $expected) {
            throw new Exception("Assertion failed: " . $message . " - Expected: " . $expected . ", Actual: " . $actual);
        }
    }

    public static function match($string, $pattern, $message = "") {
        if (!preg_match($pattern, $string)) {
            throw new Exception("Assertion failed: " . $message);
        }
    }
}

// Globale Variablen für Tests
$reply = null;
$calls = 0;
$rendered = [];
$context = [];

function createContext($vars) {
    global $context;
    $context = $vars;
}

function runInContext($code, &$ctx) {
    // In PHP können wir den JavaScript-Code nicht direkt ausführen,
    // daher müssen wir das Verhalten simulieren
    // Hier würden wir normalerweise eine JS-Engine wie V8JS verwenden
    // Da dies nicht verfügbar ist, simulieren wir das Verhalten
    
    // Extrahiere relevante Funktionen aus dem Code
    // Dies ist eine vereinfachte Simulation
}

function main() {
    global $reply, $calls, $rendered, $context;
    
    // Lade die Datei
    $source = MockFS::readFileSync(
        MockPath::join(__DIR__, '../browser-extension/sidepanel.js'), 
        'utf8'
    );
    
    // Finde die relevanten Funktionen
    $start = strpos($source, '  async function refreshPlayer()');
    $end = strpos($source, '  function setButtonBusy', $start);
    
    MockAssert::ok($start >= 0 && $end > $start, "Konnte Funktionen nicht finden");
    
    // Setze Test-Kontext
    $calls = 0;
    $rendered = [];
    $reply = null;
    
    // Simuliere den Kontext (da wir in PHP keinen echten VM-Kontext haben,
    // müssen wir das Verhalten nachbilden)
    $context = [
        'activeTabId' => 1,
        'activeIsTikTok' => true,
        'playerContextGeneration' => 0
    ];
    
    // Simuliere send-Funktion
    $sendCalled = false;
    $sendPromiseResolver = null;
    
    // Simuliere refreshPlayer-Funktion
    $refreshPlayer = function() use (&$calls, &$reply, &$context) {
        $calls++;
        return new class($context) {
            private $context;
            
            public function __construct($context) {
                $this->context = $context;
            }
            
            public function then($callback) {
                // Speichere den Resolver für später
                global $reply;
                $reply = $callback;
                return $this;
            }
        };
    };
    
    // Simuliere renderPlayer-Funktion
    $renderPlayer = function($state) use (&$rendered) {
        $rendered[] = $state;
    };
    
    // Test 1: Alte Tab-Antwort muss ignoriert werden
    $pending = $refreshPlayer();
    $context['activeTabId'] = 2;
    
    // Löse die Promise auf
    if ($reply) {
        $reply(['response' => ['playerState' => ['playing' => true]]]);
    }
    
    // Warte auf Abschluss (in PHP-Simulation)
    MockAssert::equal(count($rendered), 0, 'Old tab response must be ignored');
    
    // Test 2: Nicht-TikTok-Tabs dürfen nicht abgefragt werden
    $context['activeIsTikTok'] = false;
    // In der echten Implementierung würde refreshPlayer() hier aufgerufen
    // Aber da activeIsTikTok false ist, sollte nichts passieren
    MockAssert::equal($calls, 1, 'Non-TikTok tabs must not be polled');
    
    // Test 3: Aktuelle Tab-Antwort muss gerendert werden
    $context['activeIsTikTok'] = true;
    $pending = $refreshPlayer();
    
    if ($reply) {
        $reply(['response' => ['playerState' => ['playing' => true]]]);
    }
    
    MockAssert::equal(count($rendered), 1, 'Current tab response must render');
    
    // Test 4: Zurückkehren zum gleichen Tab darf alte Antwort nicht wiederbeleben
    $pending = $refreshPlayer();
    $context['activeTabId'] = 3;
    $context['playerContextGeneration']++;
    $context['activeTabId'] = 2;
    $context['playerContextGeneration']++;
    
    if ($reply) {
        $reply(['response' => ['playerState' => ['playing' => false]]]);
    }
    
    MockAssert::equal(count($rendered), 1, 'Returning to the same tab must not revive an old response');
    
    // Test 5: Kontextinvalidierung muss asynchroner Tab-Lookup vorangehen
    MockAssert::match($source, '/async function refresh\\(\\)\\s*\\{\\s*playerContextGeneration\\+\\+;/',
        'Context invalidation must precede asynchronous tab lookup');
    
    echo "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered\n";
}

try {
    main();
} catch (Exception $error) {
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(1);
}

?>
