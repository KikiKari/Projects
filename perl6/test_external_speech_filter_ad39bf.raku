#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "85feb233be43f3bdcc63eb1f53ab086c74b772c449855450efad4833363acf40", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "perl6"}
# test_external_speech_filter.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use Test;

sub normalize($value) {
    return '.' unless $value.defined;

    my @selected;
    for $value.ords -> $codepoint {
        my $character = $codepoint.chr;
        if $character eq any(<. , - ; :>) || $character ~~ /<:So>/ {
            @selected.push($character);
            last if @selected.elems == 5;
        }
    }

    @selected.join
}

sub filter($text, $enabled, $triggers = '.') {
    return False unless $enabled;

    my $trimmed = $text.trim-leading;
    so $triggers.ords.first(
        -> $codepoint { $trimmed.starts-with($codepoint.chr) },
        :k
    ).defined
}

for False, True -> $enabled {
    for '.Text', '. Text', '  .Text', "\t\n. Text", 'Normal',
        'Ein Satz. Noch einer', '' -> $text {
        is filter($text, $enabled),
            ($enabled && $text.trim-leading.starts-with('.')),
            "enabled=$enabled, text={ $text.raku }";
    }
}

subtest '0PE-187: individual literal prefixes, commas and semicolons are not separators' => {
    for False, True -> $enabled {
        for '.Hallo', ',Hallo', '- Hallo', '  , Hallo' -> $text {
            is filter($text, $enabled, '.,-'), $enabled;
        }

        for 'Hallo, zusammen.', 'Normal-Text', 'Hallo', '.' -> $text {
            is filter($text, $enabled, ',-'), False;
        }

        is filter(';Hallo', $enabled, ';'), $enabled;
        is filter('[Hallo', $enabled, '['), $enabled;
        is filter('Hallo', $enabled, '['), False;
    }
};

subtest '0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection' => {
    is normalize(Nil), '.';
    is normalize(''), '';
    is normalize('.,-;:!'), '.,-;:';
    is normalize(q[ a1 "'.,- ]), '.,-';
    is normalize('😀😁😂😃😄😅'), '😀😁😂😃😄';
    is filter('😀Hallo', True, '😀'), True;
    is filter('.Hallo', True, ''), False;
    is filter('.Hallo', True, ','), False;
};

done-testing;
