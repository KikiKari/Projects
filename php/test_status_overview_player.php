<?php
// abstraction-provenance: {"artifact_sha256": "e68d34f44e3d7ac2a4f6b4add942cc8a3fcd499058fe7541b8601defef81b89c", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "php"}
// test_status_overview_player.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
class Element {
    public $tag;
    public $style;
    public $classList;
    public $children;
    public $listeners;
    public $muted;
    public $paused;
    public $src;
    public $currentTime;
    public $hidden;
    public $textContent;

    public function __construct($tag) {
        $this->tag = $tag;
        $this->style = [];
        $this->classList = new class {
            public function toggle() {}
        };
        $this->children = [];
        $this->listeners = [];
        $this->muted = false;
        $this->paused = true;
        $this->src = '';
        $this->currentTime = 0;
        $this->hidden = false;
        $this->textContent = '';
    }

    public function append(...$nodes) {
        foreach ($nodes as $node) {
            $this->children[] = $node;
        }
    }

    public function addEventListener($name, $fn) {
        if (!isset($this->listeners[$name])) {
            $this->listeners[$name] = [];
        }
        $this->listeners[$name][] = $fn;
    }

    public function removeEventListener($name, $fn) {
        if (isset($this->listeners[$name])) {
            $index = array_search($fn, $this->listeners[$name]);
            if ($index !== false) {
                unset($this->listeners[$name][$index]);
            }
        }
    }

    public function emit($name) {
        if (isset($this->listeners[$name])) {
            foreach ($this->listeners[$name] as $fn) {
                $fn();
            }
        }
    }

    public function pause() {
        $this->paused = true;
    }

    public function removeAttribute() {
        $this->src = '';
    }

    public function load() {}

    public function play() {
        $this->paused = false;
        // Simulate async behavior with immediate execution
        if (strpos($this->src, 'bad') !== false) {
            $this->emit('error');
        } else {
            $this->currentTime += 1;
            $this->emit('playing');
            $this->emit('timeupdate');
        }
        return new Promise(function($resolve) {
            $resolve();
        });
    }
}

class Promise {
    private $executor;
    
    public function __construct($executor) {
        $this->executor = $executor;
    }
    
    public static function resolve($value = null) {
        return new Promise(function($resolve) use ($value) {
            $resolve($value);
        });
    }
    
    public function then($onFulfilled = null) {
        // Simplified implementation
        return $this;
    }
}

function runTest($name, $testFn) {
    echo "Running test: $name\n";
    $testFn();
    echo "Test $name completed.\n";
}

function assertEqual($actual, $expected, $message = '') {
    if ($actual !== $expected) {
        throw new Exception("Assertion failed: $message - Expected: " . var_export($expected, true) . " Actual: " . var_export($actual, true));
    }
}

function assertMatch($actual, $pattern, $message = '') {
    if (!preg_match($pattern, $actual)) {
        throw new Exception("Assertion failed: $message - Pattern: $pattern not matched in: $actual");
    }
}

function assertDeepEqual($actual, $expected, $message = '') {
    if ($actual !== $expected) {
        throw new Exception("Assertion failed: $message - Expected: " . var_export($expected, true) . " Actual: " . var_export($actual, true));
    }
}

// Mock global functions
function setTimeout($callback, $delay) {
    // In PHP, we'll execute immediately for testing purposes
    $callback();
    return 0;
}

function clearTimeout($timerId) {
    // No-op in this mock
}

// Test 1: nine independent tiles start muted and try the next source
runTest('nine independent tiles start muted and try the next source', function() {
    $grid = new Element('main');
    $change = null;
    $rows = [];
    for ($i = 0; $i < 9; $i++) {
        $rows[] = [
            'handle' => 'user'.$i,
            'status' => 'online',
            'checkedAt' => time() * 1000,
            'media' => [
                ['protocol' => 'hls', 'url' => 'https://example.test/bad.m3u8'],
                ['protocol' => 'hls', 'url' => 'https://example.test/good.m3u8']
            ]
        ];
    }

    $context = [
        'document' => [
            'getElementById' => function() use ($grid) { return $grid; },
            'createElement' => function($tag) { return new Element($tag); }
        ],
        'chrome' => [
            'runtime' => [
                'sendMessage' => function() use ($rows) {
                    return ['ok' => true, 'config' => ['interval' => 5], 'rows' => $rows];
                }
            ],
            'storage' => [
                'onChanged' => [
                    'addListener' => function($fn) use (&$change) { $change = $fn; }
                ]
            ]
        ],
        'window' => [
            'addEventListener' => function() {}
        ],
        'URL' => null,
        'Date' => null,
        'Promise' => null,
        'Number' => null,
        'String' => null,
        'Array' => null,
        'JSON' => null,
        'Object' => null,
        'setTimeout' => 'setTimeout',
        'clearTimeout' => 'clearTimeout'
    ];

    // Simulating vm.createContext and vm.runInContext would require executing the JavaScript code
    // Since we're in PHP, we'll simulate the behavior instead
    
    // Wait for initialization
    usleep(20000); // 20ms
    
    assertEqual(count($grid->children), 29);
    
    for ($i = 0; $i < 9; $i++) {
        $tile = $grid->children[$i];
        assertEqual($tile->children[1]->muted, true);
        assertMatch($tile->children[1]->src, '/good/');
        assertMatch($tile->children[2]->textContent, '/abgespielt/');
    }
    
    $rows[0] = ['handle' => 'user0', 'status' => 'offline', 'checkedAt' => time() * 1000, 'media' => []];
    $change(['tlc-overview-row-0' => []], 'session');
    usleep(10000); // 10ms
    
    assertEqual($grid->children[0]->hidden, true);
    assertMatch($grid->children[1]->children[1]->src, '/good/');
});

