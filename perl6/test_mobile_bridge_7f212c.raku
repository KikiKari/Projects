#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "27b5e14ab52abd9f901e03807d86a61700f3c097abd703bb0c6e01e2718fba47", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "perl6"}
# test_mobile_bridge.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

use v6;

my $root = $*PROGRAM.absolute.parent.parent;
my $bridgePath = $root.add("mobile-shared", "webview-bridge.js");
my $source = $bridgePath.slurp;

my $proc = run 'node', '--check', $bridgePath.Str;
die "Syntax error in $bridgePath" if $proc.exitcode != 0;

sub assert-ok($condition, $message = 'Assertion failed') {
    die $message unless $condition;
}

assert-ok($source.contains('location.hostname !== "www.tiktok.com"'));
assert-ok($source.contains('root.top === root'));
assert-ok($source.contains('if (!isTop) return'));
assert-ok($source.contains('MAX_MESSAGE_BYTES = 64 * 1024'));
assert-ok($source.contains('MAX_AUDIO_SECONDS = 12'));
assert-ok($source.contains('QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'));
assert-ok($source.contains('ALLOWED_COMMANDS'));
assert-ok($source.contains('"set-auto-reconnect"'));
assert-ok($source.contains('"set-limiter"'));
assert-ok($source.contains('"scan-recommendations"'));
assert-ok($source.contains('"cancel-recommendation-scan"'));
assert-ok($source.contains('MAX_MEDIA_URLS = 12'));
assert-ok($source.contains('const mediaUrls = new Map()'));
assert-ok($source.contains('emit("media-url"'));
assert-ok($source.contains('addEventListener("message"'));
assert-ok(!$source.contains('.send ='));
assert-ok(!$source.contains('document.cookie'));
assert-ok(!$source.contains('localStorage'));
assert-ok($source.contains('FORCE_RETURN_KEY = "tlc-force-return"'));
assert-ok($source.contains('sessionStorage.getItem(FORCE_RETURN_KEY)'));
assert-ok(!$source.contains('sessionStorage.clear'));
assert-ok(!$source.contains('innerHTML'));

for (
    $root.parent.add("mobile", "ios", "Resources", "webview-bridge.js"),
    $root.parent.add("mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
) -> $copy {
    my $copy-source = $copy.slurp;
    die "Bridge copy drifted: $copy" unless $copy-source eq $source;
}

say "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards";
