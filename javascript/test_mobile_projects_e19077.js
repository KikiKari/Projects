#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "b192f6d31da841b4741271fd96b6e4acfa8808613d17c6460286a817f0b41366", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "javascript"}
// test_mobile_projects.py — portiert nach javascript
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const IOS = path.join(ROOT, 'mobile', 'ios');
const ANDROID = path.join(ROOT, 'mobile', 'android');
const SHARED = path.join(ROOT, 'plugin-source', 'mobile-shared', 'webview-bridge.js');

function requireCondition(condition, message) {
    if (!condition) {
        throw new Error(message);
    }
}

if (fs.existsSync(ANDROID)) {
    const manifest = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'AndroidManifest.xml'), 'utf8');
    const gradle = fs.readFileSync(path.join(ANDROID, 'app', 'build.gradle.kts'), 'utf8');
    const android_webview = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'java', 'app', 'tiktoklivecompanion', 'CompanionWebView.kt'), 'utf8');
    
    requireCondition(gradle.includes('minSdk = 21') && gradle.includes('versionName = "0.8.2"'), "Android version contract");
    requireCondition(manifest.includes('usesCleartextTraffic="false"'), "Android cleartext must be disabled");
    requireCondition(!android_webview.includes("addJavascriptInterface"), "insecure Android JavaScript interface");
    requireCondition(android_webview.includes("addWebMessageListener") && android_webview.includes("ALLOWED_ORIGIN"), "origin-restricted Android bridge");
    
    const aarFiles = fs.readdirSync(path.join(ANDROID, 'app', 'libs')).filter(file => file.endsWith('.aar'));
    requireCondition(aarFiles.length === 0, "ShazamKit AAR must not be committed");
    
    const sharedContent = fs.readFileSync(SHARED);
    const androidBridgeContent = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js'));
    requireCondition(sharedContent.equals(androidBridgeContent), "Android bridge copy drift");
}

if (fs.existsSync(IOS)) {
    const ios_webview = fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion', 'CompanionWebView.swift'), 'utf8');
    const pbx = fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion.xcodeproj', 'project.pbxproj'), 'utf8');
    
    requireCondition(ios_webview.includes("forMainFrameOnly: false") && ios_webview.includes('securityOrigin.host == "www.tiktok.com"'), "origin-restricted iOS subframe bridge");
    requireCondition(pbx.includes("MARKETING_VERSION = 0.8.2") && pbx.includes("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract");
    
    const requiredNames = [
        "StreamNameNormalizer.swift in Sources", 
        "StreamNameNormalizerTests.swift in Sources", 
        "MobileUIStructureTests.swift in Sources"
    ];
    requireCondition(requiredNames.every(name => pbx.includes(name)), "iOS source and XCTest membership");
    
    const sharedContent = fs.readFileSync(SHARED);
    const iosBridgeContent = fs.readFileSync(path.join(IOS, 'Resources', 'webview-bridge.js'));
    requireCondition(sharedContent.equals(iosBridgeContent), "iOS bridge copy drift");
    
    const infoPlist = fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion', 'Info.plist'));
    const info = require('plist').parse(infoPlist.toString());
    requireCondition(info.CFBundleShortVersionString === "0.8.2", "iOS plist version");
}

const p8Files = [];
function findP8Files(dir) {
    const files = fs.readdirSync(dir);
    for (const file of files) {
        const filePath = path.join(dir, file);
        const stat = fs.statSync(filePath);
        if (stat.isDirectory()) {
            findP8Files(filePath);
        } else if (file.endsWith('.p8')) {
            p8Files.push(filePath);
        }
    }
}
findP8Files(ROOT);
requireCondition(p8Files.length === 0, "Apple private key must not be committed");

const schemaPath = path.join(ROOT, 'plugin-source', 'mobile-shared', 'recognition-result.schema.json');
const schema = JSON.parse(fs.readFileSync(schemaPath, 'utf8'));
requireCondition(
    schema.properties.source.enum.length === 2 && 
    schema.properties.source.enum.includes("microphone") && 
    schema.properties.source.enum.includes("webview"), 
    "recognition source schema"
);

console.log("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions");
