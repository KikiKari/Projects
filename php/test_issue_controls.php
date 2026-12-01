<?php
// abstraction-provenance: {"artifact_sha256": "dfec4c61bc5045ef846573da1a01f856d9c737992d31f05436ee297e0af9adbb", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "php"}
// test_issue_controls.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Mocking Node.js modules and functions for PHP environment
class MockTest {
    public static function test($name, $callback) {
        echo "Running test: $name\n";
        $callback();
    }
}

class MockAssert {
    public static function equal($actual, $expected, $message = '') {
        if ($actual !== $expected) {
            throw new Exception("Assertion failed: $message - Expected '$expected', got '$actual'");
        }
    }

    public static function match($actual, $pattern, $message = '') {
        if (!preg_match($pattern, $actual)) {
            throw new Exception("Assertion failed: $message - Pattern '$pattern' not found in '$actual'");
        }
    }
}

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

// Helper functions
function fragment($source, $start, $end) {
    $a = strpos($source, $start);
    $b = strpos($source, $end, $a + strlen($start));
    if ($a === false || $b === false || $b <= $a) {
        throw new Exception("Fragment not found");
    }
    return substr($source, $a, $b - $a);
}

function controls() {
    $document = (object)['activeElement' => null];
    $elements = new class {
        private $target = [];
        
        public function __get($id) {
            if (!isset($this->target[$id])) {
                $this->target[$id] = (object)[
                    'hidden' => true,
                    'disabled' => false,
                    'textContent' => 'Off',
                    'handlers' => [],
                    'addEventListener' => function($name, $fn) use ($id) {
                        $this->target[$id]->handlers[$name] = $fn;
                    },
                    'focus' => function() use (&$document, $id) {
                        $document->activeElement = $this->target[$id];
                    },
                    'click' => function() use ($id) {
                        if (isset($this->target[$id]->handlers['click'])) {
                            return call_user_func($this->target[$id]->handlers['click'], (object)['target' => $this->target[$id]]);
                        }
                    }
                ];
            }
            return $this->target[$id];
        }
    };
    
    return (object)['elements' => $elements, 'document' => $document];
}

// Test cases
MockTest::test('175 manual and automatic speech reject raw point triggers before author prefixes', function() {
    global $source, $core;
    
    foreach ([false, true] as $enabled) {
        $spoken = [];
        $s = (object)[
            'core' => $core,
            'filterExternalSpeechTriggers' => $enabled,
            'externalSpeechTriggerCharacters' => '.',
            'speechEnabled' => true,
            'speechQueue' => [],
            'elements' => (object)['speech-status' => (object)[]],
            'pumpSpeech' => function() {},
            'speechText' => function($item) {
                return "Autor sagt {$item->content}";
            },
            'speechLang' => function() {
                return 'de';
            },
            'serviceSpeech' => function($text) use (&$spoken) {
                $spoken[] = $text;
            },
            'browserSpeech' => function() {
                throw new Exception('unexpected fallback');
            }
        ];
        
        // Simulating VM context execution
        eval(fragment($source, '  async function speakItem(', '  async function pumpSpeech('));
        eval(fragment($source, '  function enqueueSpeech(', '  function '));
        
        foreach (['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer'] as $content) {
            $s->speakItem((object)['content' => $content]);
            $s->enqueueSpeech((object)['content' => $content]);
        }
        
        MockAssert::equal(count($spoken), $enabled ? 2 : 5);
        MockAssert::equal(count($s->speechQueue), $enabled ? 2 : 5);
    }
});

MockTest::test('187 input truncates pasted values and checkbox preserves selection', function() {
    global $source;
    
    $calls = [];
    $s = (object)array_merge((array)controls(), [
        'core' => $core,
        'filterExternalSpeechTriggers' => false,
        'externalSpeechTriggerCharacters' => '.',
        'send' => function($type, $payload) use (&$calls) {
            $calls[] = array_merge(['type' => $type], (array)$payload);
        }
    ]);
    
    // Simulating VM context execution
    eval(fragment($source, '  elements["filter-external-speech-triggers"].addEventListener', '  elements["game-mode"].addEventListener'));
    
    $input = $s->elements->{'external-speech-trigger-characters'};
    $input->value = '.,-;:!';
    $input->handlers['input']();
    MockAssert::equal($input->value, '.,-;:');
    MockAssert::equal($calls[count($calls)-1]['externalSpeechTriggerCharacters'], '.,-;:');
    
    $toggle = $s->elements->{'filter-external-speech-triggers'};
    $toggle->checked = true;
    $toggle->handlers['change']();
    $toggle->checked = false;
    $toggle->handlers['change']();
    MockAssert::equal($input->value, '.,-;:');
    MockAssert::equal($input->disabled, false);
    MockAssert::equal($calls[count($calls)-1]['filterExternalSpeechTriggers'], false);
    
    $input->value = '😀😁😂😃😄😅';
    $input->handlers['input']();
    MockAssert::equal($input->value, '😀😁😂😃😄');
    
    $input->value = '';
    $input->handlers['input']();
    MockAssert::equal($calls[count($calls)-1]['externalSpeechTriggerCharacters'], '');
});

