#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "243c95bfa97425a8670cd27c93cd19e8258eeef494eb9a934f0b7133a71a013d", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "tcl"}
# pplx-setup.sh — portiert nach tcl
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# One-time (idempotent): make sure the Perplexity VS Code extension daemon can
# find a Chromium. The daemon uses its OWN bundled patchright, which pins a
# specific chromium revision; install exactly that revision.

package require Tcl 8.6

# Function to execute command and return output
proc exec_cmd {cmd} {
    if {[catch {exec {*}$cmd} result]} {
        return ""
    }
    return $result
}

# Find the extension patchright directory
set extpr ""
set home $::env(HOME)
set pattern "$home/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright"

if {[catch {glob -nocomplain -directory $home/.vscode-remote/extensions nskha.perplexity-vscode-*} extensions]} {
    set extensions {}
}

foreach extdir $extensions {
    set patchright_path "$extdir/dist/node_modules/patchright"
    if {[file exists $patchright_path]} {
        lappend patchright_paths $patchright_path
    }
}

# Sort paths by version and get the latest
if {[info exists patchright_paths] && [llength $patchright_paths] > 0} {
    # Simple version sorting - assuming directory names are sortable
    set sorted_paths [lsort -dictionary $patchright_paths]
    set extpr [lindex $sorted_paths end]
}

if {$extpr eq ""} {
    puts "\[setup\] extension patchright not found — is the Perplexity extension installed?"
    exit 0
}

# Get the expected chromium path
set exp ""
if {[catch {exec node -e "const {chromium}=require('$extpr');console.log(chromium.executablePath())"} exp_output]} {
    set exp ""
} else {
    set exp [string trim $exp_output]
}

# Check if executable exists and is executable
if {$exp ne "" && [file exists $exp] && [file executable $exp]} {
    puts "\[setup\] daemon browser already present: $exp"
    exit 0
}

puts "\[setup\] installing matching chromium for the extension daemon (expected: [expr {$exp eq "" ? "unknown" : $exp}])..."
if {[catch {exec node "$extpr/cli.js" install chromium} install_result]} {
    puts stderr "Error during installation: $install_result"
    exit 1
}
puts "\[setup\] done."
