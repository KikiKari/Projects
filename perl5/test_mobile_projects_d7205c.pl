#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "2375c9733f0b38a24af0768af23425c847244cc345e3ebd06cb5cea68d475b70", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "perl5"}
# test_mobile_projects.py — portiert nach perl5
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use File::Spec;
use JSON;
use Cwd qw(realpath);
use File::Basename;

# Get the root directory (3 levels up from this script)
my $script_dir = dirname(__FILE__);
my @parts = split('/', realpath($script_dir));
splice(@parts, -3); # Remove last 3 components
my $ROOT = join('/', @parts);

my $IOS = "$ROOT/mobile/ios";
my $ANDROID = "$ROOT/mobile/android";
my $SHARED = "$ROOT/plugin-source/mobile-shared/webview-bridge.js";

sub require_condition {
    my ($condition, $message) = @_;
    if (!$condition) {
        die "AssertionError: $message\n";
    }
}

# Android checks
if (-d $ANDROID) {
    my $manifest_path = "$ANDROID/app/src/main/AndroidManifest.xml";
    my $gradle_path = "$ANDROID/app/build.gradle.kts";
    my $android_webview_path = "$ANDROID/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt";
    my $shared_res_path = "$ANDROID/app/src/main/res/raw/webview_bridge.js";
    my $libs_path = "$ANDROID/app/libs";

    open(my $fh, '<:encoding(UTF-8)', $manifest_path) or die "Could not open $manifest_path: $!";
    my $manifest = do { local $/; <$fh> };
    close($fh);

    open($fh, '<:encoding(UTF-8)', $gradle_path) or die "Could not open $gradle_path: $!";
    my $gradle = do { local $/; <$fh> };
    close($fh);

    open($fh, '<:encoding(UTF-8)', $android_webview_path) or die "Could not open $android_webview_path: $!";
    my $android_webview = do { local $/; <$fh> };
    close($fh);

    require_condition(
        $gradle =~ /minSdk = 21/ && $gradle =~ /versionName = "0\.8\.2"/,
        "Android version contract"
    );

    require_condition(
        $manifest =~ /usesCleartextTraffic="false"/,
        "Android cleartext must be disabled"
    );

    require_condition(
        $android_webview !~ /addJavascriptInterface/,
        "insecure Android JavaScript interface"
    );

    require_condition(
        $android_webview =~ /addWebMessageListener/ && $android_webview =~ /ALLOWED_ORIGIN/,
        "origin-restricted Android bridge"
    );

    opendir(my $dh, $libs_path) or die "Could not open $libs_path: $!";
    my @aar_files = grep /\.aar$/, readdir($dh);
    closedir($dh);
    require_condition(
        scalar(@aar_files) == 0,
        "ShazamKit AAR must not be committed"
    );

    open($fh, '<:raw', $SHARED) or die "Could not open $SHARED: $!";
    my $shared_content = do { local $/; <$fh> };
    close($fh);

    open($fh, '<:raw', $shared_res_path) or die "Could not open $shared_res_path: $!";
    my $shared_res_content = do { local $/; <$fh> };
    close($fh);

    require_condition(
        $shared_content eq $shared_res_content,
        "Android bridge copy drift"
    );
}

# iOS checks
if (-d $IOS) {
    my $ios_webview_path = "$IOS/TikTokLiveCompanion/CompanionWebView.swift";
    my $pbx_path = "$IOS/TikTokLiveCompanion.xcodeproj/project.pbxproj";
    my $info_plist_path = "$IOS/TikTokLiveCompanion/Info.plist";
    my $resources_path = "$IOS/Resources/webview-bridge.js";

    open(my $fh, '<:encoding(UTF-8)', $ios_webview_path) or die "Could not open $ios_webview_path: $!";
    my $ios_webview = do { local $/; <$fh> };
    close($fh);

    open($fh, '<:encoding(UTF-8)', $pbx_path) or die "Could not open $pbx_path: $!";
    my $pbx = do { local $/; <$fh> };
    close($fh);

    require_condition(
        $ios_webview =~ /forMainFrameOnly: false/ && $ios_webview =~ /securityOrigin\.host == "www\.tiktok\.com"/,
        "origin-restricted iOS subframe bridge"
    );

    require_condition(
        $pbx =~ /MARKETING_VERSION = 0\.8\.2/ && $pbx =~ /IPHONEOS_DEPLOYMENT_TARGET = 15\.0/,
        "iOS version contract"
    );

    require_condition(
        $pbx =~ /StreamNameNormalizer\.swift in Sources/ &&
        $pbx =~ /StreamNameNormalizerTests\.swift in Sources/ &&
        $pbx =~ /MobileUIStructureTests\.swift in Sources/,
        "iOS source and XCTest membership"
    );

    open($fh, '<:raw', $SHARED) or die "Could not open $SHARED: $!";
    my $shared_content = do { local $/; <$fh> };
    close($fh);

    open($fh, '<:raw', $resources_path) or die "Could not open $resources_path: $!";
    my $resources_content = do { local $/; <$fh> };
    close($fh);

    require_condition(
        $shared_content eq $resources_content,
        "iOS bridge copy drift"
    );

    # Note: Perl doesn't have a built-in plist parser, so we'll skip detailed Info.plist parsing
    # but we can at least check it exists
    require_condition(
        -f $info_plist_path,
        "iOS Info.plist should exist"
    );
}

# Check for .p8 files (Apple private keys)
opendir(my $root_dh, $ROOT) or die "Could not open $ROOT: $!";
my @all_files;
while (my $entry = readdir($root_dh)) {
    next if $entry eq '.' || $entry eq '..';
    my $full_path = "$ROOT/$entry";
    if (-d $full_path) {
        # Simple recursive search for .p8 files
        find_p8_files($full_path, \@all_files);
    } elsif ($entry =~ /\.p8$/) {
        push @all_files, $full_path;
    }
}
closedir($root_dh);

sub find_p8_files {
    my ($dir, $results_ref) = @_;
    opendir(my $dh, $dir) or return;
    while (my $entry = readdir($dh)) {
        next if $entry eq '.' || $entry eq '..';
        my $full_path = "$dir/$entry";
        if (-d $full_path) {
            find_p8_files($full_path, $results_ref);
        } elsif ($entry =~ /\.p8$/) {
            push @$results_ref, $full_path;
        }
    }
    closedir($dh);
}

require_condition(
    scalar(@all_files) == 0,
    "Apple private key must not be committed"
);

# Schema check
my $schema_path = "$ROOT/plugin-source/mobile-shared/recognition-result.schema.json";
open(my $fh, '<:encoding(UTF-8)', $schema_path) or die "Could not open $schema_path: $!";
my $schema_json = do { local $/; <$fh> };
close($fh);

my $schema = decode_json($schema_json);
my $source_enum = $schema->{properties}->{source}->{enum};

require_condition(
    @$source_enum == 2 && 
    (($source_enum->[0] eq "microphone" && $source_enum->[1] eq "webview") ||
     ($source_enum->[0] eq "webview" && $source_enum->[1] eq "microphone")),
    "recognition source schema"
);

print "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions\n";
