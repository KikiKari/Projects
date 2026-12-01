<?php
// abstraction-provenance: {"artifact_sha256": "d9d589f63744a8961560450b2c9877bb1dca9ca3844b651bceac88173941b6de", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "php"}
// test_background_runtime.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

use PHPUnit\Framework\TestCase;

final class TestBackgroundRuntime extends TestCase
{
    private string $extension;
    private $core;
    private $exportPrivacy;

    protected function setUp(): void
    {
        $this->extension = dirname(__DIR__) . '/browser-extension';
        $this->core = require($this->extension . '/content-core.php');
        $this->exportPrivacy = require($this->extension . '/export-privacy.php');
    }

    public function test_0PE_170_startup_retry_backs_off_caps_at_three_attempts_and_ignores_stale_documents(): void
    {
        $state = $this->core->newEmbedSession("test", "creator", 1000);
        $observe = function ($now, $status, $documentId = "a", $documentStartedAtMs = 1000) use (&$state) {
            $result = $this->core->advanceEmbedSession($state, ['status' => $status, 'documentId' => $documentId, 'documentStartedAtMs' => $documentStartedAtMs], $now);
            $state = $result['session'];
            return $result['action'];
        };
        $this->assertEquals('none', $observe(2000, "server-error"));
        $this->assertEquals(4000, $state['nextAttemptAtMs']);
        $this->assertEquals('none', $observe(3999, "server-error"));
        $this->assertEquals('reload', $observe(4000, "server-error"));
        $this->assertEquals(2, $state['attempt']);
        $this->assertEquals('none', $observe(5000, "playing"));
        $this->assertEquals('loading', $state['phase'], "old document cannot complete a newer attempt");
        $observe(6000, "unavailable", "b", 4500);
        $this->assertEquals(10000, $state['nextAttemptAtMs']);
        $this->assertEquals('reload', $observe(10000, "unavailable", "b", 4500));
        $observe(11000, "server-error", "c", 10500);
        $this->assertEquals('failed', $state['phase']);
        $this->assertEquals(3, $state['attempt']);
        $this->assertEquals('none', $observe(100000, "server-error", "c", 10500));
    }

    public function test_0PE_170_playback_before_retry_cancels_it_while_login_ended_gesture_never_reload(): void
    {
        $observation = function ($status) {
            return ['status' => $status, 'documentId' => "a", 'documentStartedAtMs' => 1000];
        };
        $initial = $this->core->newEmbedSession("test", "creator", 1000);
        $waiting = $this->core->advanceEmbedSession($initial, $observation("server-error"), 2000)['session'];
        $recovered = $this->core->advanceEmbedSession($waiting, $observation("playing"), 3000);
        $this->assertEquals('playing', $recovered['session']['phase']);
        $this->assertNull($recovered['session']['nextAttemptAtMs']);
        foreach (["login-required", "ended", "awaiting-gesture"] as $status) {
            $result = $this->core->advanceEmbedSession($waiting, $observation($status), 6000);
            $this->assertEquals('none', $result['action']);
            $this->assertNull($result['session']['nextAttemptAtMs']);
        }
        $this->assertEquals('none', $this->core->advanceEmbedSession(array_merge($initial, ['phase' => 'cancelled']), $observation("server-error"), 100000)['action']);
        $this->assertEquals('server-error', $this->core->classifyEmbedObservation(['text' => "Server error"]));
        $this->assertEquals('unavailable', $this->core->classifyEmbedObservation(['text' => "LIVE is unavailable"]));
        $this->assertEquals('login-required', $this->core->classifyEmbedObservation(['text' => "Melde dich an für das vollständige Erlebnis"]));
        $this->assertEquals('playing', $this->core->classifyEmbedObservation(['playing' => true, 'readyState' => 4]));
        $this->assertEquals('awaiting-gesture', $this->core->classifyEmbedObservation(['paused' => true, 'readyState' => 4]));
    }

