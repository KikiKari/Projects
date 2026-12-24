#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "cee23a502328dc2444423598bc2931ce9f26824525396d289177d392beea9771", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "perl6"}
# test_mobile_projects.py — portiert nach perl6
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $ROOT = $*PROGRAM.resolve.parent.parent.parent;
my $IOS = $ROOT.add('mobile').add('ios');
my $ANDROID = $ROOT.add('mobile').add('android');
my $SHARED = $ROOT.add('plugin-source').add('mobile-shared').add('webview-bridge.js');

sub check(Bool:D $condition, Str:D $message --> Nil) {
    die "AssertionError: $message" unless $condition;
}

sub contains-extension(IO::Path:D $directory, Str:D $extension --> Bool) {
    for $directory.dir -> $entry {
        return True if $entry.extension eq $extension;
        return True if $entry.d && contains-extension($entry, $extension);
    }
    False
}

if $ANDROID.d {
    my $manifest = $ANDROID.add('app').add('src').add('main').add('AndroidManifest.xml').slurp(:enc<utf8>);
    my $gradle = $ANDROID.add('app').add('build.gradle.kts').slurp(:enc<utf8>);
    my $android-webview = $ANDROID.add('app').add('src').add('main').add('java').add('app').add('tiktoklivecompanion').add('CompanionWebView.kt').slurp(:enc<utf8>);

    check($gradle.contains('minSdk = 21') && $gradle.contains('versionName = "0.8.2"'), 'Android version contract');
    check($manifest.contains('usesCleartextTraffic="false"'), 'Android cleartext must be disabled');
    check(!$android-webview.contains('addJavascriptInterface'), 'insecure Android JavaScript interface');
    check($android-webview.contains('addWebMessageListener') && $android-webview.contains('ALLOWED_ORIGIN'), 'origin-restricted Android bridge');

    my $libs = $ANDROID.add('app').add('libs');
    check(!$libs.d || !$libs.dir.grep({ .extension eq 'aar' }).elems, 'ShazamKit AAR must not be committed');

    my $android-bridge = $ANDROID.add('app').add('src').add('main').add('res').add('raw').add('webview_bridge.js');
    check($SHARED.slurp(:bin) eqv $android-bridge.slurp(:bin), 'Android bridge copy drift');
}

if $IOS.d {
    my $ios-webview = $IOS.add('TikTokLiveCompanion').add('CompanionWebView.swift').slurp(:enc<utf8>);
    my $pbx = $IOS.add('TikTokLiveCompanion.xcodeproj').add('project.pbxproj').slurp(:enc<utf8>);

    check($ios-webview.contains('forMainFrameOnly: false') && $ios-webview.contains('securityOrigin.host == "www.tiktok.com"'), 'origin-restricted iOS subframe bridge');
    check($pbx.contains('MARKETING_VERSION = 0.8.2') && $pbx.contains('IPHONEOS_DEPLOYMENT_TARGET = 15.0'), 'iOS version contract');

    my @source-membership = (
        'StreamNameNormalizer.swift in Sources',
        'StreamNameNormalizerTests.swift in Sources',
        'MobileUIStructureTests.swift in Sources'
    );
    check([&&] @source-membership.map({ $pbx.contains($_) }), 'iOS source and XCTest membership');

    my $ios-bridge = $IOS.add('Resources').add('webview-bridge.js');
    check($SHARED.slurp(:bin) eqv $ios-bridge.slurp(:bin), 'iOS bridge copy drift');

    my $plist = $IOS.add('TikTokLiveCompanion').add('Info.plist').slurp(:enc<utf8>);
    my $version-match = $plist ~~ / '<key>' \s* 'CFBundleShortVersionString' \s* '</key>' \s* '<string>' (.*?) '</string>' /;
    check($version-match && $version-match[0].Str eq '0.8.2', 'iOS plist version');
}

check(!contains-extension($ROOT, 'p8'), 'Apple private key must not be committed');

my $schema = from-json($ROOT.add('plugin-source').add('mobile-shared').add('recognition-result.schema.json').slurp(:enc<utf8>));
my $source-enum = $schema<properties><source><enum>;
check($source-enum.elems == 2 && $source-enum[0] eq 'microphone' && $source-enum[1] eq 'webview', 'recognition source schema');

say 'PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions';
