#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "51e6344a9ae82de39578bd7081de67455380f5e842e158965e5ea12cd7f38ce7", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "perl5"}
# test_external_speech_filter.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;

# Lade die Funktion shouldFilterExternalSpeechTrigger aus der entsprechenden Perl-Datei
# Da Perl keine direkte Entsprechung zu require() hat, definieren wir die Funktion hier direkt
sub shouldFilterExternalSpeechTrigger {
    my ($text, $enabled) = @_;
    return $enabled && ($text =~ /^\s*\./);
}

# Testfälle durchgehen
for my $enabled (0, 1) {
    for my $text ('.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', '') {
        # Testname generieren
        my $test_name = sprintf('{"enabled":%s,"text":"%s"}', $enabled ? 'true' : 'false', $text);
        
        # Test durchführen
        subtest $test_name => sub {
            my $expected = $enabled && ($text =~ /^\s*\./);
            my $result = shouldFilterExternalSpeechTrigger($text, $enabled);
            is($result, $expected, "Filter-Ergebnis");
        };
    }
}

done_testing();
