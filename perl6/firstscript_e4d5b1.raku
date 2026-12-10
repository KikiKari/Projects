#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "29886192b60b35660592746e0e75e2227ab6d439f33885abeb6897a327838851", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "perl6"}
# firstscript.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

use v6;

# Serialisiert eine Liste von Regeln (Selector + Deklarationen) zu CSS-Text.
sub render-rules(@rules --> Str) {
    my @blocks;
    for @rules -> %rule {
        my @decls = %rule<decls>.map: -> @pair {
            '  ' ~ @pair[0] ~ ': ' ~ @pair[1] ~ ';'
        };
        @blocks.push(%rule<selector> ~ " \{\n" ~ @decls.join("\n") ~ "\n\}");
    }
    return @blocks.join("\n\n");
}

sub MAIN(Str $outfile = 'firstscript.css') {
    # Kopfkommentare des Dokuments
    my @comments =
        '/* abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"} */',
        '/* firstscript.html — portiert nach css */',
        '/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html */',
        '/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html */',
        '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */';

    # Regelwerk: jeder Eintrag ist ein Selektor mit geordneten Deklarationen
    my @rules =
        {
            selector => 'body',
            decls    => [ ['margin', '0'], ['padding', '0'], ['font-family', 'sans-serif'] ],
        },
        {
            selector => '.header-wrapper',
            decls    => [ ['role', 'banner'] ],
        },
        {
            selector => '.header',
            decls    => [
                ['display', 'flex'],
                ['justify-content', 'space-between'],
                ['align-items', 'center'],
                ['padding', '10px'],
            ],
        },
        {
            selector => '.headertitle a',
            decls    => [ ['text-decoration', 'none'], ['color', 'inherit'] ],
        },
        {
            selector => '.rel',
            decls    => [ ['role', 'navigation'], ['aria-label', 'related navigation'] ],
        },
        {
            selector => '.content-wrapper',
            decls    => [ ['display', 'flex'] ],
        },
        {
            selector => '.content',
            decls    => [ ['display', 'flex'] ],
        },
        {
            selector => '.sidebar',
            decls    => [ ['width', '250px'], ['padding', '20px'] ],
        },
        {
            selector => '.sidebar h3',
            decls    => [ ['margin-top', '1.5em'] ],
        },
        {
            selector => '.sidebar ul',
            decls    => [ ['list-style-type', 'none'], ['padding-left', '0'] ],
        },
        {
            selector => '.sidebar li',
            decls    => [ ['margin-bottom', '5px'] ],
        },
        {
            selector => '.sidebar .toctree-l1 a',
            decls    => [ ['text-decoration', 'none'] ],
        },
        {
            selector => '.sidebar .toctree-l1.current a',
            decls    => [ ['font-weight', 'bold'] ],
        },
        {
            selector => '.sidebar .caption',
            decls    => [
                ['role', 'heading'],
                ['font-weight', 'bold'],
                ['margin-top', '20px'],
            ],
        },
        {
            selector => '.search',
            decls    => [ ['margin-top', '10px'] ],
        },
        {
            selector => '.search input[type="text"]',
            decls    => [ ['width', '100%'], ['box-sizing', 'border-box'] ],
        },
        {
            selector => '.document',
            decls    => [ ['flex-grow', '1'], ['padding', '20px'] ],
        },
        {
            selector => '.documentwrapper',
            decls    => [ ['display', 'flex'] ],
        },
        {
            selector => '.bodywrapper',
            decls    => [ ['flex-grow', '1'] ],
        },
        {
            selector => '.body',
            decls    => [ ['role', 'main'] ],
        },
        {
            selector => '.section',
            decls    => [ ['margin-bottom', '30px'] ],
        },
        {
            selector => '.section h1',
            decls    => [ ['border-bottom', '1px solid #ccc'], ['padding-bottom', '10px'] ],
        },
        {
            selector => '.highlight-default',
            decls    => [
                ['background-color', '#f5f5f5'],
                ['padding', '10px'],
                ['overflow-x', 'auto'],
            ],
        },
        {
            selector => '.highlight pre',
            decls    => [ ['margin', '0'], ['white-space', 'pre'] ],
        },
        {
            selector => '.footer-wrapper',
            decls    => [ ['clear', 'both'] ],
        },
        {
            selector => '.footer',
            decls    => [
                ['display', 'flex'],
                ['justify-content', 'space-between'],
                ['align-items', 'center'],
                ['padding', '10px'],
                ['border-top', '1px solid #ccc'],
            ],
        },
        {
            selector => '.footer .left',
            decls    => [ ['flex', '1'] ],
        },
        {
            selector => '.footer .right',
            decls    => [ ['flex', '1'], ['text-align', 'right'] ],
        },
        {
            selector => '.clearer',
            decls    => [ ['clear', 'both'] ],
        };

    my $css = @comments.join("\n") ~ "\n\n" ~ render-rules(@rules) ~ "\n";
    spurt $outfile, $css;
}
