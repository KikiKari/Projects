#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "b9d190a56af0e4c8d02670f7b9aafef407f7e9a0570240b93966029ab077f253", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "javascript"}
// test_mobile_projects.py — portiert nach javascript
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const ROOT = path.resolve(__dirname, '..', '..');
const IOS = path.join(ROOT, 'mobile', 'ios');
const ANDROID = path.join(ROOT, 'mobile', 'android');
const SHARED = path.join(ROOT, 'plugin-source', 'mobile-shared', 'webview-bridge.js');

function require(condition, message) {
    if (!condition) {
        throw new Error(message);
    }
}

if (fs.existsSync(ANDROID)) {
    const manifest = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'AndroidManifest.xml'), 'utf-8');
    const gradle = fs.readFileSync(path.join(ANDROID, 'app', 'build.gradle.kts'), 'utf-8');
    const android_webview = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'java', 'app', 'tiktoklivecompanion', 'CompanionWebView.kt'), 'utf-8');
    require(gradle.includes('minSdk = 21') && gradle.includes('versionName = "0.8.2"'), "Android version contract");
    require(manifest.includes('usesCleartextTraffic="false"'), "Android cleartext must be disabled");
    require(!android_webview.includes("addJavascriptInterface"), "insecure Android JavaScript interface");
    require(android_webview.includes("addWebMessageListener") && android_webview.includes("ALLOWED_ORIGIN"), "origin-restricted Android bridge");
    const aarFiles = fs.readdirSync(path.join(ANDROID, 'app', 'libs')).filter(file => file.endsWith('.aar'));
    require(aarFiles.length === 0, "ShazamKit AAR must not be committed");
    const sharedBytes = fs.readFileSync(SHARED);
    const androidBridgeBytes = fs.readFileSync(path.join(ANDROID, 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js'));
    require(sharedBytes.equals(androidBridgeBytes), "Android bridge copy drift");
}

if (fs.existsSync(IOS)) {
    const ios_webview = fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion', 'CompanionWebView.swift'), 'utf-8');
    const pbx = fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion.xcodeproj', 'project.pbxproj'), 'utf-8');
    require(ios_webview.includes("forMainFrameOnly: false") && ios_webview.includes('securityOrigin.host == "www.tiktok.com"'), "origin-restricted iOS subframe bridge");
    require(pbx.includes("MARKETING_VERSION = 0.8.2") && pbx.includes("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract");
    require(["StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources"].every(name => pbx.includes(name)), "iOS source and XCTest membership");
    const sharedBytes = fs.readFileSync(SHARED);
    const iosBridgeBytes = fs.readFileSync(path.join(IOS, 'Resources', 'webview-bridge.js'));
    require(sharedBytes.equals(iosBridgeBytes), "iOS bridge copy drift");
    const info = plist.parse(fs.readFileSync(path.join(IOS, 'TikTokLiveCompanion', 'Info.plist'), 'utf-8'));
    require(info.CFBundleShortVersionString === "0.8.2", "iOS plist version");
}

const p8Files = [];
function walkDir(dir) {
    const files = fs.readdirSync(dir);
    for (const file of files) {
        const filePath = path.join(dir, file);
        const stat = fs.statSync(filePath);
        if (stat.isDirectory()) {
            walkDir(filePath);
        } else if (file.endsWith('.p8')) {
            p8Files.push(filePath);
        }
    }
}
walkDir(ROOT);
require(p8Files.length === 0, "Apple private key must not be committed");

const schema = JSON.parse(fs.readFileSync(path.join(ROOT, 'plugin-source', 'mobile-shared', 'recognition-result.schema.json'), 'utf-8'));
require(JSON.stringify(schema.properties.source.enum) === JSON.stringify(["microphone", "webview"]), "recognition source schema");
console.log("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions");
