#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "3f667872b1716e3c4029d4db69e3e2f9bb8c81e95ce8c4376819ebef28716731", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "tcl"}
# package_artifacts.py — portiert nach tcl
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6
package require fileutil
package require zipfile::encode
package require sha256
package require json

# Define global variables
set scriptDir [file normalize [file dirname [info script]]]
set ROOT [file normalize "$scriptDir/../.."]
set PROJECT_ROOT [file normalize "$ROOT/.."]
array set EXCLUDED_PARTS [list __pycache__ {} .gradle {} .kotlin {} .cxx {} build {} DerivedData {} xcuserdata {} Pods {}]

proc addTree {archive source prefix} {
    global EXCLUDED_PARTS
    
    # Get all files recursively
    set files [lsort [glob -nocomplain -dir $source -types f -r *]]
    
    foreach filePath $files {
        # Check if file should be excluded
        set shouldExclude 0
        set parts [split [file relative $source $filePath] "/"]
        foreach part $parts {
            if {[info exists EXCLUDED_PARTS($part)]} {
                set shouldExclude 1
                break
            }
        }
        
        # Check file extension
        if {!$shouldExclude && [string match "*.pyc" $filePath]} {
            set shouldExclude 1
        }
        if {!$shouldExclude && [string match "*.aar" $filePath]} {
            set shouldExclude 1
        }
        
        if {!$shouldExclude} {
            set relativePath [fileutil::stripPath $source $filePath]
            set archivePath [file join $prefix $relativePath]
            
            # Create zip entry with fixed timestamp
            set entry [zipfile::encode::entry new $archivePath]
            $entry configure -time {1980 1 1 0 0 0}
            $entry configure -method deflate
            
            # Set permissions based on filename
            if {[file tail $filePath] eq "gradlew"} {
                $entry configure -permissions 0755
            } else {
                $entry configure -permissions 0644
            }
            
            # Add file content
            set fd [open $filePath rb]
            set content [read $fd]
            close $fd
            $entry configure -data $content
            $archive addEntry $entry
        }
    }
}

# Parse command line arguments
proc parseArgs {} {
    global argv PROJECT_ROOT
    
    array set args [list \
        outputDir "" \
        androidApk "" \
        androidSource [file normalize "$PROJECT_ROOT/mobile/android"] \
        iosSource [file normalize "$PROJECT_ROOT/mobile/ios"] \
        nativeSharedSource [file normalize "$PROJECT_ROOT/mobile/shared"] \
    ]
    
    for {set i 0} {$i < [llength $argv]} {incr i} {
        set arg [lindex $argv $i]
        switch -exact -- $arg {
            --output-dir {
                incr i
                set args(outputDir) [file normalize [lindex $argv $i]]
            }
            --android-apk {
                incr i
                set args(androidApk) [file normalize [lindex $argv $i]]
            }
            --android-source {
                incr i
                set args(androidSource) [file normalize [lindex $argv $i]]
            }
            --ios-source {
                incr i
                set args(iosSource) [file normalize [lindex $argv $i]]
            }
            --native-shared-source {
                incr i
                set args(nativeSharedSource) [file normalize [lindex $argv $i]]
            }
            default {
                error "Unknown argument: $arg"
            }
        }
    }
    
    if {$args(outputDir) eq ""} {
        error "--output-dir is required"
    }
    
    return [array get args]
}

