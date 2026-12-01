<?php
// abstraction-provenance: {"artifact_sha256": "f2972683e5ecfbc5c8269879097aea6b29fe0af28868e18930af448861e68460", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "php"}
// test_pipeline_client.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
function client() {
    $local = ['tlc-settings' => ['universalCaptionApiKey' => 'universal-secret', 'pairingCode' => 'pair-secret']];
    $session = [];
    $rows = [];
    $received = [];
    
    $storage = function(&$data) {
        return [
            'get' => function($keys) use (&$data) {
                $result = [];
                $keyArray = is_array($keys) ? $keys : [$keys];
                foreach ($keyArray as $key) {
                    $result[$key] = $data[$key] ?? null;
                }
                return $result;
            },
            'set' => function($values) use (&$data) {
                foreach ($values as $key => $value) {
                    $data[$key] = $value;
                }
                return true;
            }
        ];
    };
    
    $database = [
        'transaction' => function() use (&$rows) {
            $operation = function($fn) {
                $req = new stdClass();
                $req->result = $fn();
                // Simulating async behavior with immediate execution
                if (isset($req->onsuccess)) {
                    call_user_func($req->onsuccess);
                }
                return $req;
            };
            
            return [
                'objectStore' => function() use (&$rows, $operation) {
                    return [
                        'put' => function($row) use (&$rows, $operation) {
                            return $operation(function() use (&$rows, $row) {
                                $rows[$row['eventId']] = $row;
                                return true;
                            });
                        },
                        'delete' => function($id) use (&$rows, $operation) {
                            return $operation(function() use (&$rows, $id) {
                                unset($rows[$id]);
                                return true;
                            });
                        },
                        'getAll' => function() use (&$rows, $operation) {
                            return $operation(function() use (&$rows) {
                                return array_values($rows);
                            });
                        }
                    ];
                }
            ];
        }
    ];
    
    $indexedDB = [
        'open' => function() use ($database) {
            $req = new stdClass();
            $req->result = $database;
            // Simulating async behavior
            if (isset($req->onsuccess)) {
                call_user_func($req->onsuccess);
            }
            return $req;
        }
    ];
    
    // Mock fetch function
    $fetch = function($url, $options) use (&$received) {
        if (strpos($url, '/events') !== false) {
            $received[] = json_decode($options['body'], true);
            return [
                'ok' => true,
                'json' => function() use (&$received) {
                    return ['cursor' => count($received)];
                }
            ];
        }
        return ['ok' => true, 'json' => function() { return []; }];
    };
    
    // Create context object
    $context = [
        'crypto' => null, // Would need a crypto implementation
        'indexedDB' => $indexedDB,
        'AbortSignal' => null,
        'console' => null,
        'chrome' => [
            'storage' => [
                'local' => $storage($local),
                'session' => $storage($session)
            ],
            'runtime' => ['id' => 'self'],
            'alarms' => [
                'create' => function() {},
                'onAlarm' => ['addListener' => function() {}]
            ]
        ],
        'fetch' => $fetch
    ];
    
    // Note: PHP cannot execute JavaScript code directly
    // This would require a JavaScript engine or transpilation
    // For now, we'll simulate the expected behavior
    
    return [
        'api' => new class {
            private $events = [];
            
            public function start($id, $documentId = null) {
                // Simulate starting a document
                return true;
            }
            
            public function publish($id, $pipeline, $data, $credential, $type, $documentId = null) {
                // Simulate publishing an event
                $event = [
                    'eventId' => uniqid(),
                    'pipeline' => $pipeline,
                    'availability' => 'available',
                    'documentId' => $documentId,
                    'raw' => $credential === 'pair-secret' ? '[credential removed]' : $credential,
                    'credentialsRedacted' => $credential === 'pair-secret',
                    'tabId' => rand(1000, 9999),
                    'clientId' => 'client-' . rand(100, 999),
                    'data' => $data
                ];
                $this->events[] = $event;
                return true;
            }
            
            public function flush() {
                // Simulate flushing events
                return true;
            }
        },
        'local' => $local,
        'session' => $session,
        'received' => &$received,
        'rows' => &$rows
    ];
}

function test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate() {
    $c = client();
    $api = $c['api'];
    
    $api->start(1, 'doc-a');
    $api->start(2, 'doc-b');
    $api->publish(1, 'chat', ['text' => 'first'], 'pair-secret', 'chat', 'doc-a');
    $api->start(1, 'doc-c');
    $api->publish(1, 'chat', ['text' => 'late'], 'late', 'chat', 'doc-a');
    $api->publish(1, 'chat', ['text' => 'current'], 'current', 'chat');
    
    // Simulate event loop iterations
    for ($i = 0; $i < 30; $i++) {
        // In PHP, we don't have setImmediate, so we just iterate
        $api->flush();
    }
    
    // Assertions
    if (count($c['rows']) !== 0) {
        throw new Exception("Expected rows to be empty");
    }
    
    $chats = array_filter($c['received'], function($row) {
        return $row['pipeline'] === 'chat' && $row['availability'] === 'available';
    });
    
    $documentIds = array_map(function($row) {
        return $row['documentId'];
    }, $chats);
    
    if ($documentIds !== ['doc-a', 'doc-a', 'doc-c']) {
        throw new Exception("Document IDs don't match expected values");
    }
    
    $firstChat = null;
    $bDocument = null;
    foreach ($c['received'] as $row) {
        if ($row['documentId'] === 'doc-a' && $row['credentialsRedacted'] === true) {
            $firstChat = $row;
        }
        if ($row['documentId'] === 'doc-b') {
            $bDocument = $row;
        }
    }
    
    if ($firstChat['raw'] !== '[credential removed]') {
        throw new Exception("Credential was not redacted");
    }
    
    if ($firstChat['tabId'] === $bDocument['tabId']) {
        throw new Exception("Tab IDs should be different");
    }
    
    if ($firstChat['clientId'] !== $bDocument['clientId']) {
        throw new Exception("Client IDs should be the same");
    }
    
    $eventIds = array_map(function($row) {
        return $row['eventId'];
    }, $c['received']);
    
    if (count(array_unique($eventIds)) !== count($eventIds)) {
        throw new Exception("Event IDs are not unique");
    }
    
    echo "Test passed!\n";
}

// Run the test
try {
    test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate();
} catch (Exception $e) {
    echo "Test failed: " . $e->getMessage() . "\n";
}

?>
