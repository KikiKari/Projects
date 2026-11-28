#!/usr/bin/tclsh8.6
# abstraction-provenance: {"artifact_sha256": "1fbd39c0323649864fdd7490627aa100035c3ba94be7c481c6a4bd15ebad866d", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "tcl"}
# server-maintenance.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
# auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Server Maintenance Script
# RAM: 8GB, Uhr: Europe/Berlin

set LOG_FILE "/var/log/server-maintenance.log"
set DATE [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]
set HOST [exec hostname]

# Farben für Terminal
set RED "\033\[0;31m"
set GREEN "\033\[0;32m"
set YELLOW "\033\[1;33m"
set NC "\033\[0m"

proc log_message {message} {
    global DATE LOG_FILE
    set msg "\[$DATE\] $message"
    puts $msg
    if {[catch {set fp [open $LOG_FILE a]}]} {
        puts "Cannot open log file: $LOG_FILE"
    } else {
        puts $fp $msg
        close $fp
    }
}

log_message "=== Server Maintenance Check ==="

# 1. APT Update Check
log_message "Checking for updates..."
set apt_result [exec apt update -qq 2>@1]
set lines [split $apt_result "\n"]
set last_lines [lrange $lines end-4 end]
foreach line $last_lines {
    if {$line ne ""} {
        log_message $line
    }
}
if {[catch {set apt_list [exec apt list --upgradable 2>/dev/null]} apt_error]} {
    set UPDATES 0
} else {
    set apt_lines [split $apt_list "\n"]
    set UPDATES [llength $apt_lines]
}
if {$UPDATES > 1} {
    log_message "⚠️ $UPDATES packages can be upgraded"
}

# 2. RAM Check (8GB total)
log_message "Checking RAM usage..."
set RAM_TOTAL 8192  ;# 8GB in MB
if {[catch {set free_output [exec free -m]} free_error]} {
    log_message "Error getting free memory info"
    set RAM_USED 0
} else {
    set free_lines [split $free_output "\n"]
    foreach line $free_lines {
        if {[regexp {^Mem:} $line]} {
            set ram_fields [regexp -inline -all {\S+} $line]
            set RAM_USED [lindex $ram_fields 2]
            break
        }
    }
}
if {[string is integer -strict $RAM_USED]} {
    set RAM_PERCENT [expr {$RAM_USED * 100 / $RAM_TOTAL}]
    log_message "RAM: ${RAM_USED}MB / ${RAM_TOTAL}MB (${RAM_PERCENT}%)"
    if {$RAM_PERCENT > 90} {
        log_message "🔴 WARNING: RAM usage > 90%!"
    } elseif {$RAM_PERCENT > 80} {
        log_message "🟡 WARNING: RAM usage > 80%"
    }
} else {
    log_message "Could not determine RAM usage"
}

# 3. Disk Space Check
log_message "Checking disk space..."
if {[catch {set df_output [exec df -h /]} df_error]} {
    log_message "Error getting disk space info"
} else {
    set df_lines [split $df_output "\n"]
    set df_line [lindex $df_lines end]
    set df_fields [regexp -inline -all {\S+} $df_line]
    if {[llength $df_fields] >= 5} {
        set used [lindex $df_fields 2]
        set total [lindex $df_fields 1]
        set percent [lindex $df_fields 4]
        log_message "Disk: $used / $total ($percent used)"
        
        set DISK_PERCENT [string trim $percent "%"]
        if {[string is integer -strict $DISK_PERCENT]} {
            if {$DISK_PERCENT > 90} {
                log_message "🔴 WARNING: Disk > 90%!"
            } elseif {$DISK_PERCENT > 80} {
                log_message "🟡 WARNING: Disk > 80%"
            }
        }
    }
}

# 4. NTP Check
log_message "Checking NTP sync..."
if {[catch {set timedatectl_output [exec timedatectl status]} timedatectl_error]} {
    log_message "⚠️ NTP not synchronized (timedatectl error)"
} else {
    if {[regexp {NTP synchronized: yes} $timedatectl_output]} {
        log_message "✅ NTP synchronized"
    } else {
        log_message "⚠️ NTP not synchronized"
    }
}

# 5. OpenClaw Gateway Status
log_message "Checking OpenClaw Gateway..."
if {[catch {set gateway_status [exec systemctl is-active openclaw-gateway]} gateway_error]} {
    set gateway_active "unknown"
} else {
    set gateway_active $gateway_status
}

if {$gateway_active eq "active"} {
    log_message "✅ OpenClaw Gateway running"
} else {
    log_message "🔴 OpenClaw Gateway NOT running!"
    if {[catch {exec systemctl restart openclaw-gateway} restart_error]} {
        log_message "Failed to restart OpenClaw Gateway"
    }
}

# 6. Load Average
if {[catch {set uptime_output [exec uptime]} uptime_error]} {
    log_message "Load Average: unknown"
} else {
    if {[regexp {load average: ([0-9.]+)} $uptime_output -> load_avg]} {
        log_message "Load Average: $load_avg"
    } else {
        log_message "Load Average: unknown format"
    }
}

log_message "=== Maintenance Complete ==="
log_message ""
