#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "5a84d3a03c06a61913b257e66d5e0f5b6fdfc4e5ff03108acc2af65261b0c9b7", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "tcl"}
# package_artifacts.py — portiert nach tcl
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6
package require zipfile::encode
package require fileutil
package require json
package require sha256

# Define global variables
set scriptDir [file normalize [file dirname [info script]]]
set ROOT [file dirname $scriptDir]
set PROJECT_ROOT [file dirname $ROOT]

# Excluded parts array
array set EXCLUDED_PARTS {}
foreach part {__pycache__ .gradle .kotlin .cxx build DerivedData xcuserdata Pods} {
    set EXCLUDED_PARTS($part) 1
}

proc add_tree {archive source {prefix ""}} {
    global EXCLUDED_PARTS
    
    # Get all files recursively
    set files [glob -nocomplain -dir $source -types f -recursive *]
    
    foreach filepath $files {
        set relpath [fileutil::stripPath $source $filepath]
        
        # Check if any excluded part is in the path
        set skip 0
        foreach part [split $relpath "/"] {
            if {[info exists EXCLUDED_PARTS($part)]} {
                set skip 1
                break
            }
        }
        
        # Skip if it's a .pyc or .aar file
        if {$skip || [string match "*.pyc" $filepath] || [string match "*.aar" $filepath]} {
            continue
        }
        
        set archive_path [file join $prefix $relpath]
        set entry [dict create]
        dict set entry filename $archive_path
        dict set entry datetime {1980 1 1 0 0 0}
        dict set entry compress ZIP_DEFLATED
        
        # Set permissions based on filename
        if {[file tail $filepath] eq "gradlew"} {
            dict set entry attributes [expr {0o100755 << 16}]
        } else {
            dict set entry attributes [expr {0o100644 << 16}]
        }
        
        # Add file content
        set fh [open $filepath rb]
        set data [read $fh]
        close $fh
        dict set entry data $data
        
        $archive add_entry $entry
    }
}

# Parse command line arguments
if {$argc < 2} {
    puts stderr "Usage: $argv0 --output-dir <directory> \[options...\]"
    exit 1
}

# Default values
set output_dir ""
set android_apk ""
set android_source [file join $PROJECT_ROOT mobile android]
set ios_source [file join $PROJECT_ROOT mobile ios]
set native_shared_source [file join $PROJECT_ROOT mobile shared]

# Process arguments manually since we don't have argparse equivalent
set i 0
while {$i < $argc} {
    set arg [lindex $argv $i]
    incr i
    
    switch -- $arg {
        "--output-dir" {
            if {$i >= $argc} {
                error "--output-dir requires an argument"
            }
            set output_dir [lindex $argv $i]
            incr i
        }
        "--android-apk" {
            if {$i >= $argc} {
                error "--android-apk requires an argument"
            }
            set android_apk [lindex $argv $i]
            incr i
        }
        "--android-source" {
            if {$i >= $argc} {
                error "--android-source requires an argument"
            }
            set android_source [lindex $argv $i]
            incr i
        }
        "--ios-source" {
            if {$i >= $argc} {
                error "--ios-source requires an argument"
            }
            set ios_source [lindex $argv $i]
            incr i
        }
        "--native-shared-source" {
            if {$i >= $argc} {
                error "--native-shared-source requires an argument"
            }
            set native_shared_source [lindex $argv $i]
            incr i
        }
        default {
            error "Unknown argument: $arg"
        }
    }
}

if {$output_dir eq ""} {
    error "--output-dir is required"
}

# Create output directory
file mkdir $output_dir
set output_dir [file normalize $output_dir]

# Read manifest to get version
set manifest_file [file join $ROOT browser-extension manifest.json]
if {![file exists $manifest_file]} {
    error "Manifest file not found: $manifest_file"
}
set manifest_fh [open $manifest_file r]
set manifest_data [read $manifest_fh]
close $manifest_fh
set manifest [json::json2dict $manifest_data]
set version [dict get $manifest version]

# Define artifact paths
set extension_zip [file join $output_dir "tiktok-live-companion-extension-${version}.zip"]
set plugin_zip [file join $output_dir "tiktok-live-companion-plugin-${version}.zip"]
set service_zip [file join $output_dir "tiktok-live-companion-service-${version}.zip"]
set ios_source_zip [file join $output_dir "tiktok-live-companion-ios-${version}-source.zip"]
set android_source_zip [file join $output_dir "tiktok-live-companion-android-${version}-source.zip"]
set android_apk_dest [file join $output_dir "tiktok-live-companion-android-${version}.apk"]
set extension_dir [file join $output_dir "tiktok-live-companion-extension-${version}"]
set checksum_file [file join $output_dir "tiktok-live-companion-${version}-SHA256.txt"]

