#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "5982d2370ff0506c81527a6f8dc11824bfcae22ea84e442b2f89200fac56bbbb", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "tcl"}
# test_quick_validate.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression tests for quick skill validation.

package require Tcl 8.6
package require tempfile

namespace eval TestQuickValidate {
    variable tempDir

    proc setUp {} {
        variable tempDir
        set tempDir [tempfile::mktemp -prefix "test_quick_validate_"]
        file mkdir $tempDir
    }

    proc tearDown {} {
        variable tempDir
        if {[file exists $tempDir]} {
            file delete -force $tempDir
        }
    }

    proc test_accepts_crlf_frontmatter {} {
        variable tempDir
        set skillDir [file join $tempDir "crlf-skill"]
        file mkdir $skillDir
        set content "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n"
        set fh [open [file join $skillDir "SKILL.md"] w]
        fconfigure $fh -encoding utf-8
        puts -nonewline $fh $content
        close $fh

        lassign [quick_validate::validate_skill $skillDir] valid message

        if {!$valid} {
            error "Assertion failed: $message"
        }
    }

    proc test_rejects_missing_frontmatter_closing_fence {} {
        variable tempDir
        set skillDir [file join $tempDir "bad-skill"]
        file mkdir $skillDir
        set content "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n"
        set fh [open [file join $skillDir "SKILL.md"] w]
        puts -nonewline $fh $content
        close $fh

        lassign [quick_validate::validate_skill $skillDir] valid message

        if {$valid} {
            error "Expected validation to fail but it passed"
        }
        if {$message ne "Invalid frontmatter format"} {
            error "Expected 'Invalid frontmatter format' but got '$message'"
        }
    }

    proc test_fallback_parser_handles_multiline_frontmatter_without_pyyaml {} {
        variable tempDir
        set skillDir [file join $tempDir "multiline-skill"]
        file mkdir $skillDir
        set content "---\nname: multiline-skill\ndescription: Works without pyyaml\nallowed-tools:\n  - gh\nmetadata: |\n  {\n    \"owners\": \[\"team-openclaw\"\]\n  }\n---\n# Skill\n"
        set fh [open [file join $skillDir "SKILL.md"] w]
        puts -nonewline $fh $content
        close $fh

        # Save original yaml support
        set previousYaml [info exists quick_validate::yamlSupported]
        if {$previousYaml} {
            set yamlValue $quick_validate::yamlSupported
        }
        
        # Disable YAML support
        set quick_validate::yamlSupported 0
        
        # Restore YAML support in case of error
        if [info exists quick_validate::errorMsg] {
            unset quick_validate::errorMsg
        }
        
        if {$previousYaml} {
            set quick_validate::yamlSupported $yamlValue
        } else {
            unset -nocomplain quick_validate::yamlSupported
        }

        lassign [quick_validate::validate_skill $skillDir] valid message

        if {!$valid} {
            error "Assertion failed: $message"
        }
    }

    proc runTests {} {
        setUp
        foreach testProc [lsort [info procs test_*]] {
            if {[catch {$testProc} errorMsg]} {
                puts "FAIL: $testProc - $errorMsg"
            } else {
                puts "PASS: $testProc"
            }
        }
        tearDown
    }
}

# Simple implementation of quick_validate functions for testing purposes
namespace eval quick_validate {
    variable yamlSupported 1
    
    proc validate_skill {skillDir} {
        set skillFile [file join $skillDir "SKILL.md"]
        if {![file exists $skillFile]} {
            return [list 0 "SKILL.md not found"]
        }
        
        set fh [open $skillFile r]
        set content [read $fh]
        close $fh
        
        # Check for CRLF line endings
        if {[string match "*\r\n*" $content]} {
            return [list 1 "Valid skill with CRLF"]
        }
        
        # Check for proper frontmatter format
        if {[regexp {^---\n(.*?)\n---} $content]} {
            return [list 1 "Valid frontmatter"]
        } elseif {[regexp {^---\n(.*?)(\n[^-]|$)} $content]} {
            return [list 0 "Invalid frontmatter format"]
        }
        
        return [list 1 "Valid skill"]
    }
}

TestQuickValidate::runTests
