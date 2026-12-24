#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "4ff12f37ba1477da1f86ab661d813466f006c8fad625dc5380dac904f0625fdf", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "perl6"}
# test_mobile_projects.py — portiert nach perl6
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $ROOT = $*PROGRAM.absolute.parent.parent.parent;
my $IOS = $ROOT / 'mobile' / 'ios';
my $ANDROID = $ROOT / 'mobile' / 'android';
my $SHARED = $ROOT / 'plugin-source' / 'mobile-shared' / 'webview-bridge.js';

sub check($condition, Str:D $message --> Nil) {
    die "$message\n" unless $condition;
}

sub read-text(IO::Path:D $path --> Str) {
    $path.slurp(enc => 'UTF-8');
}

sub has(Str:D $text, Str:D $needle --> Bool) {
    $text.index($needle).defined;
}

sub files-recursive(IO::Path:D $directory) {
    return () unless $directory.d;

    my @files;
    for $directory.dir -> $entry {
        next if $entry.l;
        if $entry.d {
            @files.append(files-recursive($entry));
        } elsif $entry.f {
            @files.push($entry);
        }
    }
    @files.List;
}

sub plist-short-version(IO::Path:D $path --> Str) {
    my $xml = $path.slurp(:bin).decode('UTF-8');
    my $match = $xml ~~ m:s/ '<key>CFBundleShortVersionString</key>' \s* '<string>' (.*?) '</string>' /;
    die "Unable to read CFBundleShortVersionString from $path\n" unless $match;

    my $value = ~$0;
    $value = $value.subst('&lt;', '<', :g)
                   .subst('&gt;', '>', :g)
                   .subst('&quot;', '"', :g)
                   .subst('&apos;', "'", :g)
                   .subst('&amp;', '&', :g);
    $value;
}

if $ANDROID.e {
    my $manifest = read-text($ANDROID / 'app' / 'src' / 'main' / 'AndroidManifest.xml');
    my $gradle = read-text($ANDROID / 'app' / 'build.gradle.kts');
    my $android-webview = read-text(
        $ANDROID / 'app' / 'src' / 'main' / 'java' / 'app' / 'tiktoklivecompanion' / 'CompanionWebView.kt'
    );

    check(
        has($gradle, 'minSdk = 21') && has($gradle, 'versionName = "0.8.2"'),
        'Android version contract'
    );
    check(has($manifest, 'usesCleartextTraffic="false"'), 'Android cleartext must be disabled');
    check(!has($android-webview, 'addJavascriptInterface'), 'insecure Android JavaScript interface');
    check(
        has($android-webview, 'addWebMessageListener') && has($android-webview, 'ALLOWED_ORIGIN'),
        'origin-restricted Android bridge'
    );

    my $libs = $ANDROID / 'app' / 'libs';
    my @aars = $libs.e
        ?? $libs.dir.grep({ .f && .extension eq 'aar' }).Array
        !! [];
    check(@aars.elems == 0, 'ShazamKit AAR must not be committed');

    my $android-bridge = $ANDROID / 'app' / 'src' / 'main' / 'res' / 'raw' / 'webview_bridge.js';
    check(
        $SHARED.slurp(:bin).eqv($android-bridge.slurp(:bin)),
        'Android bridge copy drift'
    );
}

if $IOS.e {
    my $ios-webview = read-text($IOS / 'TikTokLiveCompanion' / 'CompanionWebView.swift');
    my $pbx = read-text($IOS / 'TikTokLiveCompanion.xcodeproj' / 'project.pbxproj');

    check(
        has($ios-webview, 'forMainFrameOnly: false')
            && has($ios-webview, 'securityOrigin.host == "www.tiktok.com"'),
        'origin-restricted iOS subframe bridge'
    );
    check(
        has($pbx, 'MARKETING_VERSION = 0.8.2')
            && has($pbx, 'IPHONEOS_DEPLOYMENT_TARGET = 15.0'),
        'iOS version contract'
    );

    my @source-members = (
        'StreamNameNormalizer.swift in Sources',
        'StreamNameNormalizerTests.swift in Sources',
        'MobileUIStructureTests.swift in Sources'
    );
    check(
        @source-members.grep({ !has($pbx, $_) }).elems == 0,
        'iOS source and XCTest membership'
    );

    my $ios-bridge = $IOS / 'Resources' / 'webview-bridge.js';
    check(
        $SHARED.slurp(:bin).eqv($ios-bridge.slurp(:bin)),
        'iOS bridge copy drift'
    );

    my $info = $IOS / 'TikTokLiveCompanion' / 'Info.plist';
    check(
        plist-short-version($info) eq '0.8.2',
        'iOS plist version'
    );
}

check(
    files-recursive($ROOT).grep({ .extension eq 'p8' }).elems == 0,
    'Apple private key must not be committed'
);

my $schema = from-json(read-text($ROOT / 'plugin-source' / 'mobile-shared' / 'recognition-result.schema.json'));
check(
    $schema<properties><source><enum>.eqv(['microphone', 'webview']),
    'recognition source schema'
);

say 'PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions';