MockTest::test('187 custom prefixes apply to manual and automatic speech before author prefixes', function() {
    global $source, $core;
    
    foreach ([false, true] as $enabled) {
        $spoken = [];
        $s = (object)[
            'core' => $core,
            'filterExternalSpeechTriggers' => $enabled,
            'externalSpeechTriggerCharacters' => '.,-',
            'speechEnabled' => true,
            'speechQueue' => [],
            'elements' => (object)['speech-status' => (object)[]],
            'pumpSpeech' => function() {},
            'speechText' => function($item) {
                return "Autor sagt {$item->content}";
            },
            'speechLang' => function() {
                return 'de';
            },
            'serviceSpeech' => function($text) use (&$spoken) {
                $spoken[] = $text;
            },
            'browserSpeech' => function() {
                throw new Exception('unexpected fallback');
            }
        ];
        
        // Simulating VM context execution
        eval(fragment($source, '  async function speakItem(', '  async function pumpSpeech('));
        eval(fragment($source, '  function enqueueSpeech(', '  function '));
        
        foreach (['.Hallo', ',Hallo', '- Hallo', 'Hallo, zusammen.'] as $content) {
            $s->speakItem((object)['content' => $content]);
            $s->enqueueSpeech((object)['content' => $content]);
        }
        
        MockAssert::equal(count($spoken), $enabled ? 1 : 4);
        MockAssert::equal(count($s->speechQueue), $enabled ? 1 : 4);
    }
});

MockTest::test('176 speech switch commits On/Off only after a successful request', function() {
    global $source;
    
    $s = (object)array_merge((array)controls(), [
        'speechEnabled' => false,
        'send' => function() {},
        'refresh' => function() {},
        'activateSpeech' => function() use (&$s) {
            $s->speechEnabled = true;
        },
        'stopSpeech' => function() use (&$s) {
            $s->speechEnabled = false;
        }
    ]);
    
    // Simulating VM context execution
    eval(fragment($source, '  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener'));
    
    $s->elements->{'toggle-speech'}->click();
    MockAssert::equal($s->speechEnabled, true);
    
    $s->send = function() {
        throw new Exception('failed');
    };
    $s->elements->{'toggle-speech'}->click();
    MockAssert::equal($s->speechEnabled, true);
    MockAssert::match($s->elements->{'speech-status'}->textContent, '/failed/');
    
    $s->send = function() {};
    $s->elements->{'toggle-speech'}->click();
    MockAssert::equal($s->speechEnabled, false);
});

MockTest::test('176 Connection selects both commands and preserves state on rejection', function() {
    global $source;
    
    $calls = [];
    $s = (object)array_merge((array)controls(), [
        'currentState' => (object)['hook' => (object)['armed' => false]],
        'send' => function($cmd) use (&$calls) {
            $calls[] = $cmd;
        },
        'refresh' => function() use (&$s) {
            $s->currentState->hook->armed = !$s->currentState->hook->armed;
        }
    ]);
    
    // Simulating VM context execution
    eval(fragment($source, '  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener'));
    
    $s->elements->{'toggle-hook'}->click();
    $s->elements->{'toggle-hook'}->click();
    MockAssert::equal($calls, ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK']);
    
    $s->send = function() {
        throw new Exception('failed');
    };
    $s->elements->{'toggle-hook'}->click();
    MockAssert::equal($s->currentState->hook->armed, false);
    MockAssert::match($s->elements->notice->textContent, '/failed/');
});

MockTest::test('176 Connection dialog returns focus and traps Tab in both directions', function() {
    global $source;
    
    $s = controls();
    
    // Simulating VM context execution
    eval(fragment($source, '  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener'));
    
    $key = null;
    $s->document->addEventListener = function($name, $fn) use (&$key) {
        $key = $fn;
    };
    
    eval(fragment($source, '  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener'));
    
    $s->elements->{'open-connection-settings'}->click();
    MockAssert::equal($s->elements->{'connection-settings-modal'}->hidden, false);
    MockAssert::equal($s->document->activeElement, $s->elements->{'close-connection-settings'});
    
    $first = $s->elements->{'close-connection-settings'};
    $last = $s->elements->{'quick-recover-seconds'};
    $s->elements->{'connection-settings-modal'}->querySelectorAll = function() use ($first, $last) {
        return [$first, $last];
    };
    
    $prevented = 0;
    $key((object)['key' => 'Tab', 'shiftKey' => true, 'preventDefault' => function() use (&$prevented) {
        $prevented++;
    }]);
    MockAssert::equal($s->document->activeElement, $last);
    
    $key((object)['key' => 'Tab', 'shiftKey' => false, 'preventDefault' => function() use (&$prevented) {
        $prevented++;
    }]);
    MockAssert::equal($s->document->activeElement, $first);
    MockAssert::equal($prevented, 2);
    
    $key((object)['key' => 'Escape']);
    MockAssert::equal($s->elements->{'connection-settings-modal'}->hidden, true);
    MockAssert::equal($s->document->activeElement, $s->elements->{'open-connection-settings'});
});

// Load source files
$source = MockFS::readFileSync(MockPath::join(__DIR__, '../browser-extension/sidepanel.js'), 'utf8');
$core = require_once '../browser-extension/content-core.php';

?>
