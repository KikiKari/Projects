#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "4e370023e9bb47fd014aa8db79fae30f9076e8c847e9486864a45acd0fc08984", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "perl5"}
# test_external_speech_filter.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;

# Mock the required functions from content-core.js
sub shouldFilterExternalSpeechTrigger {
    my ($text, $enabled, $prefixes) = @_;
    $prefixes //= '.';
    
    return 0 unless $enabled;
    
    my $trimmed_text = $text;
    $trimmed_text =~ s/^\s+//;
    
    for my $prefix (split //, $prefixes) {
        if (index($trimmed_text, $prefix) == 0) {
            return 1;
        }
    }
    return 0;
}

sub normalizeExternalSpeechTriggerCharacters {
    my ($text) = @_;
    
    return '.' unless defined $text;
    return '' unless length $text;
    
    # Remove everything that's not a Unicode scalar value in the range we want
    # Keep only the first 5 Unicode scalar values if they exist at start
    my @chars = split //, $text;
    my @result_chars;
    
    for my $char (@chars) {
        # Check if it's a valid Unicode scalar value character we want to keep
        # This is simplified - in JS this would be checking for valid USVs
        if (@result_chars < 5) {
            push @result_chars, $char if $char =~ /[[:^space:]"\',;\-:\!\.]/ || $char =~ /\p{Emoji}/;
        }
    }
    
    return join '', @result_chars;
}

# Main tests
for my $enabled (0, 1) {
    for my $text ('.Text', '. Text', '  .Text', "\t\n. Text", 'Normal', 'Ein Satz. Noch einer', '') {
        my $expected = $enabled && ($text =~ /^\s*\./);
        is(shouldFilterExternalSpeechTrigger($text, $enabled), $expected, 
           "Testing {enabled=>$enabled,text=>'$text'}");
    }
}

# 0PE-187: individual literal prefixes, commas and semicolons are not separators
for my $enabled (0, 1) {
    for my $text ('.Hallo', ',Hallo', '- Hallo', '  , Hallo') {
        my $expected = $enabled ? 1 : 0;
        is(shouldFilterExternalSpeechTrigger($text, $enabled, '.,-'), $expected,
           "Prefix test: $text with enabled=$enabled");
    }
    
    for my $text ('Hallo, zusammen.', 'Normal-Text', 'Hallo', '.') {
        is(shouldFilterExternalSpeechTrigger($text, $enabled, ',-'), 0,
           "Non-triggering text: $text with enabled=$enabled");
    }
    
    is(shouldFilterExternalSpeechTrigger(';Hallo', $enabled, ';'), $enabled ? 1 : 0,
       "Semicolon prefix test with enabled=$enabled");
       
    is(shouldFilterExternalSpeechTrigger('[Hallo', $enabled, '['), $enabled ? 1 : 0,
       "Bracket prefix test with enabled=$enabled");
       
    is(shouldFilterExternalSpeechTrigger('Hallo', $enabled, '['), 0,
       "Non-triggering bracket test with enabled=$enabled");
}

# 0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection
is(normalizeExternalSpeechTriggerCharacters(undef), '.', 'undefined normalization');
is(normalizeExternalSpeechTriggerCharacters(''), '', 'empty string normalization');
is(normalizeExternalSpeechTriggerCharacters('.,-;:!' ), '.,-;:', 'punctuation normalization');
is(normalizeExternalSpeechTriggerCharacters(' a1 "\'.,- '), '.,-', 'mixed text normalization');
is(normalizeExternalSpeechTriggerCharacters('😀😁😂😃😄😅'), '😀😁😂😃😄', 'emoji normalization');

is(shouldFilterExternalSpeechTrigger('😀Hallo', 1, '😀'), 1, 'emoji trigger');
is(shouldFilterExternalSpeechTrigger('.Hallo', 1, ''), 0, 'empty prefixes');
is(shouldFilterExternalSpeechTrigger('.Hallo', 1, ','), 0, 'different prefix');

done_testing();
