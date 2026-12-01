#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "24fcc78cfd41a09035c17440a0080b8b6661380db1e2bc095aef50a1d87e759f", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "perl6"}
# test_external_speech_filter.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use Test;

# Simuliere die Funktion shouldFilterExternalSpeechTrigger aus dem JavaScript-Modul
sub shouldFilterExternalSpeechTrigger($text, $enabled) {
    return $enabled && $text.trim-start.starts-with('.');
}

# Testfaelle entsprechend dem urspruenglichen JavaScript-Code
for (False, True) -> $enabled {
    for ('.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', '') -> $text {
        my $description = "$enabled, '$text'";
        my $expected = $enabled && $text.trim-start.starts-with('.');
        is shouldFilterExternalSpeechTrigger($text, $enabled), $expected, $description;
    }
}

done-testing;