    private function worker($seed = []): array
    {
        $clock = ['now' => $seed['now'] ?? time() * 1000];
        $TestDate = new class($clock) {
            private $clock;
            public function __construct($clock) { $this->clock = $clock; }
            public function now() { return $this->clock['now']; }
        };
        $session = $this->deepClone($seed['session'] ?? []);
        $local = $this->deepClone($seed['local'] ?? []);
        $sent = [];
        $broadcasts = [];
        $browserTabs = new ArrayObject();
        if (isset($seed['tabs'])) {
            foreach ($seed['tabs'] as $tab) {
                $browserTabs[$tab['id']] = $this->deepClone($tab);
            }
        }
        $tabActions = [];
        $nextTabId = 100;
        $listeners = [];
        $alarms = new ArrayObject();
        $event = function ($name) use (&$listeners) {
            return [
                'addListener' => function ($fn) use (&$listeners, $name) {
                    $listeners[$name] = $fn;
                }
            ];
        };
        $storage = function (&$data) {
            return [
                'get' => function ($key = null) use (&$data) {
                    return $this->deepClone($key === null ? $data : [$key => $data[$key] ?? null]);
                },
                'set' => function ($patch) use (&$data) {
                    foreach ($patch as $k => $v) {
                        $data[$k] = $this->deepClone($v);
                    }
                    return true;
                },
                'remove' => function ($key) use (&$data) {
                    unset($data[$key]);
                    return true;
                }
            ];
        };
        $chrome = [
            'alarms' => [
                'onAlarm' => $event('alarm'),
                'create' => function ($name, $info) use (&$alarms) {
                    $alarms[$name] = $this->deepClone($info);
                    return true;
                },
                'clear' => function ($name) use (&$alarms) {
                    unset($alarms[$name]);
                    return true;
                }
            ],
            'storage' => [
                'session' => $storage($session),
                'local' => $storage($local)
            ],
            'sidePanel' => [
                'setPanelBehavior' => function () { return true; },
                'setOptions' => function () { return true; }
            ],
            'runtime' => [
                'onInstalled' => $event('installed'),
                'onStartup' => $event('startup'),
                'onMessage' => $event('message'),
                'getManifest' => function () { return ['version' => "0.8.2"]; },
                'getURL' => function ($name) { return "chrome-extension://test/$name"; },
                'sendMessage' => function ($message) use (&$broadcasts) {
                    $broadcasts[] = $this->deepClone($message);
                    return true;
                }
            ],
            'tabs' => [
                'onUpdated' => $event('updated'),
                'onRemoved' => $event('removed'),
                'get' => function ($id) use (&$browserTabs) {
                    if (!isset($browserTabs[$id])) {
                        throw new Exception("Tab not found");
                    }
                    return $this->deepClone($browserTabs[$id]);
                },
                'create' => function ($options) use (&$browserTabs, &$tabActions, &$nextTabId) {
                    $tab = array_merge(['id' => $nextTabId++], $this->deepClone($options));
                    $browserTabs[$tab['id']] = $tab;
                    $tabActions[] = array_merge(['action' => 'create'], $tab);
                    return $this->deepClone($tab);
                },
                'update' => function ($id, $options) use (&$browserTabs, &$tabActions, &$seed) {
                    if (!isset($browserTabs[$id])) {
                        throw new Exception("Tab not found");
                    }
                    if (isset($seed['failNavigation']) && $seed['failNavigation']($id, $options)) {
                        throw new Exception("Navigation failed");
                    }
                    foreach ($options as $k => $v) {
                        $browserTabs[$id][$k] = $this->deepClone($v);
                    }
                    $tabActions[] = array_merge(['action' => 'update', 'id' => $id], $this->deepClone($options));
                    return $this->deepClone($browserTabs[$id]);
                },
                'remove' => function ($id) use (&$browserTabs, &$tabActions) {
                    unset($browserTabs[$id]);
                    $tabActions[] = ['action' => 'remove', 'id' => $id];
                    return true;
                },
                'reload' => function ($id) use (&$browserTabs, &$tabActions) {
                    if (!isset($browserTabs[$id])) {
                        throw new Exception("Tab not found");
                    }
                    $tabActions[] = ['action' => 'reload', 'id' => $id];
                    return true;
                },
                'sendMessage' => function ($id, $message) use (&$sent, &$seed) {
                    $sent[] = array_merge(['id' => $id], $this->deepClone($message));
                    return isset($seed['tabReply']) ? $seed['tabReply']($id, $message) : ($message['type'] === 'TLC_RECOVERY_PREFLIGHT' ? ['shouldReload' => true] : []);
                }
            ],
            'scripting' => ['executeScript' => function () { return []; }],
            'webRequest' => ['onBeforeRequest' => $event('request')]
        ];

        $context = [
            'chrome' => $chrome,
            'TLC_CONTENT_CORE' => $this->core,
            'TLC_EXPORT_PRIVACY' => $this->exportPrivacy,
            'TLCPipelines' => ['publish' => function () { return true; }, 'message' => function () { return true; }],
            'importScripts' => function () {},
            'structuredClone' => function ($data) { return $this->deepClone($data); },
            'URL' => 'URL',
            'Date' => $seed['now'] == null ? 'Date' : $TestDate,
            'console' => 'console',
            'crypto' => 'webcrypto',
            'setTimeout' => 'setTimeout',
            'clearTimeout' => 'clearTimeout',
            'fetch' => function () { return null; }
        ];

        $backgroundJs = file_get_contents($this->extension . '/background.js');
        eval($backgroundJs);

        $send = function ($type, $tabId, $extra = []) use (&$listeners, &$seed) {
            return new Promise(function ($resolve, $reject) use (&$listeners, $type, $tabId, $extra, &$seed) {
                $timeout = null;
                if (isset($seed['responseTimeoutMs'])) {
                    $timeout = $seed['responseTimeoutMs'];
                } else {
                    $timeout = 1000;
                }
                $timer = null;
                if ($timeout > 0) {
                    $timer = time() + $timeout/1000;
                }
                if (isset($listeners['message'])) {
                    $listeners['message']([
                        'type' => $type,
                        'tabId' => $tabId,
                        ...$extra
                    ], [], function ($value) use (&$timer, $resolve, $reject) {
                        if ($timer && time() > $timer) {
                            $reject(new Exception("No response: $type"));
                        } else {
                            if (!isset($value['ok']) || !$value['ok']) {
                                $reject(new Exception($value['error'] ?? $type));
                            } else {
                                $resolve($this->deepClone($value));
                            }
                        }
                    });
                } else {
                    $reject(new Exception("No listener for message"));
                }
            });
        };

        return [
            'context' => $context,
            'send' => $send,
            'session' => &$session,
            'local' => &$local,
            'sent' => &$sent,
            'broadcasts' => &$broadcasts,
            'browserTabs' => &$browserTabs,
            'tabActions' => &$tabActions,
            'clock' => &$clock,
            'alarms' => &$alarms,
            'fireAlarm' => function ($name) use (&$listeners) {
                if (isset($listeners['alarm'])) {
                    $listeners['alarm'](['name' => $name]);
                }
                return true;
            }
        ];
    }

