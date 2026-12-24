#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "851d4c89bd05e58fdb3fa25ff116ad61270d0ece0e38fe41e7374003679ebc6a", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "perl6"}
# TikTok-Live-Viewer.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

sub css-rule($selector, *@declarations) {
    {
        type         => 'rule',
        selector     => $selector,
        declarations => [@declarations],
    }
}

sub css-block($header, *@children) {
    {
        type     => 'block',
        header   => $header,
        children => [@children],
    }
}

sub render-node($node, $level = 0) {
    my $pad = '  ' x $level;

    if $node<type> eq 'rule' {
        my @lines = ["$pad{$node<selector>} \{"];
        for $node<declarations>.list -> $declaration {
            @lines.push("$pad  {$declaration.key}: {$declaration.value};");
        }
        @lines.push("$pad\}");
        return @lines.join("\n");
    }

    my @lines = ["$pad{$node<header>} \{"];
    for $node<children>.list -> $child {
        @lines.push(render-node($child, $level + 1));
    }
    @lines.push("$pad\}");
    return @lines.join("\n");
}

my @document = (
    css-rule(':root',
        '--bg'    => '#0f1115',
        '--card'  => '#171a21',
        '--line'  => '#262b36',
        '--text'  => '#f2f4f8',
        '--muted' => '#9aa3b2',
        '--tt'    => '#fe2c55',
        '--ok'    => '#22c55e',
        '--warn'  => '#f59e0b',
        'color-scheme' => 'dark',
    ),

    css-block('@media (prefers-color-scheme: light)',
        css-rule(':root',
            '--bg'    => '#f6f7f9',
            '--card'  => '#fff',
            '--line'  => '#e3e6ea',
            '--text'  => '#16191d',
            '--muted' => '#6b7280',
        ),
    ),

    css-rule('*',
        'box-sizing' => 'border-box',
    ),

    css-rule('body',
        'margin'     => '0',
        'background' => 'var(--bg)',
        'color'      => 'var(--text)',
        'font'       => '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
    ),

    css-rule('.wrap',
        'max-width' => '1180px',
        'margin'    => '0 auto',
        'padding'   => '16px',
    ),

    css-rule('header',
        'display'       => 'flex',
        'gap'           => '12px',
        'align-items'   => 'center',
        'flex-wrap'     => 'wrap',
        'margin-bottom' => '12px',
    ),

    css-rule('h1',
        'font-size'   => '17px',
        'margin'      => '0',
        'font-weight' => '650',
    ),

    css-rule('.badge',
        'display'       => 'inline-flex',
        'align-items'   => 'center',
        'gap'           => '6px',
        'font-size'     => '11.5px',
        'font-weight'   => '700',
        'padding'       => '3px 10px',
        'border-radius' => '99px',
        'background'    => '#2a2f3a',
        'color'         => 'var(--muted)',
    ),

    css-rule('.badge.live',
        'background' => 'var(--tt)',
        'color'      => '#fff',
    ),

    css-rule('.badge .dot',
        'width'         => '6px',
        'height'        => '6px',
        'border-radius' => '50%',
        'background'    => 'currentColor',
    ),

    css-rule('.badge.live .dot',
        'animation' => 'pulse 1.6s infinite',
    ),

    css-block('@keyframes pulse',
        css-rule('0%, 100%',
            'opacity' => '1',
        ),
        css-rule('50%',
            'opacity' => '.25',
        ),
    ),

    css-rule('input, select, button',
        'font'         => 'inherit',
        'border-radius' => '8px',
        'border'       => '1px solid var(--line)',
        'background'   => 'var(--card)',
        'color'        => 'var(--text)',
        'padding'      => '9px 12px',
    ),

    css-rule('input',
        'min-width' => '220px',
    ),

    css-rule('button',
        'cursor'      => 'pointer',
        'font-weight' => '600',
    ),

    css-rule('button.primary',
        'background'  => 'var(--tt)',
        'border-color' => 'var(--tt)',
        'color'       => '#fff',
    ),

    css-rule('.row',
        'display'       => 'flex',
        'gap'           => '8px',
        'flex-wrap'     => 'wrap',
        'align-items'   => 'center',
        'margin-bottom' => '10px',
    ),

    css-rule('.grid',
        'display'               => 'grid',
        'grid-template-columns' => 'minmax(0, 2fr) minmax(280px, 1fr)',
        'gap'                   => '14px',
    ),

    css-block('@media (max-width: 900px)',
        css-rule('.grid',
            'grid-template-columns' => '1fr',
        ),
    ),

    css-rule('.card',
        'background'    => 'var(--card)',
        'border'        => '1px solid var(--line)',
        'border-radius' => '12px',
        'padding'       => '14px',
    ),

    css-rule('.player',
        'position'      => 'relative',
        'width'         => '100%',
        'aspect-ratio'  => '9/16',
        'max-height'    => '80vh',
        'background'    => '#000',
        'border-radius' => '12px',
        'overflow'      => 'hidden',
        'border'        => '1px solid var(--line)',
    ),

    css-rule('.player iframe',
        'position' => 'absolute',
        'inset'    => '0',
        'width'    => '100%',
        'height'   => '100%',
        'border'   => '0',
    ),

    css-rule('.ph',
        'position'        => 'absolute',
        'inset'           => '0',
        'display'         => 'flex',
        'flex-direction'  => 'column',
        'gap'             => '10px',
        'align-items'     => 'center',
        'justify-content' => 'center',
        'color'           => 'var(--muted)',
        'text-align'      => 'center',
        'padding'         => '26px',
    ),

    css-rule('h2',
        'font-size'      => '11.5px',
        'text-transform' => 'uppercase',
        'letter-spacing' => '.05em',
        'color'          => 'var(--muted)',
        'margin'         => '0 0 8px',
        'font-weight'    => '650',
    ),

    css-rule('.meta',
        'color'     => 'var(--muted)',
        'font-size' => '13px',
    ),

    css-rule('.strong',
        'color'       => 'var(--text)',
        'font-weight' => '600',
    ),

    css-rule('.stream',
        'display'       => 'flex',
        'gap'           => '10px',
        'padding'       => '6px 0',
        'border-bottom' => '1px solid var(--line)',
        'font-size'     => '13px',
    ),

    css-rule('.stream:last-child',
        'border-bottom' => '0',
    ),

    css-rule('.stream .when',
        'color'               => 'var(--muted)',
        'white-space'         => 'nowrap',
        'font-variant-numeric' => 'tabular-nums',
    ),

    css-rule('.stream .t',
        'flex'           => '1',
        'min-width'      => '0',
        'overflow'       => 'hidden',
        'text-overflow'  => 'ellipsis',
        'white-space'    => 'nowrap',
    ),

    css-rule('.stream.now',
        'color'       => 'var(--tt)',
        'font-weight' => '650',
    ),

    css-rule('.hint',
        'font-size'     => '12.5px',
        'color'         => 'var(--muted)',
        'line-height'   => '1.45',
        'margin-top'    => '10px',
    ),

    css-rule('a',
        'color' => 'var(--tt)',
    ),

    css-rule('a:hover',
        'text-decoration' => 'underline',
    ),

    css-rule('code',
        'background'    => 'rgba(127, 127, 127, .15)',
        'padding'       => '1px 5px',
        'border-radius' => '4px',
        'font-size'     => '12.5px',
        'font-family'   => 'ui-monospace, SFMono-Regular, Menlo, monospace',
    ),
);

if @*ARGS.elems != 1 {
    die "Usage: raku TikTok-Live-Viewer.raku <output-file>\n";
}

my @comments = (
    '/* abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"} */',
    '/* TikTok-Live-Viewer.html — portiert nach css */',
    '/* Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html */',
    '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */',
);

my $css = @comments.join("\n")
    ~ "\n\n"
    ~ @document.map({ render-node($_) }).join("\n\n")
    ~ "\n";

spurt(@*ARGS[0], $css);
