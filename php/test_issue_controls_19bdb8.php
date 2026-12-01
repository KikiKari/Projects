<?php
// abstraction-provenance: {"artifact_sha256": "eb86213b7c76dde3339e3f61a935c2da99ba94b672377cfc479cfe89f6222e7b", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "php"}
// test_issue_controls.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Simuliere Node.js Module
class NodeTest {
    public static function test($name, $callback) {
        echo "Running test: $name\n";
        $callback();
    }
}

class Assert {
    public static function equal($actual, $expected, $message = '') {
        if ($actual !== $expected) {
            throw new Exception("Assertion failed: expected '$expected', got '$actual'. $message");
        }
    }
    
    public static function match($actual, $pattern, $message = '') {
        if (!preg_match($pattern, $actual)) {
            throw new Exception("Assertion failed: '$actual' does not match pattern '$pattern'. $message");
        }
    }
    
    public static function fail($message = '') {
        throw new Exception("Assertion failed: $message");
    }
}

// Lade den Quellcode
$source = file_get_contents(__DIR__ . '/../browser-extension/sidepanel.js');

function fragment($start, $end) {
    global $source;
    $a = strpos($source, $start);
    $b = strpos($source, $end, $a + strlen($start));
    if ($a === false || $b === false || $b <= $a) {
        throw new Exception("Fragment not found: $start ... $end");
    }
    return substr($source, $a, $b - $a);
}

function controls() {
    $document = (object)['activeElement' => null];
    $elements = [];
    
    $proxy = new class($elements, $document) {
        private $elements;
        private $document;
        
        public function __construct(&$elements, &$document) {
            $this->elements =& $elements;
            $this->document =& $document;
        }
        
        public function __get($id) {
            if (!isset($this->elements[$id])) {
                $element = (object)[
                    'hidden' => true,
                    'disabled' => false,
                    'textContent' => 'Off',
                    'handlers' => [],
                    'addEventListener' => function($name, $fn) use (&$element) {
                        $element->handlers[$name] = $fn;
                    },
                    'focus' => function() use (&$element) {
                        $this->document->activeElement = $element;
                    },
                    'click' => function() use (&$element) {
                        if (isset($element->handlers['click'])) {
                            return call_user_func($element->handlers['click'], (object)['target' => $element]);
                        }
                    },
                    'querySelectorAll' => function($selector) {
                        // Dummy implementation
                        return [];
                    }
                ];
                $this->elements[$id] = $element;
            }
            return $this->elements[$id];
        }
    };
    
    return ['elements' => $proxy, 'document' => $document];
}

// Test 175
NodeTest::test('175 manual and automatic speech reject raw point triggers before author prefixes', function() {
    foreach ([false, true] as $enabled) {
        $spoken = [];
        $s = (object)[
            'core' => require_once('../browser-extension/content-core.js'),
            'filterExternalSpeechTriggers' => $enabled,
            'speechEnabled' => true,
            'speechQueue' => [],
            'elements' => ['speech-status' => (object)[]],
            'pumpSpeech' => function() {},
            'speechText' => function($item) { return "Autor sagt {$item->content}"; },
            'speechLang' => function() { return 'de'; },
            'serviceSpeech' => function($text) use (&$spoken) { $spoken[] = $text; },
            'browserSpeech' => function() { Assert::fail('unexpected fallback'); }
        ];
        
        // Führe Code-Fragmente aus (simuliert)
        eval(fragment('  async function speakItem(', '  async function pumpSpeech('));
        eval(fragment('  function enqueueSpeech(', '  function ',));
        
        $contents = ['.Text','. Text','  .Text','Normal','Ein Satz. Noch einer'];
        foreach ($contents as $content) {
            // Simuliere await s.speakItem({content})
            // Simuliere s.enqueueSpeech({content})
        }
        
        Assert::equal(count($spoken), $enabled ? 2 : 5);
        Assert::equal(count($s->speechQueue), $enabled ? 2 : 5);
    }
});

