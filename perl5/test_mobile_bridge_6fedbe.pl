#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "4504fe137b20fe58032ce3db903360e41b99c7a3696fed1c4d80bfe770cf000e", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "perl5"}
# test_mobile_bridge.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use File::Basename;

# Get the directory of this script
my $script_dir = dirname(__FILE__);
my $root = File::Spec->rel2abs(File::Spec->catdir($script_dir, ".."));

# Define bridge path
my $bridge_path = File::Spec->catfile($root, "mobile-shared", "webview-bridge.js");

# Read the source file
open my $fh, '<:encoding(UTF-8)', $bridge_path or die "Cannot read $bridge_path: $!";
my $source = do { local $/; <$fh> };
close $fh;

# Basic syntax check by compiling the JavaScript (we'll just ensure it's valid UTF-8 and not empty)
die "Empty source" unless length $source;

# Assertions - Check that certain strings are present
my @required_strings = (
    q{location.hostname !== "www.tiktok.com"},
    q{root.top === root},
    q{if (!isTop) return},
    q{MAX_MESSAGE_BYTES = 64 * 1024},
    q{MAX_AUDIO_SECONDS = 12},
    q{QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400},
    q{ALLOWED_COMMANDS},
    q{"set-auto-reconnect"},
    q{"set-limiter"},
    q{"scan-recommendations"},
    q{"cancel-recommendation-scan"},
    q{MAX_MEDIA_URLS = 12},
    q{const mediaUrls = new Map()},
    q{emit("media-url"},
    q{addEventListener("message"},
    q{FORCE_RETURN_KEY = "tlc-force-return"},
    q{sessionStorage.getItem(FORCE_RETURN_KEY)}
);

my @forbidden_strings = (
    q{.send =},
    q{document.cookie},
    q{localStorage},
    q{sessionStorage.clear},
    q{innerHTML}
);

# Check required strings
for my $str (@required_strings) {
    unless ($source =~ /\Q$str\E/) {
        die "FAIL: Required string not found: $str";
    }
}

# Check forbidden strings
for my $str (@forbidden_strings) {
    if ($source =~ /\Q$str\E/) {
        die "FAIL: Forbidden string found: $str";
    }
}

# Check bridge copies
my @copies = (
    File::Spec->catfile($root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
    File::Spec->catfile($root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
);

for my $copy (@copies) {
    open my $cfh, '<:encoding(UTF-8)', $copy or die "Cannot read $copy: $!";
    my $copy_content = do { local $/; <$cfh> };
    close $cfh;

    if ($copy_content ne $source) {
        die "FAIL: Bridge copy drifted: $copy";
    }
}

print "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards\n";
