#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "941fc48a2f88ce3e6ceb3253e349bd2508c38c474a9fc4b47d09970c277d8c4d", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "perl6"}
# test_mobile_bridge.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use v6;

sub assert-ok($cond, $msg) {
    die $msg unless $cond;
}

sub assert-includes($source, $needle, $msg?) {
    assert-ok $source.contains($needle), $msg // "Expected source to include: $needle";
}

sub assert-not-includes($source, $needle, $msg?) {
    assert-ok !$source.contains($needle), $msg // "Expected source to NOT include: $needle";
}

my $root = $?FILE.IO.absolute.parent.parent;
my $bridgePath = $root.add("mobile-shared", "webview-bridge.js");
my $source = $bridgePath.slurp;

# Syntax check using node --check
try {
    my $proc = run "node", "--check", $bridgePath.Str;
    die "Syntax error in $bridgePath" if $proc.exitcode != 0;
}

assert-includes $source, 'location.hostname !== "www.tiktok.com"';
assert-includes $source, "root.top === root";
assert-includes $source, "if (!isTop) return";
assert-includes $source, "MAX_MESSAGE_BYTES = 64 * 1024";
assert-includes $source, "MAX_AUDIO_SECONDS = 12";
assert-includes $source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400";
assert-includes $source, "ALLOWED_COMMANDS";
assert-includes $source, '"set-auto-reconnect"';
assert-includes $source, '"set-limiter"';
assert-includes $source, '"scan-recommendations"';
assert-includes $source, '"cancel-recommendation-scan"';
assert-includes $source, "MAX_MEDIA_URLS = 12";
assert-includes $source, "const mediaUrls = new Map()";
assert-includes $source, 'emit("media-url"';
assert-includes $source, 'addEventListener("message"';
assert-not-includes $source, ".send =";
assert-not-includes $source, "document.cookie";
assert-not-includes $source, "localStorage";
assert-includes $source, 'FORCE_RETURN_KEY = "tlc-force-return"';
assert-includes $source, "sessionStorage.getItem(FORCE_RETURN_KEY)";
assert-not-includes $source, "sessionStorage.clear";
assert-not-includes $source, "innerHTML";

my $ios-base = $*ENV<TLC_IOS_ROOT> ?? $*ENV<TLC_IOS_ROOT>.IO !! $root.parent;
my $android-base = $*ENV<TLC_ANDROID_ROOT> ?? $*ENV<TLC_ANDROID_ROOT>.IO !! $root.parent;

my @copies = (
    $ios-base.add("mobile", "ios", "Resources", "webview-bridge.js"),
    $android-base.add("mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
);

for @copies -> $copy {
    my $copy-source = $copy.slurp;
    assert-ok $copy-source eq $source, "Bridge copy drifted: $copy";
}

say "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards";
