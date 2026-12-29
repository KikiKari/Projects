#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "36f9193c888658bb26b1a3a7aad055bb47f41d9f14976303c23d215b36368454", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "perl6"}
# viewer.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

unit sub MAIN(
    Str :$output = 'viewer.css',
    Bool :$minify = False
);

class CSSValue {
    has $.value;
    method Str() { $.value }
    method gist() { $.value }
}

class CSSProperty {
    has $.name;
    has $.value;
    method Str() { "$!name: $!value;" }
    method gist() { self.Str }
}

class CSSRule {
    has $.selector;
    has @.properties;
    has @.children;
    method Str() {
        my $indent = $minify ?? '' !! '  ';
        my $nl = $minify ?? '' !! "\n";
        my $props = @.properties.map({ $indent ~ $_.Str }).join($nl);
        my $children = @.children.map({ $_.Str }).join($nl);
        my $inner = ($props, $children).grep(*.chars).join($nl);
        "{$!selector} {$nl}{$inner}$nl}"
    }
    method gist() { self.Str }
}

class CSSMediaQuery {
    has $.condition;
    has @.rules;
    method Str() {
        my $nl = $minify ?? '' !! "\n";
        my $inner = @.rules.map({ $_.Str }).join($nl);
        "@media {$!condition} {$nl}{$inner}$nl}"
    }
    method gist() { self.Str }
}

class CSSKeyframes {
    has $.name;
    has @.keyframes;
    method Str() {
        my $nl = $minify ?? '' !! "\n";
        my $indent = $minify ?? '' !! '  ';
        my $frames = @.keyframes.map({ "{$indent}{$_.key} {$nl}{$indent}{$indent}{$_.props.join($nl ~ $indent ~ $indent)}$nl$indent}" }).join($nl);
        "@keyframes $!name {$nl}$frames$nl}"
    }
    method gist() { self.Str }
}

sub prop($name, $value) {
    CSSProperty.new(:$name, :value)
}

sub rule($selector, *@content) {
    my @props;
    my @children;
    for @content {
        when CSSProperty { @props.push($_) }
        when CSSRule { @children.push($_) }
        when CSSKeyframes { @children.push($_) }
        default { die "Unexpected content type: {.^name}" }
    }
    CSSRule.new(:$selector, :@props, :@children)
}

sub media($condition, *@rules) {
    CSSMediaQuery.new(:$condition, :@rules)
}

sub keyframes($name, *@frames) {
    CSSKeyframes.new(:$name, :keyframes(@frames))
}

sub frame($key, *@props) {
    { key => $key, props => @props.map(*.Str) }
}

# Build the stylesheet
my @stylesheet;

# :root variables
@stylesheet.push: rule(':root',
    prop('bg', '#0f1115'),
    prop('card', '#171a21'),
    prop('line', '#262b36'),
    prop('text', '#f2f4f8'),
    prop('muted', '#9aa3b2'),
    prop('tt', '#fe2c55'),
    prop('ok', '#22c55e'),
    prop('warn', '#f59e0b'),
    prop('color-scheme', 'dark')
);

# Light mode media query
@stylesheet.push: media('(prefers-color-scheme: light)',
    rule(':root',
        prop('bg', '#f6f7f9'),
        prop('card', '#fff'),
        prop('line', '#e3e6ea'),
        prop('text', '#16191d'),
        prop('muted', '#6b7280')
    )
);

# Universal selector
@stylesheet.push: rule('*',
    prop('box-sizing', 'border-box')
);

# Body
@stylesheet.push: rule('body',
    prop('margin', '0'),
    prop('background', 'var(--bg)'),
    prop('color', 'var(--text)'),
    prop('font', '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif')
);

# .wrap
@stylesheet.push: rule('.wrap',
    prop('max-width', '1180px'),
    prop('margin', '0 auto'),
    prop('padding', '16px')
);

# header
@stylesheet.push: rule('header',
    prop('display', 'flex'),
    prop('gap', '12px'),
    prop('align-items', 'center'),
    prop('flex-wrap', 'wrap'),
    prop('margin-bottom', '12px')
);

# h1
@stylesheet.push: rule('h1',
    prop('font-size', '17px'),
    prop('margin', '0'),
    prop('font-weight', '650')
);

# .badge
@stylesheet.push: rule('.badge',
    prop('display', 'inline-flex'),
    prop('align-items', 'center'),
    prop('gap', '6px'),
    prop('font-size', '11.5px'),
    prop('font-weight', '700'),
    prop('padding', '3px 10px'),
    prop('border-radius', '99px'),
    prop('background', '#2a2f3a'),
    prop('color', 'var(--muted)'),
    rule('.dot',
        prop('width', '6px'),
        prop('height', '6px'),
        prop('border-radius', '50%'),
        prop('background', 'currentColor')
    ),
    rule('&.live',
        prop('background', 'var(--tt)'),
        prop('color', '#fff'),
        rule('.dot',
            prop('animation', 'pulse 1.6s infinite')
        )
    )
);