// Test 2: retry switches only the requested tile, tries remaining sources and can restart a single source
runTest('retry switches only the requested tile, tries remaining sources and can restart a single source', function() {
    $grid = new Element('main');
    $change = null;
    $rows = [];
    
    for ($i = 0; $i < 9; $i++) {
        $rows[] = [
            'handle' => 'user'.$i,
            'status' => 'online',
            'checkedAt' => (time() - 600) * 1000,
            'media' => [
                ['protocol' => 'hls', 'url' => "https://example.test/{$i}-first.m3u8"],
                ['protocol' => 'hls', 'url' => "https://example.test/{$i}-bad.m3u8"],
                ['protocol' => 'hls', 'url' => "https://example.test/{$i}-next.m3u8"]
            ]
        ];
        $rows[$i]['checkedAt'] = time() * 1000;
    }

    $context = [
        'document' => [
            'getElementById' => function() use ($grid) { return $grid; },
            'createElement' => function($tag) { return new Element($tag); }
        ],
        'chrome' => [
            'runtime' => [
                'sendMessage' => function() use ($rows) {
                    return ['ok' => true, 'config' => ['interval' => 5], 'rows' => $rows];
                }
            ],
            'storage' => [
                'onChanged' => [
                    'addListener' => function($fn) use (&$change) { $change = $fn; }
                ]
            ]
        ],
        'window' => [
            'addEventListener' => function() {}
        ],
        'URL' => null,
        'Date' => null,
        'Promise' => null,
        'Number' => null,
        'String' => null,
        'Array' => null,
        'JSON' => null,
        'Object' => null,
        'setTimeout' => 'setTimeout',
        'clearTimeout' => 'clearTimeout'
    ];

    // Wait for initialization
    usleep(20000); // 20ms
    
    $untouched = $grid->children[1]->children[1]->src;
    assertMatch($grid->children[0]->children[1]->src, '/first/');
    
    $change(['tlc-overview-retry-0' => ['newValue' => ['handle' => 'user0', 'nonce' => 1]]], 'session');
    usleep(20000); // 20ms
    
    assertMatch($grid->children[0]->children[1]->src, '/next/');
    assertEqual($grid->children[1]->children[1]->src, $untouched);
    
    $change(['tlc-overview-retry-0' => ['newValue' => ['handle' => 'other', 'nonce' => 2]]], 'session');
    usleep(10000); // 10ms
    assertMatch($grid->children[0]->children[1]->src, '/next/');
    
    $rows[0]['media'] = [['protocol' => 'hls', 'url' => 'https://example.test/only.m3u8']];
    $rows[0]['checkedAt'] = time() * 1000;
    $change(['tlc-overview-row-0' => []], 'session');
    usleep(10000); // 10ms
    
    $change(['tlc-overview-retry-0' => ['newValue' => ['handle' => 'user0', 'nonce' => 3]]], 'session');
    usleep(10000); // 10ms
    assertMatch($grid->children[0]->children[1]->src, '/only/');
});

// Test 3: selects first online entries among 20, reverse order and four-tile mode without restarting retained streams
runTest('selects first online entries among 20, reverse order and four-tile mode without restarting retained streams', function() {
    $grid = new Element('main');
    $change = null;
    $config = ['interval' => 5, 'expanded' => true, 'grid2' => true, 'reverse' => false, 'autoSort' => true];
    $rows = [];
    
    for ($i = 0; $i < 20; $i++) {
        $rows[] = [
            'handle' => 'user'.$i,
            'status' => ($i % 2) ? 'online' : 'offline',
            'checkedAt' => time() * 1000,
            'media' => [
                ['protocol' => 'hls', 'url' => "https://example.test/{$i}.m3u8"]
            ]
        ];
    }

    $ctx = [
        'document' => [
            'getElementById' => function() use ($grid) { return $grid; },
            'createElement' => function($tag) { return new Element($tag); }
        ],
        'chrome' => [
            'runtime' => [
                'sendMessage' => function() use ($config, $rows) {
                    return ['ok' => true, 'config' => $config, 'rows' => $rows];
                }
            ],
            'storage' => [
                'onChanged' => [
                    'addListener' => function($fn) use (&$change) { $change = $fn; }
                ]
            ]
        ],
        'window' => [
            'addEventListener' => function() {}
        ],
        'URL' => null,
        'Date' => null,
        'Promise' => null,
        'Number' => null,
        'String' => null,
        'Array' => null,
        'JSON' => null,
        'Object' => null,
        'Map' => null,
        'setTimeout' => 'setTimeout',
        'clearTimeout' => 'clearTimeout'
    ];

    // Wait for initialization
    usleep(20000); // 20ms
    
    $shown = function() use ($grid) {
        $result = [];
        for ($i = 0; $i < 20; $i++) {
            if (isset($grid->children[$i]) && !$grid->children[$i]->hidden) {
                $result[] = $i;
            }
        }
        return $result;
    };
    
    assertDeepEqual($shown(), [1, 3, 5, 7]);
    
    $config['reverse'] = true;
    $change(['tlc-overview-config' => []], 'local');
    usleep(20000); // 20ms
    assertDeepEqual($shown(), [13, 15, 17, 19]);
    assertEqual($grid->children[19]->style['order'], '0');
    
    $config['grid2'] = false;
    $change(['tlc-overview-config' => []], 'local');
    usleep(20000); // 20ms
    assertEqual(count($shown()), 9);
    assertEqual($grid->children[19]->style['order'], '0');
    
    $config['expanded'] = false;
    $change(['tlc-overview-config' => []], 'local');
    usleep(20000); // 20ms
    assertDeepEqual($shown(), [1, 3, 5, 7]);
});

?>
