#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6fa16d6c990a1cc6f55111230c82e713468fed9684eb8e1e8db1fa7db4a97da2", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "tcl"}
# pplx-refresh.sh — portiert nach tcl
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Refresh the codespace Perplexity session from a locally-exported cookie.
#
# Usage:
#   ./pplx-refresh.tcl [cookie-file]
#
# cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
# __Secure-next-auth.session-token value (raw), or the whole Cookie header,
# or a JSON cookie export, into that file first.
#
# Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
#        -> trigger reinit -> verify authenticated.

package require Tcl 8.6

# Get script directory
set HERE [file dirname [info script]]
set CFG [expr {[info exists ::env(PERPLEXITY_CONFIG_DIR)] ? $::env(PERPLEXITY_CONFIG_DIR) : "$::env(HOME)/.perplexity-mcp"}]
set PROFILE [expr {[info exists ::env(PERPLEXITY_PROFILE)] ? $::env(PERPLEXITY_PROFILE) : "codespace"}]

# Handle command line argument
if {$argc > 0} {
    set COOKIE_FILE [lindex $argv 0]
} else {
    set COOKIE_FILE "$::env(HOME)/pplx-cookies.txt"
}

if {![file exists $COOKIE_FILE] || [file size $COOKIE_FILE] == 0} {
    puts "✗ Cookie file empty/missing: $COOKIE_FILE"
    puts "  Export __Secure-next-auth.session-token from your local browser"
    puts "  (DevTools → Application → Cookies → www.perplexity.ai) into that file."
    exit 1
}

# 1. ensure the extension daemon has a usable browser (idempotent)
if {[catch {exec bash "$HERE/pplx-setup.sh"} result]} {
    puts "✗ Failed to run pplx-setup.sh: $result"
    exit 1
}

# 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
set LOCK "$CFG/daemon.lock"
if {![file exists $LOCK]} {
    puts "✗ no daemon.lock at $LOCK — is the extension running?"
    exit 1
}

# Read PID from lock file
if {[catch {set fp [open $LOCK r]}] || [catch {set data [read $fp]}] || [catch {close $fp}]} {
    puts "✗ Failed to read daemon.lock"
    exit 1
}

if {[catch {set pid_data [dict get [json::json2dict $data] pid]}]} {
    puts "✗ Failed to parse PID from daemon.lock"
    exit 1
}

set PID $pid_data

# Check if process is running
if {[catch {exec ps -p $PID -o pid=}]} {
    puts "✗ daemon pid $PID not running"
    exit 1
}

# Read passphrase from environment
if {[catch {set env_data [exec tr \0 \n < /proc/$PID/environ]}]} {
    puts "✗ Failed to read daemon environment"
    exit 1
}

set PASS ""
foreach line [split $env_data "\n"] {
    if {[string match "PERPLEXITY_VAULT_PASSPHRASE=*" $line]} {
        set PASS [string range $line 29 end]
        break
    }
}

if {$PASS eq ""} {
    puts "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env"
    exit 1
}

# 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
set DIST ""
if {[catch {set find_result [exec find $::env(HOME)/.npm/_npx -type d -path {*perplexity-user-mcp/dist} 2>/dev/null | head -1]}]} {
    # Ignore error and try npx
}

if {$find_result eq ""} {
    if {[catch {exec npx -y perplexity-user-mcp --version >/dev/null 2>&1}]} {
        # Ignore error
    }
    
    if {[catch {set find_result [exec find $::env(HOME)/.npm/_npx -type d -path {*perplexity-user-mcp/dist} 2>/dev/null | head -1]}]} {
        set find_result ""
    }
}

set DIST $find_result

# 4. inject
if {[catch {
    set env(PERPLEXITY_VAULT_PASSPHRASE) $PASS
    set env(PERPLEXITY_CONFIG_DIR) $CFG
    set env(PERPLEXITY_PROFILE) $PROFILE
    set env(PPLX_DIST) $DIST
    exec node "$HERE/pplx-inject.mjs" $COOKIE_FILE
} result]} {
    puts "✗ Failed to inject cookies: $result"
    exit 1
}

# 5. trigger daemon reinit
set reinit_file "$CFG/profiles/$PROFILE/.reinit"
if {[catch {set seconds [clock seconds]}] || [catch {set fp [open $reinit_file w]}] || [catch {puts $fp $seconds}] || [catch {close $fp}]} {
    puts "✗ Failed to trigger reinit"
    exit 1
}

puts "→ reinit triggered, waiting for daemon..."

# 6. verify
set STAT "$CFG/profiles/$PROFILE/daemon-status.json"
set authenticated false

for {set i 1} {$i <= 20} {incr i} {
    after 1500  ;# Sleep 1.5 seconds
    
    if {[catch {set fp [open $STAT r]}] || [catch {set stat_data [read $fp]}] || [catch {close $fp}]} {
        continue
    }
    
    if {[catch {set stat_dict [json::json2dict $stat_data]}]} {
        continue
    }
    
    set AUTH [dict get $stat_dict authenticated]
    set TIER [dict get $stat_dict tier]
    
    if {$AUTH eq "true"} {
        puts "✅ authenticated — tier: $TIER"
        exit 0
    }
}

puts "⚠️  not authenticated yet. Check: tail -20 $CFG/daemon.log"
exit 1
