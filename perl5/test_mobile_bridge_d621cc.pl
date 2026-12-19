#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "ebba91f38a1080d9e0fab587775d545fe17eb56229015b591875638ff7f9b85e", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "perl5"}
# test_mobile_bridge.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use FindBin qw($RealBin);
use Cwd qw(abs_path);

sub assert_ok {
    my ($cond, $msg) = @_;
    die "Assertion failed: $msg\n" unless $cond;
}

sub assert_equal {
    my ($got, $expected, $msg) = @_;
    die "Assertion failed: $msg\n  got: $got\n  expected: $expected\n" unless $got eq $expected;
}

sub includes {
    my ($haystack, $needle) = @_;
    return index($haystack, $needle) >= 0;
}

sub assert_includes {
    my ($source, $needle) = @_;
    assert_ok(includes($source, $needle), "Expected source to include: $needle");
}

sub assert_not_includes {
    my ($source, $needle) = @_;
    assert_ok(!includes($source, $needle), "Expected source NOT to include: $needle");
}

sub check_js_syntax {
    my ($src, $filename) = @_;
    my @stack;
    my $len = length($src);
    my $i = 0;
    my $line = 1;
    while ($i < $len) {
        my $c = substr($src, $i, 1);
        if ($c eq "\n") { $line++; $i++; next; }
        if ($c eq '/' && $i + 1 < $len) {
            my $n = substr($src, $i + 1, 1);
            if ($n eq '/') {
                $i += 2;
                while ($i < $len && substr($src, $i, 1) ne "\n") { $i++; }
                next;
            } elsif ($n eq '*') {
                $i += 2;
                my $closed = 0;
                while ($i + 1 < $len) {
                    if (substr($src, $i, 2) eq '*/') { $i += 2; $closed = 1; last; }
                    $line++ if substr($src, $i, 1) eq "\n";
                    $i++;
                }
                die "Unterminated block comment in $filename at line $line\n" unless $closed;
                next;
            }
        }
        if ($c eq '"' || $c eq "'" || $c eq '`') {
            my $quote = $c;
            $i++;
            my $closed = 0;
            while ($i < $len) {
                my $ch = substr($src, $i, 1);
                if ($ch eq '\\') { $i += 2; next; }
                if ($ch eq $quote) { $i++; $closed = 1; last; }
                $line++ if $ch eq "\n";
                $i++;
            }
            die "Unterminated string in $filename at line $line\n" unless $closed;
            next;
        }
        if ($c eq '{' || $c eq '(' || $c eq '[') {
            push @stack, [$c, $line];
        } elsif ($c eq '}' || $c eq ')' || $c eq ']') {
            my %match = ('}' => '{', ')' => '(', ']' => '[');
            my $expected = $match{$c};
            if (!@stack) {
                die "Unmatched closing '$c' in $filename at line $line\n";
            }
            my $top = pop @stack;
            if ($top->[0] ne $expected) {
                die "Mismatched '$c' in $filename at line $line (opened '$top->[0]' at line $top->[1])\n";
            }
        }
        $i++;
    }
    if (@stack) {
        my $top = $stack[-1];
        die "Unclosed '$top->[0]' in $filename at line $top->[1]\n";
    }
    return 1;
}

my $root