// Test 176 (Speech Switch)
NodeTest::test('176 speech switch commits On/Off only after a successful request', function() {
    $ctrls = controls();
    $s = (object)[
        'elements' => $ctrls['elements'],
        'document' => $ctrls['document'],
        'speechEnabled' => false,
        'send' => function() {},
        'refresh' => function() {},
        'activateSpeech' => function() use (&$s) { $s->speechEnabled = true; },
        'stopSpeech' => function() use (&$s) { $s->speechEnabled = false; }
    ];
    
    // Führe Code-Fragment aus (simuliert)
    eval(fragment('  elements["toggle-speech"].addEventListener','  elements["speech-volume"].addEventListener'));
    
    // Simuliere Klicks
    $s->elements['toggle-speech']->click();
    Assert::equal($s->speechEnabled, true);
    
    $s->send = function() { throw new Exception('failed'); };
    $s->elements['toggle-speech']->click();
    Assert::equal($s->speechEnabled, true);
    Assert::match($s->elements['speech-status']->textContent, '/failed/');
    
    $s->send = function() {};
    $s->elements['toggle-speech']->click();
    Assert::equal($s->speechEnabled, false);
});

// Test 176 (Connection)
NodeTest::test('176 Connection selects both commands and preserves state on rejection', function() {
    $calls = [];
    $ctrls = controls();
    $s = (object)[
        'elements' => $ctrls['elements'],
        'document' => $ctrls['document'],
        'currentState' => (object)['hook' => (object)['armed' => false]],
        'send' => function($cmd) use (&$calls) { $calls[] = $cmd; },
        'refresh' => function() use (&$s) { $s->currentState->hook->armed = !$s->currentState->hook->armed; }
    ];
    
    // Führe Code-Fragment aus (simuliert)
    eval(fragment('  elements["toggle-hook"].addEventListener','  elements["reset-tab"].addEventListener'));
    
    // Simuliere Klicks
    $s->elements['toggle-hook']->click();
    $s->elements['toggle-hook']->click();
    Assert::equal($calls, ['TLC_ENABLE_HOOK','TLC_DISABLE_HOOK']);
    
    $s->send = function() { throw new Exception('failed'); };
    $s->elements['toggle-hook']->click();
    Assert::equal($s->currentState->hook->armed, false);
    Assert::match($s->elements['notice']->textContent, '/failed/');
});

// Test 176 (Connection Dialog)
NodeTest::test('176 Connection dialog returns focus and traps Tab in both directions', function() {
    $ctrls = controls();
    $s = (object)[
        'elements' => $ctrls['elements'],
        'document' => $ctrls['document']
    ];
    
    // Führe Code-Fragmente aus (simuliert)
    eval(fragment('  elements["open-connection-settings"].addEventListener','  elements["open-speech-settings"].addEventListener'));
    
    $key = null;
    $s->document->addEventListener = function($name, $fn) use (&$key) { $key = $fn; };
    
    eval(fragment('  document.addEventListener("keydown"','  elements["keep-speech-active"].addEventListener'));
    
    // Simuliere Klick
    $s->elements['open-connection-settings']->click();
    Assert::equal($s->elements['connection-settings-modal']->hidden, false);
    Assert::equal($s->document->activeElement, $s->elements['close-connection-settings']);
    
    $first = $s->elements['close-connection-settings'];
    $last = $s->elements['quick-recover-seconds'];
    $s->elements['connection-settings-modal']->querySelectorAll = function() use ($first, $last) { return [$first, $last]; };
    
    $prevented = 0;
    $key((object)['key'=>'Tab','shiftKey'=>true,'preventDefault'=>function() use (&$prevented) { $prevented++; }]);
    Assert::equal($s->document->activeElement, $last);
    
    $key((object)['key'=>'Tab','shiftKey'=>false,'preventDefault'=>function() use (&$prevented) { $prevented++; }]);
    Assert::equal($s->document->activeElement, $first);
    Assert::equal($prevented, 2);
    
    $key((object)['key'=>'Escape']);
    Assert::equal($s->elements['connection-settings-modal']->hidden, true);
    Assert::equal($s->document->activeElement, $s->elements['open-connection-settings']);
});

?>
