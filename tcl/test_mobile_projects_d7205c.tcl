#!/usr/bin/tclsh
# abstraction-provenance: {"artifact_sha256": "4e6bd59f4529aef11c32fae232193b30b16bc073b4178d17f44ab09235e56215", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "tcl"}
# test_mobile_projects.py — portiert nach tcl
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl does not have built-in JSON or plist support, so we'll use exec to call external tools
# We assume jq is available for JSON processing and plutil for plist processing on macOS

proc require {condition message} {
    if {![uplevel #0 expr $condition]} {
        error $message
    }
}

# Get the root directory (3 levels up from this script)
set scriptDir [file normalize [file dirname [info script]]]
set ROOT [file normalize "$scriptDir/../../.."]

set IOS [file join $ROOT mobile ios]
set ANDROID [file join $ROOT mobile android]
set SHARED [file join $ROOT plugin-source mobile-shared webview-bridge.js]

# Check Android project
if {[file exists $ANDROID]} {
    set manifestFile [file join $ANDROID app src main AndroidManifest.xml]
    set gradleFile [file join $ANDROID app build.gradle.kts]
    set webViewFile [file join $ANDROID app src main java app tiktoklivecompanion CompanionWebView.kt]
    
    set manifest [readFile $manifestFile]
    set gradle [readFile $gradleFile]
    set android_webview [readFile $webViewFile]
    
    require {[string match "*minSdk = 21*" $gradle] && [string match "*versionName = \"0.8.2\"*" $gradle]} "Android version contract"
    require {[string match "*usesCleartextTraffic=\"false\"*" $manifest]} "Android cleartext must be disabled"
    require {![string match "*addJavascriptInterface*" $android_webview]} "insecure Android JavaScript interface"
    require {[string match "*addWebMessageListener*" $android_webview] && [string match "*ALLOWED_ORIGIN*" $android_webview]} "origin-restricted Android bridge"
    
    # Check that no .aar files exist in libs directory
    set aarFiles [glob -nocomplain [file join $ANDROID app libs *.aar]]
    require {[llength $aarFiles] == 0} "ShazamKit AAR must not be committed"
    
    # Compare shared file with Android resource copy
    set androidBridge [file join $ANDROID app src main res raw webview_bridge.js]
    require {[readBinaryFile $SHARED] eq [readBinaryFile $androidBridge]} "Android bridge copy drift"
}

# Check iOS project
if {[file exists $IOS]} {
    set iosWebViewFile [file join $IOS TikTokLiveCompanion CompanionWebView.swift]
    set pbxFile [file join $IOS TikTokLiveCompanion.xcodeproj project.pbxproj]
    
    set ios_webview [readFile $iosWebViewFile]
    set pbx [readFile $pbxFile]
    
    require {[string match "*forMainFrameOnly: false*" $ios_webview] && [string match "*securityOrigin.host == \"www.tiktok.com\"*" $ios_webview]} "origin-restricted iOS subframe bridge"
    require {[string match "*MARKETING_VERSION = 0.8.2*" $pbx] && [string match "*IPHONEOS_DEPLOYMENT_TARGET = 15.0*" $pbx]} "iOS version contract"
    
    # Check source and test file memberships
    set requiredNames {
        "StreamNameNormalizer.swift in Sources"
        "StreamNameNormalizerTests.swift in Sources" 
        "MobileUIStructureTests.swift in Sources"
    }
    
    set allPresent 1
    foreach name $requiredNames {
        if {![string match "*$name*" $pbx]} {
            set allPresent 0
            break
        }
    }
    require {$allPresent} "iOS source and XCTest membership"
    
    # Compare shared file with iOS resource copy
    set iosBridge [file join $IOS Resources webview-bridge.js]
    require {[readBinaryFile $SHARED] eq [readBinaryFile $iosBridge]} "iOS bridge copy drift"
    
    # Check Info.plist version using plutil
    set infoPlist [file join $IOS TikTokLiveCompanion Info.plist]
    if {[catch {exec plutil -extract CFBundleShortVersionString raw $infoPlist} version]} {
        error "Failed to read iOS version from plist"
    }
    require {$version eq "0.8.2"} "iOS plist version"
}

# Check for Apple private keys
set p8Files [glob -nocomplain [file join $ROOT *.p8]]
set recursiveP8 [glob -nocomplain [file join $ROOT * *.p8]]
set allP8 [concat $p8Files $recursiveP8]
require {[llength $allP8] == 0} "Apple private key must not be committed"

# Check recognition schema
set schemaFile [file join $ROOT plugin-source mobile-shared recognition-result.schema.json]
if {[catch {exec jq -r ".properties.source.enum | join(\",\")" $schemaFile} enumValues]} {
    error "Failed to parse recognition schema"
}
require {$enumValues eq "microphone,webview"} "recognition source schema"

puts "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"

# Helper procedures
proc readFile {filename} {
    if {![file readable $filename]} {
        error "Cannot read file: $filename"
    }
    set fh [open $filename r]
    fconfigure $fh -encoding utf-8
    set content [read $fh]
    close $fh
    return $content
}

proc readBinaryFile {filename} {
    if {![file readable $filename]} {
        error "Cannot read file: $filename"
    }
    set fh [open $filename rb]
    set content [read $fh]
    close $fh
    return $content
}
