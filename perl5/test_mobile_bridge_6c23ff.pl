#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "0e24a342e6ed40fe8bb8a7c82c653b8fa55b9acf0c6052ad4788184b23df8e0f", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "perl5"}
# test_mobile_bridge.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Spec;
use FindBin qw($RealBin);

sub read_utf8 {
    my ($file) = @_;

    open my $fh, '<:encoding(UTF-8)', $file
        or die "Cannot read $file: $!\n";
    local $/;
    my $content = <$fh>;
    close $fh or die "Cannot close $file: $!\n";

    return $content;
}

sub assert_ok {
    my ($condition, $message) = @_;
    die "Assertion failed: $message\n" unless $condition;
}

sub assert_strict_equal {
    my ($actual, $expected, $message) = @_;
    die "$message\n" unless $actual eq $expected;
}

my $root = abs_path(File::Spec->catdir($RealBin, '..'));
my $bridge_path = File::Spec->catfile($root, 'mobile-shared', 'webview-bridge.js');
my $source = read_utf8($bridge_path);

my @checks = (
    ['location.hostname !== "www.tiktok.com"', 1],
    ['root.top === root', 1],
    ['if (!isTop) return', 1],
    ['MAX_MESSAGE_BYTES = 64 * 1024', 1],
    ['MAX_AUDIO_SECONDS = 12', 1],
    ['QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400', 1],
    ['ALLOWED_COMMANDS', 1],
    ['"set-auto-reconnect"', 1],
    ['"set-limiter"', 1],
    ['"scan-recommendations"', 1],
    ['"cancel-recommendation-scan"', 1],
    ['MAX_MEDIA_URLS = 12', 1],
    ['const mediaUrls = new Map()', 1],
    ['emit("media-url"', 1],
    ['addEventListener("message"', 1],
    ['.send =', 0],
    ['document.cookie', 0],
    ['localStorage', 0],
    ['FORCE_RETURN_KEY = "tlc-force-return"', 1],
    ['sessionStorage.getItem(FORCE_RETURN_KEY)', 1],
    ['sessionStorage.clear', 0],
    ['innerHTML', 0],
);

for my $check (@checks) {
    my ($needle, $should_include) = @$check;
    my $includes = index($source, $needle) >= 0;
    assert_ok(
        $should_include ? $includes : !$includes,
        ($should_include ? 'Expected source to include: ' : 'Expected source not to include: ') . $needle
    );
}

my @copies = (
    File::Spec->catfile($root, '..', 'mobile', 'ios', 'Resources', 'webview-bridge.js'),
);

if (defined $ENV{TLC_ANDROID_ROOT} && length $ENV{TLC_ANDROID_ROOT}) {
    push @copies, File::Spec->catfile(
        $ENV{TLC_ANDROID_ROOT},
        'mobile',
        'android',
        'app',
        'src',
        'main',
        'res',
        'raw',
        'webview_bridge.js'
    );
}

for my $copy (@copies) {
    my $copy_source = read_utf8($copy);
    assert_strict_equal($copy_source, $source, "Bridge copy drifted: $copy");
}

print "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";