# Validate extension directory location
set resolved_extension_dir [file normalize $extension_dir]
if {[file dirname $resolved_extension_dir] ne $output_dir} {
    error "Refusing to package outside the requested output directory"
}

# Clean up previous extension directory
if {[file exists $extension_dir]} {
    file delete -force $extension_dir
}

# Copy browser-extension and companion-service directories
file copy [file join $ROOT browser-extension] $extension_dir
file copy [file join $ROOT companion-service] [file join $extension_dir companion-service]

# Write Windows batch file
set batch_content "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
set batch_fh [open [file join $extension_dir "Sprachdienst-reparieren.cmd"] w]
puts -nonewline $batch_fh $batch_content
close $batch_fh

# Write package.json
set package_json_dict [dict create \
    name "tiktok-live-companion-extension-package" \
    private true \
    version $version \
    scripts [dict create \
        setup "npm --prefix companion-service run setup --" \
        start "npm --prefix companion-service start" \
        test "npm --prefix companion-service test" \
    ] \
]
set package_json [json::dict2json $package_json_dict]
set package_fh [open [file join $extension_dir package.json] w]
puts $package_fh "$package_json\n"
close $package_fh

# Create extension zip
set ext_archive [zipfile::encode::create]
add_tree $ext_archive $extension_dir
$ext_archive write $extension_zip
$ext_archive destroy

# Create plugin zip
set plugin_archive [zipfile::encode::create]
add_tree $plugin_archive $ROOT "tiktok-live-companion"
$plugin_archive write $plugin_zip
$plugin_archive destroy

# Create service zip
set service_archive [zipfile::encode::create]
add_tree $service_archive [file join $ROOT companion-service]
$service_archive write $service_zip
$service_archive destroy

# Resolve source paths
set ios_source [file normalize $ios_source]
set android_source [file normalize $android_source]
set native_shared [file normalize $native_shared_source]

# Validate source directories
if {![file isdirectory $ios_source] || ![file isdirectory $android_source]} {
    error "--ios-source and --android-source must point to existing source directories"
}

# Validate shared native source
set limiter_header [file join $native_shared native tlc_peak_limiter.h]
if {![file isfile $limiter_header]} {
    error "Shared native limiter source is required for both mobile source packages"
}

# Create iOS source zip
set ios_archive [zipfile::encode::create]
add_tree $ios_archive $ios_source "TikTokLiveCompanion-iOS"
add_tree $ios_archive $native_shared "shared"
$ios_archive write $ios_source_zip
$ios_archive destroy

# Create Android source zip
set android_archive [zipfile::encode::create]
add_tree $android_archive $android_source "TikTokLiveCompanion-Android"
add_tree $android_archive $native_shared "shared"
$android_archive write $android_source_zip
$android_archive destroy

# Handle Android APK if provided
if {$android_apk ne ""} {
    set source_apk [file normalize $android_apk]
    if {![file isfile $source_apk] || [string tolower [file extension $source_apk]] ne ".apk"} {
        error "--android-apk must point to an existing APK"
    }
    
    if {$source_apk ne [file normalize $android_apk_dest]} {
        file copy -force $source_apk $android_apk_dest
    }
}

# Calculate checksums
set artifacts [list $extension_zip $plugin_zip $service_zip $ios_source_zip $android_source_zip]
if {[file exists $android_apk_dest]} {
    lappend artifacts $android_apk_dest
}

set checksums {}
foreach artifact $artifacts {
    set fh [open $artifact rb]
    set data [read $fh]
    close $fh
    set digest [sha256::sha256 -hex $data]
    lappend checksums "$digest  [file tail $artifact]"
}

set checksum_fh [open $checksum_file w]
puts $checksum_fh [join $checksums "\n"]
puts -nonewline $checksum_fh "\n"
close $checksum_fh

# Output result JSON
set result_dict [dict create \
    extension_dir [file normalize $extension_dir] \
    extension_zip [file normalize $extension_zip] \
    plugin_zip [file normalize $plugin_zip] \
    service_zip [file normalize $service_zip] \
    ios_source_zip [file normalize $ios_source_zip] \
    android_source_zip [file normalize $android_source_zip] \
    android_apk [expr {[file exists $android_apk_dest] ? [file normalize $android_apk_dest] : ""}] \
    checksum_file [file normalize $checksum_file] \
    version $version \
]

puts [json::dict2json $result_dict]