# @keyframes pulse
@stylesheet.push: keyframes('pulse',
    frame('0%, 100%', prop('opacity', '1')),
    frame('50%', prop('opacity', '.25'))
);

# input, select, button
@stylesheet.push: rule('input, select, button',
    prop('font', 'inherit'),
    prop('border-radius', '8px'),
    prop('border', '1px solid var(--line)'),
    prop('background', 'var(--card)'),
    prop('color', 'var(--text)'),
    prop('padding', '9px 12px')
);

# input
@stylesheet.push: rule('input',
    prop('min-width', '220px')
);

# button
@stylesheet.push: rule('button',
    prop('cursor', 'pointer'),
    prop('font-weight', '600'),
    rule('&.primary',
        prop('background', 'var(--tt)'),
        prop('border-color', 'var(--tt)'),
        prop('color', '#fff')
    )
);

# .row
@stylesheet.push: rule('.row',
    prop('display', 'flex'),
    prop('gap', '8px'),
    prop('flex-wrap', 'wrap'),
    prop('align-items', 'center'),
    prop('margin-bottom', '10px')
);

# .grid
@stylesheet.push: rule('.grid',
    prop('display', 'grid'),
    prop('grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'),
    prop('gap', '14px')
);

# .grid responsive
@stylesheet.push: media('(max-width: 900px)',
    rule('.grid',
        prop('grid-template-columns', '1fr')
    )
);

# .card
@stylesheet.push: rule('.card',
    prop('background', 'var(--card)'),
    prop('border', '1px solid var(--line)'),
    prop('border-radius', '12px'),
    prop('padding', '14px')
);

# .player
@stylesheet.push: rule('.player',
    prop('position', 'relative'),
    prop('width', '100%'),
    prop('aspect-ratio', '9/16'),
    prop('max-height', '80vh'),
    prop('background', '#000'),
    prop('border-radius', '12px'),
    prop('overflow', 'hidden'),
    prop('border', '1px solid var(--line)'),
    rule('iframe',
        prop('position', 'absolute'),
        prop('inset', '0'),
        prop('width', '100%'),
        prop('height', '100%'),
        prop('border', '0')
    )
);

# .ph
@stylesheet.push: rule('.ph',
    prop('position', 'absolute'),
    prop('inset', '0'),
    prop('display', 'flex'),
    prop('flex-direction', 'column'),
    prop('gap', '10px'),
    prop('align-items', 'center'),
    prop('justify-content', 'center'),
    prop('color', 'var(--muted)'),
    prop('text-align', 'center'),
    prop('padding', '26px')
);

# h2
@stylesheet.push: rule('h2',
    prop('font-size', '11.5px'),
    prop('text-transform', 'uppercase'),
    prop('letter-spacing', '.05em'),
    prop('color', 'var(--muted)'),
    prop('margin', '0 0 8px'),
    prop('font-weight', '650')
);

# .meta
@stylesheet.push: rule('.meta',
    prop('color', 'var(--muted)'),
    prop('font-size', '13px')
);

# .strong
@stylesheet.push: rule('.strong',
    prop('color', 'var(--text)'),
    prop('font-weight', '600')
);

# .stream
@stylesheet.push: rule('.stream',
    prop('display', 'flex'),
    prop('gap', '10px'),
    prop('padding', '6px 0'),
    prop('border-bottom', '1px solid var(--line)'),
    prop('font-size', '13px'),
    rule('&:last-child',
        prop('border-bottom', '0')
    ),
    rule('.when',
        prop('color', 'var(--muted)'),
        prop('white-space', 'nowrap'),
        prop('font-variant-numeric', 'tabular-nums')
    ),
    rule('.t',
        prop('flex', '1'),
        prop('min-width', '0'),
        prop('overflow', 'hidden'),
        prop('text-overflow', 'ellipsis'),
        prop('white-space', 'nowrap')
    ),
    rule('&.now',
        prop('color', 'var(--tt)'),
        prop('font-weight', '650')
    )
);

# .hint
@stylesheet.push: rule('.hint',
    prop('font-size', '12.5px'),
    prop('color', 'var(--muted)'),
    prop('line-height', '1.45'),
    prop('margin-top', '10px')
);

# a
@stylesheet.push: rule('a',
    prop('color', 'var(--tt)'),
    rule('&:hover',
        prop('text-decoration', 'underline')
    )
);

# code
@stylesheet.push: rule('code',
    prop('background', 'rgba(127, 127, 127, .15)'),
    prop('padding', '1px 5px'),
    prop('border-radius', '4px'),
    prop('font-size', '12.5px'),
    prop('font-family', 'ui-monospace, SFMono-Regular, Menlo, monospace')
);

# Render and write
my $css = @stylesheet.map(*.Str).join($minify ?? '' !! "\n\n");

spurt($output, $css, :enc<utf8>);

say "Generated $output ({$css.chars} chars)";
