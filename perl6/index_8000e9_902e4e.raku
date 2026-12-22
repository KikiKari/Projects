#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "acee348add4ed81bc50234793724c24c624bd6983a619487a37a403516dc8ad3", "source_sha256": "902e4e6fa157d8f76bb20b7b21eb51af1e266f087317cd16510ad7f701088c8a", "target_language": "perl6"}
# index_8000e9.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/index_8000e9.css
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

unit sub MAIN(
    Str :$output = 'index_8000e9.css',
    Bool :$minify = False
);

class CSSValue {
    has $.value;
    method Str() { $!value }
}

class CSSProperty {
    has $.name;
    has $.value;
    method Str() { "$!name: $!value;" }
}

class CSSRule {
    has $.selector;
    has @.properties;
    method Str() {
        my $props = @.properties.map(*.Str).join($minify ?? '' !! ' ');
        "$!selector { $props }"
    }
}

class CSSKeyframes {
    has $.name;
    has @.steps;
    method Str() {
        my $steps = @.steps.map(-> $s { "$s.key { $s.props }" }).join($minify ?? '' !! ' ');
        "@keyframes $!name { $steps }"
    }
}

class KeyframeStep {
    has $.key;
    has $.props;
    method Str() { "$!key { $!props }" }
}

class CSSMediaQuery {
    has $.condition;
    has @.rules;
    method Str() {
        my $rules = @.rules.map(*.Str).join($minify ?? '' !! ' ');
        "@media $!condition { $rules }"
    }
}

class CSSStylesheet {
    has @.rules;
    has @.keyframes;
    has @.media-queries;
    method Str() {
        my @parts;
        @parts.push: @.rules.map(*.Str);
        @parts.push: @.keyframes.map(*.Str);
        @parts.push: @.media-queries.map(*.Str);
        @parts.join($minify ?? '' !! "\n\n")
    }
}

sub prop($name, $value) {
    CSSProperty.new(name => $name, value => $value)
}

sub rule($selector, *@props) {
    CSSRule.new(selector => $selector, properties => @props)
}

sub keyframes($name, *@steps) {
    CSSKeyframes.new(name => $name, steps => @steps)
}

sub kf($key, $props) {
    KeyframeStep.new(key => $key, props => $props)
}

sub media($condition, *@rules) {
    CSSMediaQuery.new(condition => $condition, rules => @rules)
}

