#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "62f249a0e691075c89767007e50090fec6de1d532bccd03aa857997da6eaf562", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "powershell"}
# test_mobile_projects.py — portiert nach powershell
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

$ROOT = Resolve-Path "$PSScriptRoot/../.."
$IOS = Join-Path $ROOT "mobile/ios"
$ANDROID = Join-Path $ROOT "mobile/android"
$SHARED = Join-Path $ROOT "plugin-source/mobile-shared/webview-bridge.js"

function Require($condition, $message) {
    if (-not $condition) {
        throw $message
    }
}

if (Test-Path $ANDROID) {
    $manifest = Get-Content -Path (Join-Path $ANDROID "app/src/main/AndroidManifest.xml") -Encoding UTF8
    $gradle = Get-Content -Path (Join-Path $ANDROID "app/build.gradle.kts") -Encoding UTF8
    $android_webview = Get-Content -Path (Join-Path $ANDROID "app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt") -Encoding UTF8
    
    Require ('minSdk = 21' -in $gradle -and 'versionName = "0.8.2"' -in $gradle) "Android version contract"
    Require ('usesCleartextTraffic="false"' -in $manifest) "Android cleartext must be disabled"
    Require ("addJavascriptInterface" -notin $android_webview) "insecure Android JavaScript interface"
    Require ("addWebMessageListener" -in $android_webview -and "ALLOWED_ORIGIN" -in $android_webview) "origin-restricted Android bridge"
    
    $aarFiles = Get-ChildItem -Path (Join-Path $ANDROID "app/libs") -Filter "*.aar" -ErrorAction SilentlyContinue
    Require (-not $aarFiles) "ShazamKit AAR must not be committed"
    
    $androidBridge = Join-Path $ANDROID "app/src/main/res/raw/webview_bridge.js"
    $sharedBytes = [System.IO.File]::ReadAllBytes($SHARED)
    $androidBytes = [System.IO.File]::ReadAllBytes($androidBridge)
    Require (Compare-Object $sharedBytes $androidBytes -SyncWindow 0) "Android bridge copy drift"
}

if (Test-Path $IOS) {
    $ios_webview = Get-Content -Path (Join-Path $IOS "TikTokLiveCompanion/CompanionWebView.swift") -Encoding UTF8
    $pbx = Get-Content -Path (Join-Path $IOS "TikTokLiveCompanion.xcodeproj/project.pbxproj") -Encoding UTF8
    
    Require ("forMainFrameOnly: false" -in $ios_webview -and "securityOrigin.host == `"www.tiktok.com`"" -in $ios_webview) "origin-restricted iOS subframe bridge"
    Require ("MARKETING_VERSION = 0.8.2" -in $pbx -and "IPHONEOS_DEPLOYMENT_TARGET = 15.0" -in $pbx) "iOS version contract"
    
    $requiredNames = @("StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources")
    $allFound = $true
    foreach ($name in $requiredNames) {
        if ($name -notin $pbx) {
            $allFound = $false
            break
        }
    }
    Require $allFound "iOS source and XCTest membership"
    
    $iosBridge = Join-Path $IOS "Resources/webview-bridge.js"
    $sharedBytes = [System.IO.File]::ReadAllBytes($SHARED)
    $iosBytes = [System.IO.File]::ReadAllBytes($iosBridge)
    Require (Compare-Object $sharedBytes $iosBytes -SyncWindow 0) "iOS bridge copy drift"
    
    $infoPlistPath = Join-Path $IOS "TikTokLiveCompanion/Info.plist"
    $info = ConvertFrom-StringData (Get-Content $infoPlistPath -Raw)
    # Note: This is a simplified approach. For full plist support, we'd need to parse XML properly
    # For now, we'll read as text and search for the version string
    $infoContent = Get-Content $infoPlistPath -Raw
    Require ($infoContent -match "<key>CFBundleShortVersionString</key>\s*<string>0.8.2</string>") "iOS plist version"
}

$p8Files = Get-ChildItem -Path $ROOT -Recurse -Filter "*.p8" -ErrorAction SilentlyContinue
Require (-not $p8Files) "Apple private key must not be committed"

$schemaPath = Join-Path $ROOT "plugin-source/mobile-shared/recognition-result.schema.json"
$schemaContent = Get-Content $schemaPath -Encoding UTF8 -Raw
$schema = $schemaContent | ConvertFrom-Json
$expectedEnum = @("microphone", "webview")
$actualEnum = $schema.properties.source.enum
$enumsMatch = $true
if ($actualEnum.Count -ne $expectedEnum.Count) {
    $enumsMatch = $false
} else {
    foreach ($item in $expectedEnum) {
        if ($item -notin $actualEnum) {
            $enumsMatch = $false
            break
        }
    }
}
Require $enumsMatch "recognition source schema"

Write-Output "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
