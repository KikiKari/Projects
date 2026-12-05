#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "098cfbe8ba46a3b1f3412e08efa22cad613ac0fc7e8488de66236825effbf40a", "source_sha256": "18d15a289b831c9da96c808e0cc1de4dae7bf3dfc35a804a239a992cd82cde89", "target_language": "perl6"}
# index_57e3e2.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/index_57e3e2.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use v6;

# Erzeugt das CSS-Dokument index_57e3e2.css aus einer Regelstruktur.
# Aufruf: raku index_57e3e2.raku [ausgabedatei]

my @header =
    'abstraction-provenance: {"artifact_sha256": "a05439af4536c91ed01734c3151c3870ffe206fc2433d74fe3db29d4666579ca", "source_sha256": "57e3e28b7c96948ea289f7d9401b6d0bf990d118129de570394784d35e23cf4c", "target_language": "css"}',
    'index.html — portiert nach css',
    'Quelle: html, Projects@tagesstatus-live-public:tagesstatus-live-public/index.html',
    'Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py';

my @rules;

sub r(Str $selector, *@decls, :$comment) {
    @rules.push({
        selector => $selector,
        comment  => ($comment // ''),
        decls    => @decls.List,
    });
}

r(':root',
    'color-scheme' => 'light',
);

r('*',
    'box-sizing' => 'border-box',
);

r('body',
    'margin'      => '0',
    'font-family' => '-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif',
    'background'  => '#f7f7f5',
    'color'       => '#1d1c1a',
);

r('.wrap',
    'max-width' => '880px',
    'margin'    => '0 auto',
    'padding'   => '20px 16px 60px',
);

r('h1',
    'font-size' => '22px',
    'margin'    => '0 0 2px',
);

r('.sub',
    'color'         => '#6b6a66',
    'font-size'     => '13px',
    'margin-bottom' => '16px',
);

r('.bar',
    'display'       => 'flex',
    'gap'           => '10px',
    'align-items'   => 'center',
    'margin-bottom' => '16px',
    'flex-wrap'     => 'wrap',
);

r('button',
    'font-size'     => '13px',
    'font-weight'   => '600',
    'padding'       => '7px 13px',
    'border'        => '1px solid #d9d8d3',
    'border-radius' => '8px',
    'background'    => '#fff',
    'cursor'        => 'pointer',
);

r('button:hover',
    'background' => '#f2f1ec',
);

r('button.primary',
    'background'   => '#1d1c1a',
    'color'        => '#fff',
    'border-color' => '#1d1c1a',
);

r('.note',
    'background'    => '#fffdf4',
    'border'        => '1px solid #f0e9c8',
    'border-radius' => '10px',
    'padding'       => '12px 14px',
    'font-size'     => '13px',
    'color'         => '#4a4734',
    'margin-bottom' => '16px',
    'line-height'   => '1.5',
);

r('.section',
    'background'    => '#fff',
    'border'        => '1px solid #e8e7e3',
    'border-radius' => '12px',
    'margin-bottom' => '14px',
    'overflow'      => 'hidden',
);

r('.section > h2',
    'font-size'     => '15px',
    'margin'        => '0',
    'padding'       => '13px 16px',
    'border-bottom' => '1px solid #efeee9',
    'display'       => 'flex',
    'align-items'   => 'center',
    'gap'           => '9px',
);

r('.section > h2 .badge',
    'margin-left'   => 'auto',
    'font-size'     => '12px',
    'font-weight'   => '600',
    'background'    => '#efeee9',
    'color'         => '#5a5852',
    'padding'       => '2px 9px',
    'border-radius' => '20px',
);

r('.body',
    'padding'   => '8px 16px 14px',
    'font-size' => '14px',
);

r('.muted',
    'color' => '#8a8884',
);

r('.err',
    'color' => '#c0392b',
);

r('.kv',
    'display'         => 'flex',
    'justify-content' => 'space-between',
    'padding'         => '4px 0',
    'border-bottom'   => '1px solid #f4f3ee',
);

r('.kv:last-child',
    'border' => 'none',
);

r('.kv .k',
    'color' => '#6b6a66',
);

r('.kv .v',
    'font-weight' => '600',
);

r('a',
    'color'           => '#2b5cc4',
    'text-decoration' => 'none',
);

r('a:hover',
    'text-decoration' => 'underline',
);

# settings modal
r('.modal',
    'position'        => 'fixed',
    'inset'           => '0',
    'background'      => 'rgba(0, 0, 0, .35)',
    'display'         => 'none',
    'align-items'     => 'flex-start',
    'justify-content' => 'center',
    'padding'         => '40px 16px',
    'overflow'        => 'auto',
    comment           => 'settings modal',
);

r('.modal.open',
    'display' => 'flex',
);

r('.card',
    'background'    => '#fff',
    'border-radius' => '14px',
    'max-width'     => '560px',
    'width'         => '100%',
    'padding'       => '20px',
);

r('.card h3',
    'margin'    => '0 0 4px',
    'font-size' => '17px',
);

r('.card p.hint',
    'margin'    => '0 0 16px',
    'font-size' => '12px',
    'color'     => '#8a8884',
);

r('.field',
    'margin-bottom' => '12px',
);

r('.field label',
    'display'       => 'block',
    'font-size'     => '12px',
    'font-weight'   => '600',
    'color'         => '#5a5852',
    'margin-bottom' => '3px',
);

r('.field input',
    'width'         => '100%',
    'font-size'     => '13px',
    'padding'       => '7px 9px',
    'border'        => '1px solid #d9d8d3',
    'border-radius' => '7px',
    'font-family'   => 'ui-monospace, Menlo, monospace',
);

r('.field .desc',
    'font-size' => '11px',
    'color'     => '#a8a6a1',
    'margin-top' => '2px',
);

r('.actions',
    'display'         => 'flex',
    'gap'             => '10px',
    'justify-content' => 'flex-end',
    'margin-top'      => '8px',
);

r('.warn',
    'background'    => '#fdf3f3',
    'border'        => '1px solid #f3d9d9',
    'color'         => '#9a3b3b',
    'border-radius' => '8px',
    'padding'       => '10px 12px',
    'font-size'     => '12px',
    'margin-bottom' => '14px',
);

sub render-css(--> Str) {
    my @out;

    for @header -> $c {
        @out.push("/* $c */");
    }
    @out.push('');

    for @rules -> %rule {
        my $c = %rule<comment>;
        @out.push("/* $c */") if $c.chars;

        @out.push(%rule<selector> ~ ' {');
        for %rule<decls>.List -> $d {
            @out.push('  ' ~ $d.key ~ ': ' ~ $d.value ~ ';');
        }
        @out.push('}');
        @out.push('');
    }

    my $css = @out.join("\n");
    $css = $css.subst(/ \n+ $ /, '');
    return $css ~ "\n";
}

sub MAIN(Str $out = 'index_57e3e2.css') {
    spurt $out, render-css();
}
