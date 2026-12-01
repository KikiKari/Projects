#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "46896358a44285c1392427a783cb6c98f5950bb5a7b495247b06f39754dc649f", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "perl5"}
# test_mobile_projects.py — portiert nach perl5
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use JSON qw(decode_json);
use File::Find;
use File::Spec;
use Cwd qw(realpath);

# Define ROOT as three levels up from the script's directory
my $script_dir = dirname(realpath($0));
my @root_parts = split('/', $script_dir);
splice(@root_parts, -3); # Remove last 3 components to go 3 levels up
my $ROOT = join('/', @root_parts);

my $IOS = "$ROOT/mobile/ios";
my $ANDROID = "$ROOT/mobile/android";
my $SHARED = "$ROOT/plugin-source/mobile-shared/webview-bridge.js";

sub dirname {
    my ($path) = @_;
    $path =~ s/\/[^\/]*$//;
    return $path;
}

sub require_condition {
    my ($condition, $message) = @_;
    if (!$condition) {
        die "AssertionError: $message\n";
    }
}

sub read_file {
    my ($file_path) = @_;
    open(my $fh, '<:encoding(UTF-8)', $file_path) or die "Could not open file '$file_path': $!";
    local $/;
    my $content = <$fh>;
    close($fh);
    return $content;
}

sub read_binary_file {
    my ($file_path) = @_;
    open(my $fh, '<:raw', $file_path) or die "Could not open file '$file_path': $!";
    local $/;
    my $content = <$fh>;
    close($fh);
    return $content;
}

# Android checks
if (-d $ANDROID) {
    my $manifest = read_file("$ANDROID/app/src/main/AndroidManifest.xml");
    my $gradle = read_file("$ANDROID/app/build.gradle.kts");
    my $android_webview = read_file("$ANDROID/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt");

    require_condition(
        index($gradle, 'minSdk = 21') != -1 && index($gradle, 'versionName = "0.8.2"') != -1,
        "Android version contract"
    );

    require_condition(
        index($manifest, 'usesCleartextTraffic="false"') != -1,
        "Android cleartext must be disabled"
    );

    require_condition(
        index($android_webview, "addJavascriptInterface") == -1,
        "insecure Android JavaScript interface"
    );

    require_condition(
        index($android_webview, "addWebMessageListener") != -1 && index($android_webview, "ALLOWED_ORIGIN") != -1,
        "origin-restricted Android bridge"
    );

    opendir(my $dir, "$ANDROID/app/libs") or die "Could not open directory '$ANDROID/app/libs': $!";
    my @aar_files = grep { /\.aar$/ } readdir($dir);
    closedir($dir);
    require_condition(
        scalar(@aar_files) == 0,
        "ShazamKit AAR must not be committed"
    );

    my $shared_content = read_binary_file($SHARED);
    my $android_bridge_content = read_binary_file("$ANDROID/app/src/main/res/raw/webview_bridge.js");
    require_condition(
        $shared_content eq $android_bridge_content,
        "Android bridge copy drift"
    );
}

# iOS checks
if (-d $IOS) {
    my $ios_webview = read_file("$IOS/TikTokLiveCompanion/CompanionWebView.swift");
    my $pbx = read_file("$IOS/TikTokLiveCompanion.xcodeproj/project.pbxproj");

    require_condition(
        index($ios_webview, "forMainFrameOnly: false") != -1 && index($ios_webview, "securityOrigin.host == \"www.tiktok.com\"") != -1,
        "origin-restricted iOS subframe bridge"
    );

    require_condition(
        index($pbx, "MARKETING_VERSION = 0.8.2") != -1 && index($pbx, "IPHONEOS_DEPLOYMENT_TARGET = 15.0") != -1,
        "iOS version contract"
    );

    require_condition(
        index($pbx, "StreamNameNormalizer.swift in Sources") != -1 &&
        index($pbx, "StreamNameNormalizerTests.swift in Sources") != -1 &&
        index($pbx, "MobileUIStructureTests.swift in Sources") != -1,
        "iOS source and XCTest membership"
    );

    my $shared_content = read_binary_file($SHARED);
    my $ios_bridge_content = read_binary_file("$IOS/Resources/webview-bridge.js");
    require_condition(
        $shared_content eq $ios_bridge_content,
        "iOS bridge copy drift"
    );

    # Read Info.plist content (as XML string since we don't parse it here)
    my $info_plist_content = read_file("$IOS/TikTokLiveCompanion/Info.plist");
    require_condition(
        index($info_plist_content, "<string>0.8.2</string>") != -1,
        "iOS plist version"
    );
}

# Check for .p8 files recursively
my @p8_files;
find(sub {
    push @p8_files, $File::Find::name if /\.p8$/;
}, $ROOT);

require_condition(
    scalar(@p8_files) == 0,
    "Apple private key must not be committed"
);

# Schema check
my $schema_content = read_file("$ROOT/plugin-source/mobile-shared/recognition-result.schema.json");
my $schema = decode_json($schema_content);

my $source_enum = $schema->{properties}->{source}->{enum};
my $is_valid_enum = @$source_enum == 2 &&
                    ((grep { $_ eq "microphone" } @$source_enum) + (grep { $_ eq "webview" } @$source_enum)) == 2;

require_condition(
    $is_valid_enum,
    "recognition source schema"
);

print "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions\n";
