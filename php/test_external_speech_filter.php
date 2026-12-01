<?php
// abstraction-provenance: {"artifact_sha256": "b0474eda3709d3eb33b2f924645da011a0fe3f32b1ae5a5ba0203bda17d616b6", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "php"}
// test_external_speech_filter.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
require_once 'vendor/autoload.php';
require_once '../browser-extension/content-core.php';

// Helper function to mimic node:test behavior
function run_test($name, $callback) {
    try {
        $callback();
        echo "✓ $name\n";
    } catch (Exception $e) {
        echo "✗ $name: " . $e->getMessage() . "\n";
    }
}

// Test cases from the original JavaScript file
foreach ([false, true] as $enabled) {
    foreach (['.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', ''] as $text) {
        $test_name = json_encode(['enabled' => $enabled, 'text' => $text]);
        run_test($test_name, function() use ($text, $enabled) {
            $expected = $enabled && ltrim($text) !== '' && strpos(ltrim($text), '.') === 0;
            $actual = shouldFilterExternalSpeechTrigger($text, $enabled);
            if ($actual !== $expected) {
                throw new Exception("Expected $expected, got $actual");
            }
        });
    }
}

run_test('0PE-187: individual literal prefixes, commas and semicolons are not separators', function() {
    foreach ([false, true] as $enabled) {
        foreach (['.Hallo', ',Hallo', '- Hallo', '  , Hallo'] as $text) {
            $actual = shouldFilterExternalSpeechTrigger($text, $enabled, '.,-');
            $expected = $enabled;
            if ($actual !== $expected) {
                throw new Exception("For text '$text' with enabled=$enabled, expected $expected, got $actual");
            }
        }
        
        foreach (['Hallo, zusammen.', 'Normal-Text', 'Hallo', '.'] as $text) {
            $actual = shouldFilterExternalSpeechTrigger($text, $enabled, ',-');
            $expected = false;
            if ($actual !== $expected) {
                throw new Exception("For text '$text' with enabled=$enabled, expected $expected, got $actual");
            }
        }
        
        $actual = shouldFilterExternalSpeechTrigger(';Hallo', $enabled, ';');
        $expected = $enabled;
        if ($actual !== $expected) {
            throw new Exception("For ';Hallo' with enabled=$enabled, expected $expected, got $actual");
        }
        
        $actual = shouldFilterExternalSpeechTrigger('[Hallo', $enabled, '[');
        $expected = $enabled;
        if ($actual !== $expected) {
            throw new Exception("For '[Hallo' with enabled=$enabled, expected $expected, got $actual");
        }
        
        $actual = shouldFilterExternalSpeechTrigger('Hallo', $enabled, '[');
        $expected = false;
        if ($actual !== $expected) {
            throw new Exception("For 'Hallo' with enabled=$enabled, expected $expected, got $actual");
        }
    }
});

run_test('0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection', function() {
    $tests = [
        [null, '.'],
        ['', ''],
        ['.,-;:!', '.,-;:'],
        [' a1 "\'.,- ', '.,-'],
        ['😀😁😂😃😄😅', '😀😁😂😃😄']
    ];
    
    foreach ($tests as [$input, $expected]) {
        $actual = normalizeExternalSpeechTriggerCharacters($input);
        if ($actual !== $expected) {
            throw new Exception("normalizeExternalSpeechTriggerCharacters('$input'): expected '$expected', got '$actual'");
        }
    }
    
    $actual = shouldFilterExternalSpeechTrigger('😀Hallo', true, '😀');
    $expected = true;
    if ($actual !== $expected) {
        throw new Exception("shouldFilterExternalSpeechTrigger('😀Hallo', true, '😀'): expected $expected, got $actual");
    }
    
    $actual = shouldFilterExternalSpeechTrigger('.Hallo', true, '');
    $expected = false;
    if ($actual !== $expected) {
        throw new Exception("shouldFilterExternalSpeechTrigger('.Hallo', true, ''): expected $expected, got $actual");
    }
    
    $actual = shouldFilterExternalSpeechTrigger('.Hallo', true, ',');
    $expected = false;
    if ($actual !== $expected) {
        throw new Exception("shouldFilterExternalSpeechTrigger('.Hallo', true, ','): expected $expected, got $actual");
    }
});

?>