# Main execution
proc main {} {
    global ROOT PROJECT_ROOT
    
    # Parse arguments
    array set args [parseArgs]
    
    # Create output directory
    file mkdir $args(outputDir)
    set outputDir [file normalize $args(outputDir)]
    
    # Read manifest to get version
    set manifestFile [file join $ROOT browser-extension manifest.json]
    set manifestFd [open $manifestFile r]
    set manifestContent [read $manifestFd]
    close $manifestFd
    set manifest [json::json2dict $manifestContent]
    set version [dict get $manifest version]
    
    # Define output paths
    set extensionZip [file join $outputDir "tiktok-live-companion-extension-$version.zip"]
    set pluginZip [file join $outputDir "tiktok-live-companion-plugin-$version.zip"]
    set serviceZip [file join $outputDir "tiktok-live-companion-service-$version.zip"]
    set iosSourceZip [file join $outputDir "tiktok-live-companion-ios-$version-source.zip"]
    set androidSourceZip [file join $outputDir "tiktok-live-companion-android-$version-source.zip"]
    set androidApk [file join $outputDir "tiktok-live-companion-android-$version.apk"]
    set extensionDir [file join $outputDir "tiktok-live-companion-extension-$version"]
    set checksumFile [file join $outputDir "tiktok-live-companion-$version-SHA256.txt"]
    
    # Validate extension directory location
    set resolvedExtensionDir [file normalize $extensionDir]
    if {[file dirname $resolvedExtensionDir] ne $outputDir} {
        error "Refusing to package outside the requested output directory"
    }
    
    # Clean up previous extension directory
    if {[file exists $extensionDir]} {
        file delete -force $extensionDir
    }
    
    # Copy browser extension and companion service
    file copy -force [file join $ROOT browser-extension] $extensionDir
    file copy -force [file join $ROOT companion-service] [file join $extensionDir companion-service]
    
    # Create Windows batch file
    set batchFile [file join $extensionDir "Sprachdienst-reparieren.cmd"]
    set batchFd [open $batchFile w]
    puts $batchFd "@echo off\r"
    puts $batchFd {call "%~dp0companion-service\Sprachdienst-reparieren.cmd"}
    puts $batchFd ""
    close $batchFd
    
    # Create package.json
    set packageJson [dict create \
        name "tiktok-live-companion-extension-package" \
        private true \
        version $version \
        scripts [dict create \
            setup "npm --prefix companion-service run setup --" \
            start "npm --prefix companion-service start" \
            test "npm --prefix companion-service test" \
        ] \
    ]
    set packageFile [file join $extensionDir package.json]
    set packageFd [open $packageFile w]
    puts $packageFd [json::format $packageJson]
    close $packageFd
    
    # Create extension zip
    set extArchive [zipfile::encode::archive new]
    addTree $extArchive $extensionDir ""
    $extArchive write $extensionZip
    $extArchive destroy
    
    # Create plugin zip
    set pluginArchive [zipfile::encode::archive new]
    addTree $pluginArchive $ROOT "tiktok-live-companion"
    $pluginArchive write $pluginZip
    $pluginArchive destroy
    
    # Create service zip
    set serviceArchive [zipfile::encode::archive new]
    addTree $serviceArchive [file join $ROOT companion-service] ""
    $serviceArchive write $serviceZip
    $serviceArchive destroy
    
    # Resolve source paths
    set iosSource [file normalize $args(iosSource)]
    set androidSource [file normalize $args(androidSource)]
    set nativeShared [file normalize $args(nativeSharedSource)]
    
    # Validate source directories
    if {![file isdirectory $iosSource] || ![file isdirectory $androidSource]} {
        error "--ios-source and --android-source must point to existing source directories"
    }
    
    # Validate shared native source
    set limiterHeader [file join $nativeShared native tlc_peak_limiter.h]
    if {![file isfile $limiterHeader]} {
        error "Shared native limiter source is required for both mobile source packages"
    }
    
    # Create iOS source zip
    set iosArchive [zipfile::encode::archive new]
    addTree $iosArchive $iosSource "TikTokLiveCompanion-iOS"
    addTree $iosArchive $nativeShared "shared"
    $iosArchive write $iosSourceZip
    $iosArchive destroy
    
    # Create Android source zip
    set androidArchive [zipfile::encode::archive new]
    addTree $androidArchive $androidSource "TikTokLiveCompanion-Android"
    addTree $androidArchive $nativeShared "shared"
    $androidArchive write $androidSourceZip
    $androidArchive destroy
    
    # Handle Android APK if provided
    if {$args(androidApk) ne ""} {
        set sourceApk [file normalize $args(androidApk)]
        if {![file isfile $sourceApk] || [string tolower [file extension $sourceApk]] ne ".apk"} {
            error "--android-apk must point to an existing APK"
        }
        if {$sourceApk ne [file normalize $androidApk]} {
            file copy -force $sourceApk $androidApk
        }
    }
    
    # Calculate checksums
    set artifacts [list $extensionZip $pluginZip $serviceZip $iosSourceZip $androidSourceZip]
    if {[file exists $androidApk]} {
        lappend artifacts $androidApk
    }
    
    set checksums {}
    foreach artifact $artifacts {
        set fd [open $artifact rb]
        set content [read $fd]
        close $fd
        set digest [sha2::sha256 -hex $content]
        lappend checksums "$digest  [file tail $artifact]"
    }
    
    set checksumFd [open $checksumFile w]
    puts $checksumFd [join $checksums "\n"]
    puts $checksumFd ""
    close $checksumFd
    
    # Output result JSON
    set result [dict create \
        extension_dir [file normalize $extensionDir] \
        extension_zip [file normalize $extensionZip] \
        plugin_zip [file normalize $pluginZip] \
        service_zip [file normalize $serviceZip] \
        ios_source_zip [file normalize $iosSourceZip] \
        android_source_zip [file normalize $androidSourceZip] \
        android_apk [expr {[file exists $androidApk] ? [file normalize $androidApk] : ""}] \
        checksum_file [file normalize $checksumFile] \
        version $version \
    ]
    
    puts [json::format $result]
}

# Run main function
main
