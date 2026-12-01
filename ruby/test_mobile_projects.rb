#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "28b6a86a5601f71cbaf2245d31e7bc36439788ddcea45a8f25a8217b92564b42", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "ruby"}
# test_mobile_projects.py — portiert nach ruby
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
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
  require_condition(SHARED.read == ANDROID.join("app", "src", "main", "res", "raw", "webview-bridge.js").read, "Android bridge copy drift")
end

if IOS.exist?
  ios_webview = IOS.join("TikTokLiveCompanion", "CompanionWebView.swift").read
  pbx = IOS.join("TikTokLiveCompanion.xcodeproj", "project.pbxproj").read
  require_condition(ios_webview.include?("forMainFrameOnly: false") && ios_webview.include?('securityOrigin.host == "www.tiktok.com"'), "origin-restricted iOS subframe bridge")
  require_condition(pbx.include?("MARKETING_VERSION = 0.8.2") && pbx.include?("IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract")
  require_condition(["StreamNameNormalizer.swift in Sources", "StreamNameNormalizerTests.swift in Sources", "MobileUIStructureTests.swift in Sources"].all? { |name| pbx.include?(name) }, "iOS source and XCTest membership")
  require_condition(SHARED.read == IOS.join("Resources", "webview-bridge.js").read, "iOS bridge copy drift")
  info = JSON.parse(IOS.join("TikTokLiveCompanion", "Info.plist").read)
  require_condition(info["CFBundleShortVersionString"] == "0.8.2", "iOS plist version")
end

require_condition(ROOT.glob("**/*.p8").none?, "Apple private key must not be committed")

schema = JSON.parse(ROOT.join("plugin-source", "mobile-shared", "recognition-result.schema.json").read)
require_condition(schema["properties"]["source"]["enum"] == ["microphone", "webview"], "recognition source schema")
puts "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
