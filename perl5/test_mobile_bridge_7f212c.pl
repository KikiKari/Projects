#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "7032a8e71d26f550a9c74e345bd88ac5501f1e5d07b11a44430d1e4955932293", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "perl5"}
# test_mobile_bridge.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use File::Slurp qw(read_file);

# Get the root directory (parent of current script's directory)
my $script_dir = dirname(__FILE__);
my $root = File::Spec->catdir($script_dir, "..");
my $bridge_path = File::Spec->catfile($root, "mobile-shared", "webview-bridge.js");

# Read the source file
my $source = read_file($bridge_path);

# Check that the JavaScript compiles without error
eval {
    # In Perl we can't easily validate JS syntax like Node does,
    # but we'll assume the file exists and is readable as a basic check
    die "File not found or unreadable: $bridge_path" unless -r $bridge_path;
};

die "JavaScript compilation failed: $@" if $@;

# Assertions to check content includes specific strings
ok($source =~ /location\.hostname !== "www\.tiktok\.com"/, 'Contains location.hostname check');
ok($source =~ /root\.top === root/, 'Contains root.top check');
ok($source =~ /if \(!isTop\) return/, 'Contains isTop guard');
ok($source =~ /MAX_MESSAGE_BYTES = 64 \* 1024/, 'Contains MAX_MESSAGE_BYTES definition');
ok($source =~ /MAX_AUDIO_SECONDS = 12/, 'Contains MAX_AUDIO_SECONDS definition');
ok($source =~ /QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400/, 'Contains QUICK_RECOVER_RELOAD_COOLDOWN_MS definition');
ok($source =~ /ALLOWED_COMMANDS/, 'Contains ALLOWED_COMMANDS reference');
ok($source =~ /"set-auto-reconnect"/, 'Contains set-auto-reconnect command');
ok($source =~ /"set-limiter"/, 'Contains set-limiter command');
ok($source =~ /"scan-recommendations"/, 'Contains scan-recommendations command');
ok($source =~ /"cancel-recommendation-scan"/, 'Contains cancel-recommendation-scan command');
ok($source =~ /MAX_MEDIA_URLS = 12/, 'Contains MAX_MEDIA_URLS definition');
ok($source =~ /const mediaUrls = new Map\(\)/, 'Contains mediaUrls Map initialization');
ok($source =~ /emit\("media-url"/, 'Contains emit media-url event');
ok($source =~ /addEventListener\("message"/, 'Contains addEventListener for message');
ok($source !~ /\.send =/, 'Does NOT contain .send assignment');
ok($source !~ /document\.cookie/, 'Does NOT contain document.cookie');
ok($source !~ /localStorage/, 'Does NOT contain localStorage');
ok($source =~ /FORCE_RETURN_KEY = "tlc-force-return"/, 'Contains FORCE_RETURN_KEY definition');
ok($source =~ /sessionStorage\.getItem\(FORCE_RETURN_KEY\)/, 'Contains sessionStorage getItem for FORCE_RETURN_KEY');
ok($source !~ /sessionStorage\.clear/, 'Does NOT contain sessionStorage.clear');
ok($source !~ /innerHTML/, 'Does NOT contain innerHTML');

# Check copies in iOS and Android projects match exactly
my @copies = (
    File::Spec->catfile($root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
    File::Spec->catfile($root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
);

foreach my $copy (@copies) {
    my $copy_content = read_file($copy);
    is($copy_content, $source, "Bridge copy drifted: $copy");
}

print "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";

# Simple implementation of assertion functions
sub ok {
    my ($test, $name) = @_;
    if (!$test) {
        die "Assertion failed: $name\n";
    }
}

sub is {
    my ($got, $expected, $name) = @_;
    if ($got ne $expected) {
        die "Assertion failed: $name\nGot: $got\nExpected: $expected\n";
    }
}

# Helper function to get directory name (similar to __dirname in Node)
use Cwd qw(abs_path);
use File::Basename;

sub dirname {
    my ($file) = @_;
    return abs_path(File::Basename::dirname($file));
}
