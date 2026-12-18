#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "0892e6276e1ce5225a2327e6e52ad6e7620843d6a92e5ba805d4705d02283d26", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "perl5"}
# status-overview-panel.css — portiert nach perl5
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

sub format_rule {
    my ($rule) = @_;
    my $declarations = join '; ', map {
        $_->[0] . ':' . $_->[1]
    } @{ $rule->{declarations} };
    return $rule->{selector} . ' { ' . $declarations . "; }\n";
}

my @groups = (
    [
        {
            selector => '.overview-row',
            declarations => [
                ['display', 'grid'],
                ['grid-template-columns', '24px minmax(0,1fr) 11px 22px auto'],
                ['gap', '7px'],
                ['align-items', 'center'],
                ['margin', '6px 0'],
            ],
        },
        {
            selector => '.overview-row input',
            declarations => [
                ['min-width', '0'],
                ['width', '100%'],
            ],
        },
        {
            selector => '.overview-state',
            declarations => [
                ['width', '11px'],
                ['height', '11px'],
                ['border-radius', '50%'],
                ['background', '#888'],
            ],
        },
        {
            selector => '.overview-state.online',
            declarations => [
                ['background', 'var(--good)'],
                ['box-shadow', '0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)'],
            ],
        },
        {
            selector => '.overview-state.offline',
            declarations => [
                ['background', 'var(--bad)'],
                ['box-shadow', '0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)'],
            ],
        },
        {
            selector => '.overview-state.checking',
            declarations => [
                ['background', 'var(--warn)'],
            ],
        },
        {
            selector => '.overview-state.error',
            declarations => [
                ['background', '#e6c200'],
            ],
        },
        {
            selector => '.overview-count',
            declarations => [
                ['font-size', '11px'],
                ['text-align', 'center'],
                ['font-variant-numeric', 'tabular-nums'],
            ],
        },
        {
            selector => '.overview-actions',
            declarations => [
                ['display', 'grid'],
                ['grid-template-columns', '44px repeat(2,minmax(0,1fr))'],
                ['gap', '6px'],
                ['align-items', 'stretch'],
            ],
        },
        {
            selector => '.overview-actions button',
            declarations => [
                ['min-width', '0'],
                ['padding', '8px 2px'],
                ['font-size', '11px'],
                ['white-space', 'nowrap'],
            ],
        },
    ],
    [
        {
            selector => '#overview-rows',
            declarations => [
                ['display', 'flex'],
                ['flex-direction', 'column'],
            ],
        },
        {
            selector => '.monitor-settings > label:not(.option-row)',
            declarations => [
                ['display', 'block'],
                ['margin', '12px 0'],
            ],
        },
        {
            selector => '.monitor-settings .option-row input',
            declarations => [
                ['appearance', 'auto'],
                ['width', '13px'],
                ['height', '13px'],
                ['min-width', '13px'],
                ['background', 'none'],
            ],
        },
        {
            selector => '.overview-link',
            declarations => [
                ['padding', '8px 0'],
                ['border-bottom', '1px solid #bbb'],
                ['overflow-wrap', 'anywhere'],
            ],
        },
        {
            selector => '.overview-link p',
            declarations => [
                ['margin', '4px 0'],
            ],
        },
    ],
    [
        {
            selector => '.overview-row .overview-retry',
            declarations => [
                ['width', '24px'],
                ['min-width', '24px'],
                ['height', '26px'],
                ['min-height', '26px'],
                ['padding', '0'],
                ['background-image', 'var(--icon-reset)'],
                ['background-size', '20px'],
                ['background-position', 'center'],
                ['background-repeat', 'no-repeat'],
            ],
        },
    ],
    [
        {
            selector => '.top-setting input',
            declarations => [
                ['appearance', 'auto'],
                ['-webkit-appearance', 'checkbox'],
                ['width', '13px'],
                ['height', '13px'],
                ['min-width', '13px'],
                ['background', 'none'],
            ],
        },
    ],
    [
        {
            selector => '.overview-visually-hidden',
            declarations => [
                ['position', 'absolute'],
                ['width', '1px'],
                ['height', '1px'],
                ['padding', '0'],
                ['margin', '-1px'],
                ['overflow', 'hidden'],
                ['clip', 'rect(0,0,0,0)'],
                ['white-space', 'nowrap'],
                ['border', '0'],
            ],
        },
        {
            selector => '.overview-row[hidden]',
            declarations => [
                ['display', 'none'],
            ],
        },
    ],
);

my $output_file = shift @ARGV;
die "Usage: $0 <output-file>\n" unless defined $output_file && length $output_file;

open my $fh, '>:encoding(UTF-8)', $output_file
    or die "Cannot open '$output_file': $!\n";

my @chunks = map {
    join '', map { format_rule($_) } @$_
} @groups;

print {$fh} join "\n", @chunks;

close $fh
    or die "Cannot close '$output_file': $!\n";
