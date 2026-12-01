#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b04390bdc09e16c3a800161b064dcb74809991248a4132dca993fafe3611da2d", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "powershell"}
# test_mobile_projects.py — portiert nach powershell
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

# Define paths
$ScriptPath = $MyInvocation.MyCommand.Path
$ROOT = Resolve-Path (Join-Path $PSScriptRoot ".." "..")
$IOS = Join-Path $ROOT "mobile" "ios"
$ANDROID = Join-Path $ROOT "mobile" "android"
$SHARED = Join-Path $ROOT "plugin-source" "mobile-shared" "webview-bridge.js"

function Require {
    param(
        [bool]$Condition,
        [string]$Message
    )
    if (-not $Condition) {
        throw $Message
    }
}

# Android checks
if (Test-Path $ANDROID) {
    $manifest = Get-Content -Path (Join-Path $ANDROID "app" "src" "main" "AndroidManifest.xml") -Raw
    $gradle = Get-Content -Path (Join-Path $ANDROID "app" "build.gradle.kts") -Raw
    $android_webview = Get-Content -Path (Join-Path $ANDROID "app" "src" "main" "java" "app" "tiktoklivecompanion" "CompanionWebView.kt") -Raw
    
    Require ($gradle -like "*minSdk = 21*" -and $gradle -like "*versionName = `"0.8.2`"*") "Android version contract"
    Require ($manifest -like '*usesCleartextTraffic="false"*') "Android cleartext must be disabled"
    Require ($android_webview -notlike "*addJavascriptInterface*") "insecure Android JavaScript interface"
    Require ($android_webview -like "*addWebMessageListener*" -and $android_webview -like "*ALLOWED_ORIGIN*") "origin-restricted Android bridge"
    
    $aarFiles = Get-ChildItem -Path (Join-Path $ANDROID "app" "libs") -Filter "*.aar" -Recurse
    Require ($aarFiles.Count -eq 0) "ShazamKit AAR must not be committed"
    
    $androidBridgePath = Join-Path $ANDROID "app" "src" "main" "res" "raw" "webview_bridge.js"
    $sharedBytes = Get-Content -Path $SHARED -Encoding Byte
    $androidBridgeBytes = Get-Content -Path $androidBridgePath -Encoding Byte
    Require ([System.Linq.Enumerable]::SequenceEqual($sharedBytes, $androidBridgeBytes)) "Android bridge copy drift"
}

# iOS checks
if (Test-Path $IOS) {
    $ios_webview = Get-Content -Path (Join-Path $IOS "TikTokLiveCompanion" "CompanionWebView.swift") -Raw
    $pbx = Get-Content -Path (Join-Path $IOS "TikTokLiveCompanion.xcodeproj" "project.pbxproj") -Raw
    
    Require ($ios_webview -like "*forMainFrameOnly: false*" -and $ios_webview -like "*securityOrigin.host == `"www.tiktok.com`"*") "origin-restricted iOS subframe bridge"
    Require ($pbx -like "*MARKETING_VERSION = 0.8.2*" -and $pbx -like "*IPHONEOS_DEPLOYMENT_TARGET = 15.0*") "iOS version contract"
    
    $requiredNames = @("StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources")
    $allFound = $true
    foreach ($name in $requiredNames) {
        if ($pbx -notlike "*$name*") {
            $allFound = $false
            break
        }
    }
    Require $allFound "iOS source and XCTest membership"
    
    $iosBridgePath = Join-Path $IOS "Resources" "webview-bridge.js"
    $sharedBytes = Get-Content -Path $SHARED -Encoding Byte
    $iosBridgeBytes = Get-Content -Path $iosBridgePath -Encoding Byte
    Require ([System.Linq.Enumerable]::SequenceEqual($sharedBytes, $iosBridgeBytes)) "iOS bridge copy drift"
    
    $infoPlistPath = Join-Path $IOS "TikTokLiveCompanion" "Info.plist"
    $info = ConvertFrom-StringData (Get-Content -Path $infoPlistPath -Raw)
    # Note: PowerShell doesn't have native plist support, so we'll read it as XML
    [xml]$infoXml = Get-Content -Path $infoPlistPath
    $version = ($infoXml.dict.key | Where-Object { $_ -eq "CFBundleShortVersionString" } | ForEach-Object { $infoXml.dict.SelectSingleNode("string[$(($_.ParentNode.key.IndexOf($_))+1)]").InnerText })
    Require ($version -eq "0.8.2") "iOS plist version"
}

# Check for .p8 files
$p8Files = Get-ChildItem -Path $ROOT -Recurse -Filter "*.p8" -ErrorAction SilentlyContinue
Require ($p8Files.Count -eq 0) "Apple private key must not be committed"

# Schema check
$schemaPath = Join-Path $ROOT "plugin-source" "mobile-shared" "recognition-result.schema.json"
$schema = Get-Content -Path $schemaPath -Raw | ConvertFrom-Json
$expectedEnum = @("microphone", "webview")
$actualEnum = $schema.properties.source.enum
Require ((Compare-Object $expectedEnum $actualEnum) -eq $null) "recognition source schema"

Write-Host "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
