#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "4030a74637e121e31ce59ef0b53444c343128da3fd3c7ddc6f53ff7a85e3b11c", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "perl6"}
# test_mobile_bridge.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use v6;

sub assert-ok($cond, $msg = 'assertion failed') {
    die $msg unless $cond;
}

sub assert-strict-equal($actual, $expected, $msg) {
    die $msg unless $actual eq $expected;
}

my $root = $?FILE.IO.absolute.IO.parent.parent;
my $bridge-path = $root.add("mobile-shared", "webview-bridge.js");
my $source = $bridge-path.slurp;

my $proc = run 'node', '--check', $bridge-path.Str;
die "Syntax check failed for $bridge-path" if $proc.exitcode != 0;

assert-ok($source.contains('location.hostname !== "www.tiktok.com"'));
assert-ok($source.contains("root.top === root"));
assert-ok($source.contains("if (!isTop) return"));
assert-ok($source.contains("MAX_MESSAGE_BYTES = 64 * 1024"));
assert-ok($source.contains("MAX_AUDIO_SECONDS = 12"));
assert-ok($source.contains("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"));
assert-ok($source.contains("ALLOWED_COMMANDS"));
assert-ok($source.contains('"set-auto-reconnect"'));
assert-ok($source.contains('"set-limiter"'));
assert-ok($source.contains('"scan-recommendations"'));
assert-ok($source.contains('"cancel-recommendation-scan"'));
assert-ok($source.contains("MAX_MEDIA_URLS = 12"));
assert-ok($source.contains("const mediaUrls = new Map()"));
assert-ok($source.contains('emit("media-url"'));
assert-ok($source.contains('addEventListener("message"'));
assert-ok(!$source.contains(".send ="));
assert-ok(!$source.contains("document.cookie"));
assert-ok(!$source.contains("localStorage"));
assert-ok($source.contains('FORCE_RETURN_KEY = "tlc-force-return"'));
assert-ok($source.contains("sessionStorage.getItem(FORCE_RETURN_KEY)"));
assert-ok(!$source.contains("sessionStorage.clear"));
assert-ok(!$source.contains("innerHTML"));

my @copies = $root.parent.add("mobile", "ios", "Resources", "webview-bridge.js");
if %*ENV<TLC_ANDROID_ROOT> {
    @copies.push: %*ENV<TLC_ANDROID_ROOT>.IO.add("mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js");
}

for @copies -> $copy {
    my $copy-source = $copy.slurp;
    assert-strict-equal($copy-source, $source, "Bridge copy drifted: $copy");
}

say "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards";
