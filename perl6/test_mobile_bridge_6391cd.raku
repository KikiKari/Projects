#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "1edef2913339c8db7c551a12afcc47d244745cf07c0befa07abc897b92a7ee1f", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "perl6"}
# test_mobile_bridge.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use v6;

sub assert-ok($condition, $message = "Assertion failed") {
    die $message unless $condition;
}

sub assert-equal($got, $expected, $message = "Assertion failed") {
    die "$message: got '$got', expected '$expected'" unless $got eq $expected;
}

my $root = $?FILE.IO.dirname.resolve.parent;
my $bridge-path = $root.add("mobile-shared", "webview-bridge.js");
my $source = $bridge-path.slurp;

my $proc = run('node', '--check', $bridge-path.Str, :out, :err);
my $out = $proc.out.slurp;
my $err = $proc.err.slurp;
my $exit = $proc.exitcode;
if $exit != 0 {
    die "Syntax error in $bridge-path:\n$err";
}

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

my @copies;
if %*ENV<TLC_IOS_ROOT> {
    @copies.push(%*ENV<TLC_IOS_ROOT>.IO.add("mobile", "ios", "Resources", "webview-bridge.js"));
}
@copies.push($root.parent.add("mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"));

for @copies -> $copy {
    my $copy-source = $copy.slurp;
    assert-equal($copy-source, $source, "Bridge copy drifted: $copy");
}

say "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards";
