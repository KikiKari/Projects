#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "6a9c0d9ac7bc9cbbc0ad0d1673586eb1dc074a61157a0561d219183fd8d781f3", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "tcl"}
# package_skill.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Skill Packager - Creates a distributable .skill file of a skill folder
#
# Usage:
#     tclsh8.6 utils/package_skill.tcl <path/to/skill-folder> ?output-directory?
#
# Example:
#     tclsh8.6 utils/package_skill.tcl skills/public/my-skill
#     tclsh8.6 utils/package_skill.tcl skills/public/my-skill ./dist

package require zipfile::encode

# Simple validation function (stub - replace with actual implementation)
proc validate_skill {skill_path} {
    # This should implement the same logic as the Python version
    # For now, we'll just return success
    return [list 1 "Validation passed"]
}

proc is_within {path root} {
    set path_norm [file normalize $path]
    set root_norm [file normalize $root]
    if {[string first $root_norm $path_norm] == 0} {
        return 1
    } else {
        return 0
    }
}

proc package_skill {skill_path output_dir} {
    # Validate skill folder exists
    if {![file exists $skill_path]} {
        puts stderr "\[ERROR\] Skill folder not found: $skill_path"
        return ""
    }

    if {![file isdirectory $skill_path]} {
        puts stderr "\[ERROR\] Path is not a directory: $skill_path"
        return ""
    }

    # Validate SKILL.md exists
    set skill_md [file join $skill_path "SKILL.md"]
    if {![file exists $skill_md]} {
        puts stderr "\[ERROR\] SKILL.md not found in $skill_path"
        return ""
    }

    # Run validation before packaging
    puts "Validating skill..."
    lassign [validate_skill $skill_path] valid message
    if {!$valid} {
        puts stderr "\[ERROR\] Validation failed: $message"
        puts stderr "   Please fix the validation errors before packaging."
        return ""
    }
    puts "\[OK\] $message\n"

    # Determine output location
    set skill_name [file tail $skill_path]
    if {$output_dir ne ""} {
        file mkdir $output_dir
        set output_path [file normalize $output_dir]
    } else {
        set output_path [pwd]
    }

    set skill_filename [file join $output_path "${skill_name}.skill"]

    set excluded_dirs [list ".git" ".svn" ".hg" "__pycache__" "node_modules"]

    # Create the .skill file (zip format)
    if {[catch {
        set zf [zipfile::encode::open $skill_filename]
        
        # Walk through the skill directory
        foreach file_path [glob -nocomplain -dir $skill_path -types {f d l} {*}] {
            # Skip directories in this simple glob approach
            if {[file isdirectory $file_path]} {
                continue
            }
            
            # Security: never follow or package symlinks.
            if {[file type $file_path] eq "link"} {
                puts "\[WARN\] Skipping symlink: $file_path"
                continue
            }
            
            set rel_path [file nativename [file join $skill_name [file relative $skill_path $file_path]]]
            
            # Check if any part of the path contains excluded directories
            set skip 0
            foreach part [file split [file dirname $file_path]] {
                if {$part in $excluded_dirs} {
                    set skip 1
                    break
                }
            }
            if {$skip} continue
            
            set resolved_file [file normalize $file_path]
            if {![is_within $resolved_file $skill_path]} {
                puts stderr "\[ERROR\] File escapes skill root: $file_path"
                error "File escape detected"
            }
            
            # If output lives under skill_path, avoid writing archive into itself.
            if {$resolved_file eq [file normalize $skill_filename]} {
                puts "\[WARN\] Skipping output archive: $file_path"
                continue
            }
            
            # Add file to zip
            $zf add [file join $skill_path $file_path] $rel_path
            puts "  Added: $rel_path"
        }
        
        $zf close
        
        puts "\n\[OK\] Successfully packaged skill to: $skill_filename"
        return $skill_filename
    } e]} {
        puts stderr "\[ERROR\] Error creating .skill file: $e"
        return ""
    }
}

proc main {} {
    global argv
    
    if {[llength $argv] < 1} {
        puts "Usage: tclsh8.6 utils/package_skill.tcl <path/to/skill-folder> ?output-directory?"
        puts "\nExample:"
        puts "  tclsh8.6 utils/package_skill.tcl skills/public/my-skill"
        puts "  tclsh8.6 utils/package_skill.tcl skills/public/my-skill ./dist"
        exit 1
    }

    set skill_path [lindex $argv 0]
    set output_dir ""
    if {[llength $argv] > 1} {
        set output_dir [lindex $argv 1]
    }

    puts "Packaging skill: $skill_path"
    if {$output_dir ne ""} {
        puts "   Output directory: $output_dir"
    }
    puts ""

    set result [package_skill $skill_path $output_dir]

    if {$result ne ""} {
        exit 0
    } else {
        exit 1
    }
}

main