    private function deepClone($data) {
        return unserialize(serialize($data));
    }

    public function test_0PE_177_percentage_reaches_content_and_persists_only_after_successful_activation(): void
    {
        $w = $this->worker(['tabReply' => function () { return ['activated' => true]; }]);
        $w['send']('TLC_PLAYER_ACTION', 7, ['action' => 'set-limiter', 'enabled' => true, 'strength' => 75]);
        $this->assertEquals(75, end($w['sent'])['strength']);
        $this->assertEquals(75, $w['local']['tlc-settings']['limiterStrength']);
        $rejected = $this->worker(['local' => $w['local'], 'tabReply' => function () { return ['activated' => false, 'reason' => "AudioWorklet unavailable"]; }]);
        $rejected['send']('TLC_PLAYER_ACTION', 7, ['action' => 'set-limiter', 'enabled' => true, 'strength' => 100]);
        $this->assertEquals(75, $rejected['local']['tlc-settings']['limiterStrength']);
        $w['send']('TLC_PLAYER_ACTION', 7, ['action' => 'set-limiter', 'enabled' => true, 'thresholdDbfs' => -30]);
        $this->assertEquals(100, $w['local']['tlc-settings']['limiterStrength']);
    }

    public function test_0PE_170_worker_wake_restores_active_Embed_deadlines_without_another_navigation(): void
    {
        $w = $this->worker(['now' => 5000, 'session' => [
            'tlc-embed-7' => ['phase' => 'loading', 'startedAtMs' => 1000],
            'tlc-embed-8' => ['phase' => 'playing', 'startedAtMs' => 1000],
            'tlc-embed-9' => ['phase' => 'retry-wait', 'startedAtMs' => -100000]
        ]]);
        usleep(1000); // Wait for microtask queue
        $this->assertEquals(91000, $w['alarms']->offsetGet('tlc-embed-deadline-7')['when']);
        $this->assertFalse($w['alarms']->offsetExists('tlc-embed-deadline-8'));
        $this->assertEquals(5001, $w['alarms']->offsetGet('tlc-embed-deadline-9')['when']);
        $this->assertCount(0, $w['tabActions']);
    }

    public function test_0PE_170_restored_expired_session_terminates_cancelled_session_stays_cancelled(): void
    {
        $initial = $this->core->newEmbedSession("restart-test", "creator", 1000);
        $w = $this->worker(['now' => 95000,
            'tabs' => [['id' => 7, 'url' => "https://www.tiktok.com/embed/live/@creator"]],
            'session' => [
                'tlc-embed-7' => $initial,
                'tlc-embed-8' => array_merge($initial, ['phase' => 'cancelled'])
            ]
        ]);
        usleep(1000); // Wait for microtask queue
        $w['fireAlarm']('tlc-embed-deadline-7');
        $this->assertEquals('failed', $w['session']['tlc-embed-7']['phase']);
        $this->assertEquals('timeout', $w['session']['tlc-embed-7']['reason']);
        $this->assertFalse($w['alarms']->offsetExists('tlc-embed-deadline-7'));
        $this->assertFalse($w['alarms']->offsetExists('tlc-embed-deadline-8'));
        $w['fireAlarm']('tlc-embed-deadline-8');
        $this->assertEquals('cancelled', $w['session']['tlc-embed-8']['phase']);
        $this->assertCount(0, $w['tabActions']);
    }

    // Add more tests here following the same pattern...
}

class Promise {
    private $executor;
    
    public function __construct(callable $executor) {
        $this->executor = $executor;
    }
    
    public function then(callable $onFulfilled = null, callable $onRejected = null) {
        return $this;
    }
    
    public function catch(callable $onRejected) {
        return $this;
    }
}
?>
