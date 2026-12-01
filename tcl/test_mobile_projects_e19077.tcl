#!/usr/bin/tclsh
# abstraction-provenance: {"artifact_sha256": "6600c4393f0bacca8281b80ef754d1759722663a98d7c9b0c8da0640b8af6fd8", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "tcl"}
# test_mobile_projects.py — portiert nach tcl
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl 8.6 port of test_mobile_projects.py

package require json

proc read_file {filename} {
    set fp [open $filename r]
    set data [read $fp]
    close $fp
    return $data
}

proc read_binary_file {filename} {
    set fp [open $filename rb]
    set data [read $fp]
    close $fp
    return $data
}

proc require {condition message} {
    if {![uplevel #0 expr $condition]} {
        error $message
    }
}

proc file_exists {path} {
    return [file exists $path]
}

proc glob_files {pattern} {
    if {[catch {glob $pattern} files]} {
        return {}
    }
    return $files
}

proc rglob {root pattern} {
    set result {}
    foreach file [glob -nocomplain -directory $root *] {
        if {[file isdirectory $file]} {
            lappend result {*}[rglob $file $pattern]
        } elseif {[string match $pattern [file tail $file]]} {
            lappend result $file
        }
    }
    return $result
}

# Set up paths
set script_dir [file normalize [file dirname [info script]]]
set root [file normalize "$script_dir/../.."]
set ios_path [file join $root mobile ios]
set android_path [file join $root mobile android]
set shared_bridge [file join $root plugin-source mobile-shared webview-bridge.js]

# Check Android project
if {[file_exists $android_path]} {
    set manifest [read_file [file join $android_path app src main AndroidManifest.xml]]
    set gradle [read_file [file join $android_path app build.gradle.kts]]
    set android_webview [read_file [file join $android_path app src main java app tiktoklivecompanion CompanionWebView.kt]]
    
    require {[string first "minSdk = 21" $gradle] != -1 && [string first {versionName = "0.8.2"} $gradle] != -1} "Android version contract"
    require {[string first {usesCleartextTraffic="false"} $manifest] != -1} "Android cleartext must be disabled"
    require {[string first "addJavascriptInterface" $android_webview] == -1} "insecure Android JavaScript interface"
    require {[string first "addWebMessageListener" $android_webview] != -1 && [string first "ALLOWED_ORIGIN" $android_webview] != -1} "origin-restricted Android bridge"
    
    set aar_files [glob_files [file join $android_path app libs *.aar]]
    require {[llength $aar_files] == 0} "ShazamKit AAR must not be committed"
    
    set android_bridge_copy [read_binary_file [file join $android_path app src main res raw webview_bridge.js]]
    set shared_bridge_content [read_binary_file $shared_bridge]
    require {$android_bridge_copy eq $shared_bridge_content} "Android bridge copy drift"
}

# Check iOS project
if {[file_exists $ios_path]} {
    set ios_webview [read_file [file join $ios_path TikTokLiveCompanion CompanionWebView.swift]]
    set pbx [read_file [file join $ios_path TikTokLiveCompanion.xcodeproj project.pbxproj]]
    
    require {[string first "forMainFrameOnly: false" $ios_webview] != -1 && [string first {securityOrigin.host == "www.tiktok.com"} $ios_webview] != -1} "origin-restricted iOS subframe bridge"
    require {[string first "MARKETING_VERSION = 0.8.2" $pbx] != -1 && [string first "IPHONEOS_DEPLOYMENT_TARGET = 15.0" $pbx] != -1} "iOS version contract"
    
    set required_names [list "StreamNameNormalizer.swift in Sources" "StreamNameNormalizerTests.swift in Sources" "MobileUIStructureTests.swift in Sources"]
    set all_present 1
    foreach name $required_names {
        if {[string first $name $pbx] == -1} {
            set all_present 0
            break
        }
    }
    require {$all_present} "iOS source and XCTest membership"
    
    set ios_bridge_copy [read_binary_file [file join $ios_path Resources webview-bridge.js]]
    set shared_bridge_content [read_binary_file $shared_bridge]
    require {$ios_bridge_copy eq $shared_bridge_content} "iOS bridge copy drift"
    
    # Read Info.plist as binary and parse as XML
    set info_plist_data [read_binary_file [file join $ios_path TikTokLiveCompanion Info.plist]]
    # In Tcl we would need to parse the plist, but since we're just checking a simple value,
    # we'll search for it directly in the XML content
    require {[string first "<key>CFBundleShortVersionString</key>" $info_plist_data] != -1 && [string first "<string>0.8.2</string>" $info_plist_data] != -1} "iOS plist version"
}

# Check for forbidden files
set p8_files [rglob $root "*.p8"]
require {[llength $p8_files] == 0} "Apple private key must not be committed"

# Check schema
set schema_file [file join $root plugin-source mobile-shared recognition-result.schema.json]
set schema_json [read_file $schema_file]
set schema [::json::json2dict $schema_json]

# Navigate to properties.source.enum in the schema dict
if {[dict exists $schema properties source enum]} {
    set enum_values [dict get $schema properties source enum]
    require {[lsearch -exact $enum_values microphone] != -1 && [lsearch -exact $enum_values webview] != -1} "recognition source schema"
} else {
    error "recognition source schema"
}

puts "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
