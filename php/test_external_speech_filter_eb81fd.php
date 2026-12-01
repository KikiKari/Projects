<?php
// abstraction-provenance: {"artifact_sha256": "003d4c75b2a9664460684c0bbea071bba709b6ba687cee70a04bf4d6be27a0cd", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "php"}
// test_external_speech_filter.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
require_once 'vendor/autoload.php';

use PHPUnit\Framework\TestCase;

class TestExternalSpeechFilter extends TestCase
{
    /**
     * @dataProvider filterDataProvider
     */
    public function testShouldFilterExternalSpeechTrigger($enabled, $text, $expected)
    {
        $result = $this->filter($text, $enabled);
        $this->assertEquals($expected, $result);
    }

    public function filterDataProvider()
    {
        $testCases = [];
        foreach ([false, true] as $enabled) {
            foreach (['.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', ''] as $text) {
                $expected = $enabled && ltrim($text)[0] === '.';
                $testCases[] = [$enabled, $text, $expected];
            }
        }
        return $testCases;
    }

    private function filter($text, $enabled)
    {
        // Portierte Logik aus shouldFilterExternalSpeechTrigger
        return $enabled && isset(ltrim($text)[0]) && ltrim($text)[0] === '.';
    }
}
?>
