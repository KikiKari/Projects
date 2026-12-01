<?php
// abstraction-provenance: {"artifact_sha256": "e9e030e55f6116dcfa3c62f97c0bff937de7e9423bfe7a36d20559fc0b05a0c6", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "php"}
// test_mobile_projects.py — portiert nach php
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
const ROOT = __DIR__ . '/../../';
const IOS = ROOT . 'mobile/ios';
const ANDROID = ROOT . 'mobile/android';
const SHARED = ROOT . 'plugin-source/mobile-shared/webview-bridge.js';

function requireCondition($condition, $message) {
    if (!$condition) {
        throw new Exception($message);
    }
}

if (file_exists(ANDROID)) {
    $manifest = file_get_contents(ANDROID . '/app/src/main/AndroidManifest.xml');
    $gradle = file_get_contents(ANDROID . '/app/build.gradle.kts');
    $android_webview = file_get_contents(ANDROID . '/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt');
    
    requireCondition(
        strpos($gradle, 'minSdk = 21') !== false && strpos($gradle, 'versionName = "0.8.2"') !== false,
        "Android version contract"
    );
    
    requireCondition(
        strpos($manifest, 'usesCleartextTraffic="false"') !== false,
        "Android cleartext must be disabled"
    );
    
    requireCondition(
        strpos($android_webview, 'addJavascriptInterface') === false,
        "insecure Android JavaScript interface"
    );
    
    requireCondition(
        strpos($android_webview, 'addWebMessageListener') !== false && strpos($android_webview, 'ALLOWED_ORIGIN') !== false,
        "origin-restricted Android bridge"
    );
    
    $aarFiles = glob(ANDROID . '/app/libs/*.aar');
    requireCondition(
        empty($aarFiles),
        "ShazamKit AAR must not be committed"
    );
    
    $sharedContent = file_get_contents(SHARED);
    $androidBridgeContent = file_get_contents(ANDROID . '/app/src/main/res/raw/webview_bridge.js');
    requireCondition(
        $sharedContent === $androidBridgeContent,
        "Android bridge copy drift"
    );
}

if (file_exists(IOS)) {
    $ios_webview = file_get_contents(IOS . '/TikTokLiveCompanion/CompanionWebView.swift');
    $pbx = file_get_contents(IOS . '/TikTokLiveCompanion.xcodeproj/project.pbxproj');
    
    requireCondition(
        strpos($ios_webview, 'forMainFrameOnly: false') !== false && 
        strpos($ios_webview, 'securityOrigin.host == "www.tiktok.com"') !== false,
        "origin-restricted iOS subframe bridge"
    );
    
    requireCondition(
        strpos($pbx, 'MARKETING_VERSION = 0.8.2') !== false && 
        strpos($pbx, 'IPHONEOS_DEPLOYMENT_TARGET = 15.0') !== false,
        "iOS version contract"
    );
    
    $requiredNames = [
        "StreamNameNormalizer.swift in Sources",
        "StreamNameNormalizerTests.swift in Sources", 
        "MobileUIStructureTests.swift in Sources"
    ];
    
    foreach ($requiredNames as $name) {
        requireCondition(
            strpos($pbx, $name) !== false,
            "iOS source and XCTest membership"
        );
    }
    
    $sharedContent = file_get_contents(SHARED);
    $iosBridgeContent = file_get_contents(IOS . '/Resources/webview-bridge.js');
    requireCondition(
        $sharedContent === $iosBridgeContent,
        "iOS bridge copy drift"
    );
    
    $info = plist_parse(file_get_contents(IOS . '/TikTokLiveCompanion/Info.plist'));
    requireCondition(
        $info['CFBundleShortVersionString'] === '0.8.2',
        "iOS plist version"
    );
}

$p8Files = glob_recursive(ROOT . '*.p8');
requireCondition(
    empty($p8Files),
    "Apple private key must not be committed"
);

$schema = json_decode(file_get_contents(ROOT . 'plugin-source/mobile-shared/recognition-result.schema.json'), true);
requireCondition(
    $schema['properties']['source']['enum'] === ['microphone', 'webview'],
    "recognition source schema"
);

echo "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions\n";

function plist_parse($data) {
    // Simple plist parser - in real usage you might want a more robust implementation
    $plist = substr($data, strpos($data, '<?xml'));
    return json_decode(json_encode(simplexml_load_string($plist)), true);
}

function glob_recursive($pattern, $flags = 0) {
    $files = glob($pattern, $flags);
    foreach (glob(dirname($pattern).'/*', GLOB_ONLYDIR|GLOB_NOSORT) as $dir) {
        $files = array_merge($files, glob_recursive($dir.'/'.basename($pattern), $flags));
    }
    return $files;
}
