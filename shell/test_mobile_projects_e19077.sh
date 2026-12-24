#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "d311cfdfc911677325e7b04322bc267f6007f39951d22567d7909f55ea6a2f09", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "shell"}
# test_mobile_projects.py — portiert nach shell
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

SCRIPT_PATH=$(realpath -- "${BASH_SOURCE[0]}")
ROOT=$(dirname "$(dirname "$(dirname "$SCRIPT_PATH")")")
IOS="$ROOT/mobile/ios"
ANDROID="$ROOT/mobile/android"
SHARED="$ROOT/plugin-source/mobile-shared/webview-bridge.js"

require() {
    local message=$1
    shift
    if ! "$@"; then
        printf 'AssertionError: %s\n' "$message" >&2
        return 1
    fi
}

contains() {
    grep -Fq -- "$2" "$1"
}

not_contains() {
    ! grep -Fq -- "$2" "$1"
}

android_version_contract() {
    contains "$1" 'minSdk = 21' &&
        contains "$1" 'versionName = "0.8.2"'
}

android_origin_bridge() {
    contains "$1" 'addWebMessageListener' &&
        contains "$1" 'ALLOWED_ORIGIN'
}

no_aar_files() {
    local -a matches
    shopt -s nullglob
    matches=("$ANDROID/app/libs/"*.aar)
    shopt -u nullglob
    ((${#matches[@]} == 0))
}

ios_origin_bridge() {
    contains "$1" 'forMainFrameOnly: false' &&
        contains "$1" 'securityOrigin.host == "www.tiktok.com"'
}

ios_version_contract() {
    contains "$1" 'MARKETING_VERSION = 0.8.2' &&
        contains "$1" 'IPHONEOS_DEPLOYMENT_TARGET = 15.0'
}

ios_source_membership() {
    contains "$1" 'StreamNameNormalizer.swift in Sources' &&
        contains "$1" 'StreamNameNormalizerTests.swift in Sources' &&
        contains "$1" 'MobileUIStructureTests.swift in Sources'
}

plist_version_matches() {
    python3 - "$1" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as handle:
    info = plistlib.load(handle)
if info["CFBundleShortVersionString"] != "0.8.2":
    sys.exit(1)
PY
}

schema_source_matches() {
    python3 - "$1" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    schema = json.load(handle)
if schema["properties"]["source"]["enum"] != ["microphone", "webview"]:
    sys.exit(1)
PY
}

no_p8_files() {
    local match
    match=$(find "$ROOT" -name '*.p8' -print -quit)
    [[ -z $match ]]
}

if [[ -e $ANDROID ]]; then
    MANIFEST="$ANDROID/app/src/main/AndroidManifest.xml"
    GRADLE="$ANDROID/app/build.gradle.kts"
    ANDROID_WEBVIEW="$ANDROID/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt"

    require "Android version contract" android_version_contract "$GRADLE"
    require "Android cleartext must be disabled" contains "$MANIFEST" 'usesCleartextTraffic="false"'
    require "insecure Android JavaScript interface" not_contains "$ANDROID_WEBVIEW" 'addJavascriptInterface'
    require "origin-restricted Android bridge" android_origin_bridge "$ANDROID_WEBVIEW"
    require "ShazamKit AAR must not be committed" no_aar_files
    require "Android bridge copy drift" cmp -s -- "$SHARED" "$ANDROID/app/src/main/res/raw/webview_bridge.js"
fi

if [[ -e $IOS ]]; then
    IOS_WEBVIEW="$IOS/TikTokLiveCompanion/CompanionWebView.swift"
    PBX="$IOS/TikTokLiveCompanion.xcodeproj/project.pbxproj"

    require "origin-restricted iOS subframe bridge" ios_origin_bridge "$IOS_WEBVIEW"
    require "iOS version contract" ios_version_contract "$PBX"
    require "iOS source and XCTest membership" ios_source_membership "$PBX"
    require "iOS bridge copy drift" cmp -s -- "$SHARED" "$IOS/Resources/webview-bridge.js"
    require "iOS plist version" plist_version_matches "$IOS/TikTokLiveCompanion/Info.plist"
fi

require "Apple private key must not be committed" no_p8_files
require "recognition source schema" schema_source_matches "$ROOT/plugin-source/mobile-shared/recognition-result.schema.json"

printf '%s\n' 'PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions'
