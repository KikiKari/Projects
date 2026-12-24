#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "b4713cc6791723c33871b1f6ad7bffa7d8bfc0bcfb694c9907870d64d11df072", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "perl5"}
# test_mobile_bridge.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use FindBin;
use File::Spec;

my $root = File::Spec->catdir($FindBin::RealBin, '..');
my $bridge_path = File::Spec->catfile($root, 'mobile-shared', 'webview-bridge.js');
my $source = read_file($bridge_path);

my @required = (
    'location.hostname !== "www.tiktok.com"',
    'root.top === root',
    'if (!isTop) return',
    'MAX_MESSAGE_BYTES = 64 * 1024',
    'MAX_AUDIO_SECONDS = 12',
    'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400',
    'ALLOWED_COMMANDS',
    '"set-auto-reconnect"',
    '"set-limiter"',
    '"scan-recommendations"',
    '"cancel-recommendation-scan"',
    'MAX_MEDIA_URLS = 12',
    'const mediaUrls = new Map()',
    'emit("media-url"',
    'addEventListener("message"',
    'FORCE_RETURN_KEY = "tlc-force-return"',
    'sessionStorage.getItem(FORCE_RETURN_KEY)',
);

for my $text (@required) {
    assert_ok(index($source, $text) >= 0, "source includes '$text'");
}

my @forbidden = (
    '.send =',
    'document.cookie',
    'localStorage',
    'sessionStorage.clear',
    'innerHTML',
);

for my $text (@forbidden) {
    assert_ok(index($source, $text) < 0, "source does not include '$text'");
}

my @copies;
if (defined $ENV{TLC_IOS_ROOT} && length $ENV{TLC_IOS_ROOT}) {
    push @copies, File::Spec->catfile(
        $ENV{TLC_IOS_ROOT}, 'mobile', 'ios', 'Resources', 'webview-bridge.js'
    );
}
push @copies, File::Spec->catfile(
    $root, '..', 'mobile', 'android', 'app', 'src', 'main', 'res', 'raw',
    'webview_bridge.js'
);

for my $copy (@copies) {
    my $copy_source = read_file($copy);
    die "Bridge copy drifted: $copy\n" unless $copy_source eq $source;
}

print "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";

sub read_file {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path
        or die "Could not read '$path': $!\n";
    local $/;
    my $content = <$fh>;
    close $fh or die "Could not close '$path': $!\n";
    return $content;
}

sub assert_ok {
    my ($condition, $message) = @_;
    die "Assertion failed: $message\n" unless $condition;
}
