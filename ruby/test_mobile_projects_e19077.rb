#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "1b817f94bc57c328940960e5662040e05b76c9e3f42992799451a3e347e6d1ef", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "ruby"}
# test_mobile_projects.py — portiert nach ruby
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'pathname'

ROOT = Pathname.new(__FILE__).parent.parent.parent
IOS = ROOT.join("mobile", "ios")
ANDROID = ROOT.join("mobile", "android")
SHARED = ROOT.join("plugin-source", "mobile-shared", "webview-bridge.js")


def require_condition(condition, message)
  raise message unless condition
end


if ANDROID.exist?
  manifest = ANDROID.join("app", "src", "main", "AndroidManifest.xml").read
  gradle = ANDROID.join("app", "build.gradle.kts").read
  android_webview = ANDROID.join("app", "src", "main", "java", "app", "tiktoklivecompanion", "CompanionWebView.kt").read
  require_condition(gradle.include?('minSdk = 21') && gradle.include?('versionName = "0.8.2"'), "Android version contract")
  require_condition(manifest.include?('usesCleartextTraffic="false"'), "Android cleartext must be disabled")
  require_condition(!android_webview.include?("addJavascriptInterface"), "insecure Android JavaScript interface")
  require_condition(android_webview.include?("addWebMessageListener") && android_webview.include?("ALLOWED_ORIGIN"), "origin-restricted Android bridge")
  require_condition(ANDROID.join("app", "libs").children.none? { |f| f.extname == ".aar" }, "ShazamKit AAR must not be committed")
  require_condition(SHARED.read == ANDROID.join("app", "src", "main", "res", "raw", "webview_bridge.js").read, "Android bridge copy drift")
end

if IOS.exist?
  ios_webview = IOS.join("TikTokLiveCompanion", "CompanionWebView.swift").read
  pbx = IOS.join("TikTokLiveCompanion.xcodeproj", "project.pbxproj").read
  require_condition(ios_webview.include?("forMainFrameOnly: false") && ios_webview.include?('securityOrigin.host == "www.tiktok.com"'), "origin-restricted iOS subframe bridge")
  require_condition(pbx.include?("MARKETING_VERSION = 0.8.2") && pbx.include?("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract")
  required_names = ["StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources"]
  require_condition(required_names.all? { |name| pbx.include?(name) }, "iOS source and XCTest membership")
  require_condition(SHARED.read == IOS.join("Resources", "webview-bridge.js").read, "iOS bridge copy drift")
  info = IOS.join("TikTokLiveCompanion", "Info.plist").read
  require_condition(JSON.parse(info)["CFBundleShortVersionString"] == "0.8.2", "iOS plist version")
end

require_condition(ROOT.glob("**/*.p8").none?, "Apple private key must not be committed")

schema = JSON.parse(ROOT.join("plugin-source", "mobile-shared", "recognition-result.schema.json").read)
require_condition(schema["properties"]["source"]["enum"] == ["microphone", "webview"], "recognition source schema")
puts "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