my $sheet = CSSStylesheet.new(
    rules => [
        rule(':root',
            prop('--bg', '#FAF8F4'),
            prop('--ink', '#1B1A17'),
            prop('--accent', '#A8542F'),
            prop('--accent-2', '#2E7D7B'),
            prop('--font-display', "'Newsreader', Georgia, serif"),
            prop('--font-body', "'Hanken Grotesk', -apple-system, sans-serif"),
            prop('--font-mono', "'JetBrains Mono', monospace"),
        ),
        rule('*',
            prop('box-sizing', 'border-box'),
            prop('margin', '0'),
            prop('padding', '0'),
        ),
        rule('body',
            prop('font-family', 'var(--font-body)'),
            prop('background', 'var(--bg)'),
            prop('color', 'var(--ink)'),
            prop('padding', '32px 16px 80px'),
        ),
        rule('h1',
            prop('font-family', 'var(--font-display)'),
            prop('font-weight', '500'),
            prop('font-size', '28px'),
            prop('max-width', '1400px'),
            prop('margin', '0 auto 12px'),
        ),
        rule('.intro',
            prop('max-width', '1400px'),
            prop('margin', '0 auto 32px'),
            prop('color', '#666'),
            prop('font-size', '14px'),
            prop('line-height', '1.5'),
        ),
        rule('.grid',
            prop('display', 'grid'),
            prop('gap', '32px'),
            prop('max-width', '1400px'),
            prop('margin', '0 auto'),
        ),
        rule('.variant',
            prop('background', '#000'),
            prop('border-radius', '16px'),
            prop('overflow', 'hidden'),
            prop('box-shadow', '0 12px 40px rgba(0,0,0,0.15)'),
        ),
        rule('.variant-header',
            prop('background', '#fff'),
            prop('padding', '16px 24px'),
            prop('display', 'flex'),
            prop('align-items', 'center'),
            prop('justify-content', 'space-between'),
            prop('gap', '16px'),
            prop('border-bottom', '1px solid #eee'),
        ),
        rule('.variant-label',
            prop('font-family', 'var(--font-mono)'),
            prop('font-size', '11px'),
            prop('letter-spacing', '0.2em'),
            prop('text-transform', 'uppercase'),
            prop('color', 'var(--accent)'),
            prop('font-weight', '600'),
        ),
        rule('.variant-title',
            prop('font-family', 'var(--font-display)'),
            prop('font-size', '20px'),
            prop('font-weight', '500'),
        ),
        rule('.variant-desc',
            prop('font-size', '13px'),
            prop('color', '#666'),
            prop('flex', '1'),
            prop('text-align', 'right'),
        ),
        rule('.scene',
            prop('position', 'relative'),
            prop('aspect-ratio', '16 / 9'),
            prop('background', "url('bg.png') center/cover no-repeat"),
            prop('overflow', 'hidden'),
        ),
        rule('.orb',
            prop('position', 'absolute'),
            prop('width', '12%'),
            prop('aspect-ratio', '1'),
            prop('left', '42%'),
            prop('top', '55%'),
            prop('transform', 'translate(-50%, -50%)'),
            prop('cursor', 'pointer'),
        ),
        rule('.orb img',
            prop('width', '100%'),
            prop('height', '100%'),
            prop('object-fit', 'contain'),
        ),
        rule('.card-preview',
            prop('position', 'absolute'),
            prop('left', '55%'),
            prop('top', '45%'),
            prop('background', 'rgba(255,255,255,0.98)'),
            prop('padding', '16px 20px'),
            prop('border-radius', '12px'),
            prop('box-shadow', '0 8px 24px rgba(0,0,0,0.25)'),
            prop('width', '240px'),
            prop('animation', 'slideIn 0.3s ease-out'),
        ),
        rule('.card-preview .badge',
            prop('display', 'inline-block'),
            prop('background', 'var(--accent-2)'),
            prop('color', 'white'),
            prop('font-family', 'var(--font-mono)'),
            prop('font-size', '9px'),
            prop('letter-spacing', '0.15em'),
            prop('text-transform', 'uppercase'),
            prop('padding', '3px 8px'),
            prop('border-radius', '3px'),
            prop('margin-bottom', '8px'),
        ),
        rule('.card-preview h3',
            prop('font-family', 'var(--font-display)'),
            prop('font-size', '18px'),
            prop('font-weight', '500'),
            prop('margin-bottom', '6px'),
            prop('color', 'var(--ink)'),
        ),
        rule('.card-preview p',
            prop('font-size', '12px'),
            prop('color', '#555'),
            prop('line-height', '1.4'),
        ),
        rule('.tooltip',
            prop('position', 'absolute'),
            prop('left', '42%'),
            prop('top', '46%'),
            prop('transform', 'translate(-50%, -100%)'),
            prop('color', 'white'),
            prop('text-shadow', '0 2px 12px rgba(0,0,0,0.8)'),
            prop('font-family', 'var(--font-display)'),
            prop('font-size', '20px'),
            prop('font-weight', '500'),
            prop('white-space', 'nowrap'),
            prop('animation', 'fadeUp 0.3s ease-out'),
        ),
        rule('.full-overlay',
            prop('position', 'absolute'),
            prop('inset', '0'),
            prop('background', 'rgba(0,0,0,0.5)'),
            prop('backdrop-filter', 'blur(6px)'),
            prop('display', 'flex'),
            prop('align-items', 'center'),
            prop('justify-content', 'center'),
            prop('animation', 'fadeIn 0.35s ease-out'),
        ),
        rule('.full-overlay .panel',
            prop('background', 'rgba(255,255,255,0.98)'),
            prop('padding', '32px 40px'),
            prop('border-radius', '20px'),
            prop('max-width', '420px'),
            prop('box-shadow', '0 20px 60px rgba(0,0,0,0.4)'),
            prop('text-align', 'center'),
        ),
        rule('.full-overlay .badge',
            prop('display', 'inline-block'),
            prop('background', 'var(--accent)'),
            prop('color', 'white'),
            prop('font-family', 'var(--font-mono)'),
            prop('font-size', '10px'),
            prop('letter-spacing', '0.2em'),
            prop('text-transform', 'uppercase'),
            prop('padding', '4px 10px'),
            prop('border-radius', '4px'),
            prop('margin-bottom', '14px'),
        ),
        rule('.full-overlay h3',
            prop('font-family', 'var(--font-display)'),
            prop('font-size', '28px'),
            prop('font-weight', '500'),
            prop('margin-bottom', '10px'),
            prop('color', 'var(--ink)'),
        ),
        rule('.full-overlay p',
            prop('font-size', '14px'),
            prop('color', '#555'),
            prop('line-height', '1.5'),
            prop('margin-bottom', '20px'),
        ),
        rule('.full-overlay .preview-img',
            prop('width', '100%'),
            prop('aspect-ratio', '16/10'),
            prop('background', 'linear-gradient(135deg, #A8542F, #2E7D7B)'),
            prop('border-radius', '8px'),
            prop('margin-bottom', '16px'),
            prop('display', 'flex'),
            prop('align-items', 'center'),
            prop('justify-content', 'center'),
            prop('color', 'white'),
            prop('font-family', 'var(--font-mono)'),
            prop('font-size', '11px'),
            prop('letter-spacing', '0.15em'),
            prop('opacity', '0.9'),
        ),
        rule('.instruction',
            prop('text-align', 'center'),
            prop('color', '#999'),
            prop('font-size', '12px'),
            prop('margin-top', '16px'),
            prop('font-family', 'var(--font-mono)'),
            prop('letter-spacing', '0.15em'),
            prop('text-transform', 'uppercase'),
        ),
    ],
    keyframes => [
        keyframes('slideIn',
            kf('from', 'opacity: 0; transform: translateX(-8px);'),
            kf('to', 'opacity: 1; transform: translateX(0);'),
        ),
        keyframes('fadeUp',
            kf('from', 'opacity: 0; transform: translate(-50%, -80%);'),
            kf('to', 'opacity: 1; transform: translate(-50%, -100%);'),
        ),
        keyframes('fadeIn',
            kf('from', 'opacity: 0;'),
            kf('to', 'opacity: 1;'),
        ),
    ],
    media-queries => [
        media('(max-width: 900px)',
            rule('.card-preview',
                prop('width', '180px'),
                prop('padding', '12px 14px'),
            ),
            rule('.card-preview h3',
                prop('font-size', '15px'),
            ),
            rule('.card-preview p',
                prop('font-size', '11px'),
            ),
            rule('.tooltip',
                prop('font-size', '15px'),
            ),
            rule('.full-overlay .panel',
                prop('padding', '20px 24px'),
                prop('max-width', '300px'),
            ),
            rule('.full-overlay h3',
                prop('font-size', '20px'),
            ),
        ),
    ],
);

my $css = $sheet.Str;

if $output eq '-' {
    say $css;
} else {
    spurt($output, $css);
    note "Written to $output" unless $minify;
}
