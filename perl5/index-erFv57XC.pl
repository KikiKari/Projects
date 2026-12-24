#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5b95fb40d03ba78ff0b8f32e816263049a210ea822f06ee3eac351a9a18a20af", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "perl5"}
# index-erFv57XC.css — portiert nach perl5
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use IO::Handle;

@ARGV == 1
    or die "Usage: $0 OUTPUT.css < INPUT.css\n";

my $output_path = $ARGV[0];

binmode STDIN,  ':raw';
my $css = do { local $/; <STDIN> };
defined $css or $css = '';

my $position = 0;

sub parse_nodes {
    my ($text, $pos_ref, $inside_block) = @_;
    my @nodes;
    my $buffer = '';

    my $length = length $text;
    my $quote = '';
    my $escaped = 0;
    my $in_comment = 0;
    my $paren_depth = 0;
    my $bracket_depth = 0;

    while ($$pos_ref < $length) {
        my $char = substr($text, $$pos_ref, 1);
        my $next = $$pos_ref + 1 < $length
            ? substr($text, $$pos_ref + 1, 1)
            : '';

        if ($in_comment) {
            $buffer .= $char;
            $$pos_ref++;
            if ($char eq '*' && $next eq '/') {
                $buffer .= $next;
                $$pos_ref++;
                $in_comment = 0;
            }
            next;
        }

        if ($quote ne '') {
            $buffer .= $char;
            $$pos_ref++;
            if ($escaped) {
                $escaped = 0;
            } elsif ($char eq '\\') {
                $escaped = 1;
            } elsif ($char eq $quote) {
                $quote = '';
            }
            next;
        }

        if ($char eq '/' && $next eq '*') {
            $buffer .= '/*';
            $$pos_ref += 2;
            $in_comment = 1;
            next;
        }

        if ($char eq '"' || $char eq "'") {
            $buffer .= $char;
            $$pos_ref++;
            $quote = $char;
            next;
        }

        if ($char eq '\\') {
            $buffer .= $char;
            $$pos_ref++;
            if ($$pos_ref < $length) {
                $buffer .= substr($text, $$pos_ref, 1);
                $$pos_ref++;
            }
            next;
        }

        if ($char eq '(') {
            $paren_depth++;
        } elsif ($char eq ')' && $paren_depth > 0) {
            $paren_depth--;
        } elsif ($char eq '[') {
            $bracket_depth++;
        } elsif ($char eq ']' && $bracket_depth > 0) {
            $bracket_depth--;
        }

        if ($paren_depth == 0 && $bracket_depth == 0) {
            if ($char eq ';') {
                $buffer .= $char;
                $$pos_ref++;
                my $kind = $buffer =~ /^\s*--[^:]+\s*:/s
                    || $buffer =~ /^\s*[-\w]+\s*:/s
                    ? 'declaration'
                    : 'statement';
                push @nodes, { kind => $kind, text => $buffer };
                $buffer = '';
                next;
            }

            if ($char eq '{') {
                $$pos_ref++;
                my $children = parse_nodes($text, $pos_ref, 1);
                push @nodes, {
                    kind     => 'block',
                    prelude  => $buffer,
                    children => $children,
                };
                $buffer = '';
                next;
            }

            if ($char eq '}') {
                if (length $buffer) {
                    push @nodes, { kind => 'text', text => $buffer };
                    $buffer = '';
                }
                $$pos_ref++;
                return \@nodes if $inside_block;
                push @nodes, { kind => 'text', text => '}' };
                next;
            }
        }

        $buffer .= $char;
        $$pos_ref++;
    }

    if (length $buffer) {
        push @nodes, { kind => 'text', text => $buffer };
    }

    return \@nodes;
}

sub emit_nodes {
    my ($nodes) = @_;
    my $output = '';

    for my $node (@{$nodes}) {
        if ($node->{kind} eq 'block') {
            $output .= $node->{prelude};
            $output .= '{';
            $output .= emit_nodes($node->{children});
            $output .= '}';
        } else {
            $output .= $node->{text};
        }
    }

    return $output;
}

my $document = parse_nodes($css, \$position, 0);
my $generated_css = emit_nodes($document);

open my $output_fh, '>:raw', $output_path
    or die "Cannot write to '$output_path': $!\n";
print {$output_fh} $generated_css
    or die "Cannot write to '$output_path': $!\n";
close $output_fh
    or die "Cannot close '$output_path': $!\n";
