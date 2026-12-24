#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "01f161bece4226b134812be195f089266cd565bc9122ad14472eacde88e2b1c4", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "shell"}
# test_mobile_projects.py — portiert nach shell
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

SCRIPT_PATH=$(realpath -e -- "${BASH_SOURCE[0]}")
ROOT=$(cd -- "$(dirname -- "$SCRIPT_PATH")/../../.." && pwd -P)
IOS="$ROOT/mobile/ios"
ANDROID="$ROOT/mobile/android"
SHARED="$ROOT/plugin-source/mobile-shared/webview-bridge.js"

require() {
    local message=$1
    shift
    if ! "$@"; then
        printf 'AssertionError: %s\n' "$message" >&2
        exit 1
    fi
}

contains_all() {
    local text=$1
    shift
    local needle
    for needle in "$@"; do
        [[ $text == *"$needle"* ]] || return 1
    done
}

contains_none() {
    local text=$1
    shift
    local needle
    for needle in "$@"; do
        [[ $text != *"$needle"* ]] || return 1
    done
}

no_aar_files() {
    local -a files=()
    shopt -s nullglob
    files=( "$1"/*.aar )
    shopt -u nullglob
    (( ${#files[@]} == 0 ))
}

same_files() {
    cmp -s -- "$1" "$2"
}

no_p8_files() {
    local found
    found=$(find "$ROOT" -name '*.p8' -print -quit)
    [[ -z $found ]]
}

plist_version_is_expected() {
    python3 -c 'import plistlib, sys; f = open(sys.argv[1], "rb"); info = plistlib.load(f); f.close(); sys.exit(0 if info["CFBundleShortVersionString"] == "0.8.2" else 1)' "$1"
}

schema_source_is_expected() {
    python3 -c 'import json, sys; f = open(sys.argv[1], encoding="utf-8"); schema = json.load(f); f.close(); sys.exit(0 if schema["properties"]["source"]["enum"] == ["microphone", "webview"] else 1)' "$1"
}

if [[ -d $ANDROID ]]; then
    manifest=$(<"$ANDROID/app/src/main/AndroidManifest.xml")
    gradle=$(<"$ANDROID/app/build.gradle.kts")
    android_webview=$(<"$ANDROID/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt")

    require "Android version contract" contains_all "$gradle" 'minSdk = 21' 'versionName = "0.8.2"'
    require "Android cleartext must be disabled" contains_all "$manifest" 'usesCleartextTraffic="false"'
    require "insecure Android JavaScript interface" contains_none "$android_webview" 'addJavascriptInterface'
    require "origin-restricted Android bridge" contains_all "$android_webview" 'addWebMessageListener' 'ALLOWED_ORIGIN'
    require "ShazamKit AAR must not be committed" no_aar_files "$ANDROID/app/libs"
    require "Android bridge copy drift" same_files "$SHARED" "$ANDROID/app/src/main/res/raw/webview_bridge.js"
fi

if [[ -d $IOS ]]; then
    ios_webview=$(<"$IOS/TikTokLiveCompanion/CompanionWebView.swift")
    pbx=$(<"$IOS/TikTokLiveCompanion.xcodeproj/project.pbxproj")

    require "origin-restricted iOS subframe bridge" contains_all "$ios_webview" 'forMainFrameOnly: false' 'securityOrigin.host == "www.tiktok.com"'
    require "iOS version contract" contains_all "$pbx" 'MARKETING_VERSION = 0.8.2' 'IPHONEOS_DEPLOYMENT_TARGET = 15.0'
    require "iOS source and XCTest membership" contains_all "$pbx" 'StreamNameNormalizer.swift in Sources' 'StreamNameNormalizerTests.swift in Sources' 'MobileUIStructureTests.swift in Sources'
    require "iOS bridge copy drift" same_files "$SHARED" "$IOS/Resources/webview-bridge.js"
    require "iOS plist version" plist_version_is_expected "$IOS/TikTokLiveCompanion/Info.plist"
fi

require "Apple private key must not be committed" no_p8_files
require "recognition source schema" schema_source_is_expected "$ROOT/plugin-source/mobile-shared/recognition-result.schema.json"

printf '%s\n' 'PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions'
