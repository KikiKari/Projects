#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "12369477b82529836d1e130c8a6863a7a8e4f97ee1491ec48e4ac18c24f7f1b9", "source_sha256": "9ed2bdeb80b99c649aeb5bf47416f21d76279e40bca0b04d2f75f7e1afd3a910", "target_language": "perl6"}
# index_81ff5e.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/index_81ff5e.css
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

use v6.d;

# Erzeugt index_81ff5e.css strukturell: Kommentare und Regeln werden
# als Daten aufgebaut und anschliessend serialisiert.

sub css-comment(Str $text --> Hash) {
    %( type => 'comment', text => $text );
}

sub css-rule(Str $selector, @decls --> Hash) {
    %( type => 'rule', selector => $selector, decls => @decls );
}

my @doc =
    css-comment('abstraction-provenance: {"artifact_sha256": "6c7bf507504ec73409a080d09a27627c41cdd58e5cad63094e66d411e563bbf9", "source_sha256": "81ff5e370288082827f95b7b3dc2b94ce16d7710bcedcfd099f0ea81805a7d12", "target_language": "css"}'),
    css-comment('index.html — portiert nach css'),
    css-comment('Quelle: html, Projects@secret-vault-public:secret-vault-public/index.html'),
    css-comment('Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py'),

    css-rule(':root', [
        'color-scheme' => 'light',
        '--ink'        => '#1b1c1f',
        '--muted'      => '#6c6e75',
        '--faint'      => '#9a9ca3',
        '--card'       => '#fff',
        '--line'       => '#e9eaee',
        '--accent'     => '#5b5bd6',
        '--accent2'    => '#7c5cff',
        '--ok'         => '#22a06b',
        '--err'        => '#e0533d',
        '--radius'     => '16px',
        '--shadow'     => '0 1px 2px rgba(20, 20, 40, 0.04), 0 6px 20px rgba(20, 20, 40, 0.06)',
    ]),

    css-rule('*', [
        'box-sizing' => 'border-box',
    ]),

    css-rule('body', [
        'margin'      => '0',
        'font-family' => '-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif',
        'color'       => 'var(--ink)',
        'min-height'  => '100vh',
        'background'  => "radial-gradient(1100px 560px at 100% -10%, #e8ecff 0%, rgba(232, 236, 255, 0) 55%),\nlinear-gradient(180deg, #eef1f6, #f7f7f8 42%)",
        'background-attachment' => 'fixed',
    ]),

    css-rule('.wrap', [
        'max-width' => '820px',
        'margin'    => '0 auto',
        'padding'   => '24px 18px 70px',
    ]),

    css-rule('.brand', [
        'display'       => 'flex',
        'align-items'   => 'center',
        'gap'           => '12px',
        'margin-bottom' => '4px',
    ]),

    css-rule('.mark', [
        'width'        => '32px',
        'height'       => '32px',
        'border-radius' => '9px',
        'background'   => 'linear-gradient(135deg, var(--accent), var(--accent2))',
        'box-shadow'   => '0 4px 12px rgba(91, 91, 214, 0.35)',
        'position'     => 'relative',
        'flex'         => '0 0 auto',
    ]),

    css-rule('.mark:after', [
        'content'       => '""',
        'position'      => 'absolute',
        'inset'         => '8px',
        'border-radius' => '4px',
        'border'        => '2px solid rgba(255, 255, 255, 0.92)',
    ]),

    css-rule('h1', [
        'font-size'   => '21px',
        'margin'      => '0',
        'font-weight' => '700',
    ]),

    css-rule('.sub', [
        'color'     => 'var(--muted)',
        'font-size' => '13px',
        'margin'    => '2px 0 16px',
    ]),

    css-rule('.card', [
        'background'    => 'var(--card)',
        'border'        => '1px solid var(--line)',
        'border-radius' => 'var(--radius)',
        'box-shadow'    => 'var(--shadow)',
        'padding'       => '16px',
        'margin-bottom' => '14px',
    ]),

    css-rule('.card h2', [
        'font-size' => '14px',
        'margin'    => '0 0 10px',
    ]),

    css-rule('label.lab', [
        'display'     => 'block',
        'font-size'   => '12px',
        'font-weight' => '600',
        'color'       => 'var(--muted)',
        'margin'      => '8px 0 3px',
    ]),

    css-rule("input,\ntextarea", [
        'width'       => '100%',
        'font-size'   => '13px',
        'padding'     => '8px 10px',
        'border'      => '1px solid var(--line)',
        'border-radius' => '9px',
        'font-family' => 'ui-monospace, Menlo, Consolas, monospace',
        'background'  => '#fff',
    ]),

    css-rule('textarea', [
        'min-height' => '90px',
        'white-space' => 'pre',
        'overflow'   => 'auto',
    ]),

    css-rule('.row', [
        'display'    => 'flex',
        'gap'        => '8px',
        'flex-wrap'  => 'wrap',
        'align-items' => 'center',
    ]),

    css-rule('.btn', [
        'font-size'     => '13px',
        'font-weight'   => '600',
        'padding'       => '8px 14px',
        'border'        => '1px solid var(--line)',
        'border-radius' => '10px',
        'background'    => '#fff',
        'cursor'        => 'pointer',
        'box-shadow'    => 'var(--shadow)',
        'transition'    => 'transform 0.1s',
    ]),

    css-rule('.btn:hover', [
        'transform' => 'translateY(-1px)',
    ]),

    css-rule('.btn.primary', [
        'background'    => 'linear-gradient(135deg, var(--accent), var(--accent2))',
        'color'         => '#fff',
        'border-color'  => 'transparent',
    ]),

    css-rule('.btn.sm', [
        'padding'   => '5px 9px',
        'font-size' => '12px',
    ]),

    css-rule('.msg', [
        'font-size'   => '12px',
        'margin-left' => '6px',
    ]),

    css-rule('.msg.ok', [
        'color' => 'var(--ok)',
    ]),

    css-rule('.msg.err', [
        'color' => 'var(--err)',
    ]),

    css-rule('.prov', [
        'border'        => '1px solid var(--line)',
        'border-radius' => '12px',
        'padding'       => '10px 12px',
        'margin-bottom' => '10px',
    ]),

    css-rule('.prov h3', [
        'margin'      => '0 0 6px',
        'font-size'   => '13.5px',
        'display'     => 'flex',
        'align-items' => 'center',
        'gap'         => '8px',
    ]),

    css-rule('.kv', [
        'display'             => 'grid',
        'grid-template-columns' => '180px 1fr auto',
        'gap'                 => '6px',
        'margin'              => '4px 0',
        'align-items'         => 'center',
    ]),

    css-rule('.kv input', [
        'font-size' => '12px',
        'padding'   => '5px 7px',
    ]),

    css-rule('.kv .k', [
        'color'       => 'var(--muted)',
        'font-weight' => '600',
    ]),

    css-rule('.muted', [
        'color'     => 'var(--faint)',
        'font-size' => '13px',
    ]),

    css-rule('.hide', [
        'display' => 'none',
    ]),

    css-rule('.foot', [
        'color'      => 'var(--faint)',
        'font-size'  => '11.5px',
        'text-align' => 'center',
        'margin-top' => '18px',
        'line-height' => '1.5',
    ]),

    css-rule('a', [
        'color' => 'var(--accent)',
    ]);

sub render(@doc --> Str) {
    my @blocks;

    for @doc -> %b {
        if %b<type> eq 'comment' {
            @blocks.push('/* ' ~ %b<text> ~ ' */');
            next;
        }

        my @lines = %b<selector> ~ ' {';

        for %b<decls>.list -> $d {
            my @parts = $d.value.split("\n", :keep-empty);
            my @vl;
            for @parts.kv -> $i, $p {
                @vl.push($i == 0 ?? '  ' ~ $d.key ~ ': ' ~ $p !! '    ' ~ $p);
            }
            @vl[*-1] = @vl[*-1] ~ ';';
            @lines.append(@vl);
        }

        @lines.push('}');
        @blocks.push(@lines.join("\n"));
    }

    @blocks.join("\n\n") ~ "\n";
}

sub MAIN(Str $ziel = 'index_81ff5e.css') {
    spurt $ziel, render(@doc);
}
