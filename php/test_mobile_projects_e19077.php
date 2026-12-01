<?php
// abstraction-provenance: {"artifact_sha256": "2751d8e4e8d2dcb89b81e1dfe5b2b8bbf4c47f2fc5eba2c35e99febdbbc2c00f", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "php"}
// test_mobile_projects.py — portiert nach php
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
function requireCondition($condition, $message) {
    if (!$condition) {
        throw new Exception($message);
    }
}

$root = realpath(__DIR__ . '/../../');
$ios = $root . '/mobile/ios';
$android = $root . '/mobile/android';
$shared = $root . '/plugin-source/mobile-shared/webview-bridge.js';

if (file_exists($android)) {
    $manifest = file_get_contents($android . '/app/src/main/AndroidManifest.xml');
    $gradle = file_get_contents($android . '/app/build.gradle.kts');
    $androidWebview = file_get_contents($android . '/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt');
    
    requireCondition(strpos($gradle, 'minSdk = 21') !== false && strpos($gradle, 'versionName = "0.8.2"') !== false, "Android version contract");
    requireCondition(strpos($manifest, 'usesCleartextTraffic="false"') !== false, "Android cleartext must be disabled");
    requireCondition(strpos($androidWebview, "addJavascriptInterface") === false, "insecure Android JavaScript interface");
    requireCondition(strpos($androidWebview, "addWebMessageListener") !== false && strpos($androidWebview, "ALLOWED_ORIGIN") !== false, "origin-restricted Android bridge");
    
    $aarFiles = glob($android . '/app/libs/*.aar');
    requireCondition(empty($aarFiles), "ShazamKit AAR must not be committed");
    
    $sharedBytes = file_get_contents($shared);
    $androidBridgeBytes = file_get_contents($android . '/app/src/main/res/raw/webview_bridge.js');
    requireCondition($sharedBytes === $androidBridgeBytes, "Android bridge copy drift");
}

if (file_exists($ios)) {
    $iosWebview = file_get_contents($ios . '/TikTokLiveCompanion/CompanionWebView.swift');
    $pbx = file_get_contents($ios . '/TikTokLiveCompanion.xcodeproj/project.pbxproj');
    
    requireCondition(strpos($iosWebview, "forMainFrameOnly: false") !== false && strpos($iosWebview, "securityOrigin.host == \"www.tiktok.com\"") !== false, "origin-restricted iOS subframe bridge");
    requireCondition(strpos($pbx, "MARKETING_VERSION = 0.8.2") !== false && strpos($pbx, "IPHONEOS_DEPLOYMENT_TARGET = 15.0") !== false, "iOS version contract");
    
    $requiredNames = [
        "StreamNameNormalizer.swift in Sources",
        "StreamNameNormalizerTests.swift in Sources", 
        "MobileUIStructureTests.swift in Sources"
    ];
    foreach ($requiredNames as $name) {
        requireCondition(strpos($pbx, $name) !== false, "iOS source and XCTest membership");
    }
    
    $sharedBytes = file_get_contents($shared);
    $iosBridgeBytes = file_get_contents($ios . '/Resources/webview-bridge.js');
    requireCondition($sharedBytes === $iosBridgeBytes, "iOS bridge copy drift");
    
    $infoPlist = plist_parse_file($ios . '/TikTokLiveCompanion/Info.plist');
    requireCondition($infoPlist['CFBundleShortVersionString'] === '0.8.2', "iOS plist version");
}

$p8Files = glob_recursive($root . '/*.p8');
requireCondition(empty($p8Files), "Apple private key must not be committed");

$schema = json_decode(file_get_contents($root . '/plugin-source/mobile-shared/recognition-result.schema.json'), true);
requireCondition($schema['properties']['source']['enum'] === ['microphone', 'webview'], "recognition source schema");

echo "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions\n";

// Helper functions
function plist_parse_file($filename) {
    $content = file_get_contents($filename);
    // Simple plist parser - assumes XML format plist
    $xml = simplexml_load_string($content);
    return plist_to_array($xml);
}

function plist_to_array($xml) {
    $result = [];
    foreach ($xml->dict->key as $index => $key) {
        $value = $xml->dict->children()[$index * 2 + 1];
        if ($value->getName() === 'string') {
            $result[(string)$key] = (string)$value;
        } elseif ($value->getName() === 'integer') {
            $result[(string)$key] = (int)$value;
        }
    }
    return $result;
}

function glob_recursive($pattern, $flags = 0) {
    $files = glob($pattern, $flags);
    foreach (glob(dirname($pattern).'/*', GLOB_ONLYDIR|GLOB_NOSORT) as $dir) {
        $files = array_merge($files, glob_recursive($dir.'/'.basename($pattern), $flags));
    }
    return $files;
}
