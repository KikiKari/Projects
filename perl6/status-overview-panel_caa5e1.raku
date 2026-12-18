#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "33cef62c1da5d9f0dc1e90e6b65e19f7b4096aeb4be8eabf428abd50d317f1cf", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "perl6"}
# status-overview-panel.css — portiert nach perl6
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

use v6;

my @blocks =
    [
        [
            { selector => '.overview-row', decls => [
                'display'               => 'grid',
                'grid-template-columns' => '24px minmax(0,1fr) 11px 22px auto',
                'gap'                   => '7px',
                'align-items'           => 'center',
                'margin'                => '6px 0',
            ] },
            { selector => '.overview-row input', decls => [
                'min-width' => '0',
                'width'     => '100%',
            ] },
            { selector => '.overview-state', decls => [
                'width'         => '11px',
                'height'        => '11px',
                'border-radius' => '50%',
                'background'    => '#888',
            ] },
            { selector => '.overview-state.online', decls => [
                'background' => 'var(--good)',
                'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)',
            ] },
            { selector => '.overview-state.offline', decls => [
                'background' => 'var(--bad)',
                'box-shadow' => '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)',
            ] },
            { selector => '.overview-state.checking', decls => [
                'background' => 'var(--warn)',
            ] },
            { selector => '.overview-state.error', decls => [
                'background' => '#e6c200',
            ] },
            { selector => '.overview-count', decls => [
                'font-size'            => '11px',
                'text-align'           => 'center',
                'font-variant-numeric' => 'tabular-nums',
            ] },
            { selector => '.overview-actions', decls => [
                'display'               => 'grid',
                'grid-template-columns' => '44px repeat(2,minmax(0,1fr))',
                'gap'                   => '6px',
                'align-items'           => 'stretch',
            ] },
            { selector => '.overview-actions button', decls => [
                'min-width'   => '0',
                'padding'     => '8px 2px',
                'font-size'   => '11px',
                'white-space' => 'nowrap',
            ] },
        ],
        [
            { selector => '#overview-rows', decls => [
                'display'        => 'flex',
                'flex-direction' => 'column',
            ] },
            { selector => '.monitor-settings > label:not(.option-row)', decls => [
                'display' => 'block',
                'margin'  => '12px 0',
            ] },
            { selector => '.monitor-settings .option-row input', decls => [
                'appearance' => 'auto',
                'width'      => '13px',
                'height'     => '13px',
                'min-width'  => '13px',
                'background' => 'none',
            ] },
            { selector => '.overview-link', decls => [
                'padding'       => '8px 0',
                'border-bottom' => '1px solid #bbb',
                'overflow-wrap' => 'anywhere',
            ] },
            { selector => '.overview-link p', decls => [
                'margin' => '4px 0',
            ] },
        ],
        [
            { selector => '.overview-row .overview-retry', decls => [
                'width'               => '24px',
                'min-width'           => '24px',
                'height'              => '26px',
                'min-height'          => '26px',
                'padding'             => '0',
                'background-image'    => 'var(--icon-reset)',
                'background-size'     => '20px',
                'background-position' => 'center',
                'background-repeat'   => 'no-repeat',
            ] },
        ],
        [
            { selector => '.top-setting input', decls => [
                'appearance'         => 'auto',
                '-webkit-appearance' => 'checkbox',
                'width'              => '13px',
                'height'             => '13px',
                'min-width'          => '13px',
                'background'         => 'none',
            ] },
        ],
        [
            { selector => '.overview-visually-hidden', decls => [
                'position'    => 'absolute',
                'width'       => '1px',
                'height'      => '1px',
                'padding'     => '0',
                'margin'      => '-1px',
                'overflow'    => 'hidden',
                'clip'        => 'rect(0,0,0,0)',
                'white-space' => 'nowrap',
                'border'      => '0',
            ] },
            { selector => '.overview-row[hidden]', decls => [
                'display' => 'none',
            ] },
        ],
    ];

sub render-declaration(Pair $declaration --> Str) {
    $declaration.key ~ ':' ~ $declaration.value
}

sub render-rule(Hash $rule --> Str) {
    my $body = $rule<decls>.map(&render-declaration).join('; ');
    $rule<selector> ~ ' { ' ~ $body ~ '; }'
}

sub render-css(@blocks --> Str) {
    @blocks.map({ $_.map(&render-rule).join("\n") }).join("\n\n") ~ "\n"
}

sub MAIN(Str $output) {
    spurt $output, render-css(@blocks);
}
