#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "8c9a412d6fa0e3c208ef3c16684a84747ad300e66965c04fa6add0f9199858a1", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "tcl"}
# sandbox-setup.sh — portiert nach tcl
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
#   - Node-Dependencies (Frontend, npm)
#   - Python-Dependencies (Backend inkl. pytest)
#   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
#     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
# Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
# Umgebung macht die apt-Installation zum Einmal-Aufwand.

package require fileutil

set skip_heavy 0
if {[llength $argv] > 0 && [lindex $argv 0] eq "--skip-heavy"} {
    set skip_heavy 1
}

# Change to parent directory
cd [file dirname [file dirname [info script]]]

proc log {msg} {
    puts "\[sandbox-setup\] $msg"
}

proc execute_command {cmd} {
    if {[catch {exec {*}$cmd} result]} {
        return ""
    }
    return $result
}

proc command_exists {cmd} {
    if {[catch {exec which $cmd} result]} {
        return 0
    }
    return [string length $result] > 0
}

proc apt_install {pkg bin} {
    global env
    
    if {[command_exists $bin]} {
        set version_output [execute_command [list $bin -version]]
        if {$version_output eq ""} {
            set version_output [execute_command [list $bin --version]]
        }
        if {$version_output ne ""} {
            set version_line [lindex [split $version_output "\n"] 0]
            log "$pkg bereits vorhanden ($version_line)"
        } else {
            log "$pkg bereits vorhanden"
        }
        return 0
    }
    
    log "Installiere $pkg ..."
    if {![info exists ::apt_updated]} {
        set env(DEBIAN_FRONTEND) "noninteractive"
        if {[catch {exec apt-get update -qq} result]} {
            log "WARNUNG: apt-get update fehlgeschlagen"
            return 1
        }
        set ::apt_updated 1
    }
    
    set env(DEBIAN_FRONTEND) "noninteractive"
    if {[catch {exec apt-get install -y -qq $pkg} result]} {
        log "WARNUNG: $pkg konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt"
        return 1
    }
    return 0
}

# Node Dependencies
log "Node-Dependencies (npm install) ..."
if {[catch {exec npm install --no-audit --no-fund} result]} {
    log "FEHLER: npm install fehlgeschlagen"
    exit 1
}

# Python Dependencies
log "Python-Dependencies (backend/requirements-dev.txt) ..."
if {[catch {exec pip3 install --quiet -r backend/requirements-dev.txt} result]} {
    log "FEHLER: pip install fehlgeschlagen"
    exit 1
}

# Media tools
apt_install ffmpeg ffmpeg
apt_install imagemagick convert
if {!$skip_heavy} {
    apt_install gimp gimp
    apt_install blender blender
}

# Visual QA tools
apt_install xvfb Xvfb
apt_install x11-utils xdpyinfo
apt_install libnss3-tools certutil

# Google Chrome installation
if {![command_exists google-chrome-stable]} {
    log "Installiere Google Chrome Stable ..."
    set tmpdeb [exec mktemp --suffix=.deb]
    if {[catch {exec curl -fsSL -o $tmpdeb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb} result]} {
        log "WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)"
    } else {
        set env(DEBIAN_FRONTEND) "noninteractive"
        if {[catch {exec apt-get install -y -qq $tmpdeb} install_result]} {
            log "WARNUNG: Chrome-Installation fehlgeschlagen"
        } else {
            set chrome_version [execute_command [list google-chrome-stable --version]]
            if {$chrome_version ne ""} {
                log "Chrome installiert: $chrome_version"
            } else {
                log "Chrome installiert"
            }
        }
    }
    exec rm -f $tmpdeb
}

# Proxy CA import for Chrome
if {[command_exists certutil] && [file exists /root/.ccr/ca-bundle.crt]} {
    file mkdir "$env(HOME)/.pki/nssdb"
    catch {exec certutil -d sql:$env(HOME)/.pki/nssdb -N --empty-password}
    if {[catch {exec certutil -d sql:$env(HOME)/.pki/nssdb -L} cert_list]} {
        set cert_found 0
    } else {
        if {[string match "*ccr-proxy-ca*" $cert_list]} {
            set cert_found 1
        } else {
            set cert_found 0
        }
    }
    
    if {!$cert_found} {
        if {[catch {exec certutil -d sql:$env(HOME)/.pki/nssdb -A -t {C,,} -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt} result]} {
            # Silent failure as this is optional
        } else {
            log "Proxy-CA in Chrome-NSS-Store importiert"
        }
    }
}

# Playwright installation
if {[file isdirectory node_modules] && ![file exists node_modules/playwright]} {
    if {[command_exists npm]} {
        if {[catch {exec npm install --no-audit --no-fund --no-save playwright} result]} {
            log "WARNUNG: Playwright-npm-Install fehlgeschlagen"
        } else {
            log "Playwright (Node) installiert"
        }
    }
}

# Git push configuration
if {[catch {exec git rev-parse --is-inside-work-tree} result]} {
    # Not a git repository, skip
} else {
    set credential_helper "[pwd]/.claude/git-credential-pat.sh"
    exec git config credential.https://x-access-token@github.com.helper "!$credential_helper"
    exec git remote set-url --push origin https://x-access-token@github.com/KikiKari/Onboarding.git
    log "Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)"
}

# Docker daemon setup
if {[command_exists dockerd] && [catch {exec docker info} docker_info]} {
    log "Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) ..."
    file mkdir /etc/docker
    if {![file exists /etc/docker/daemon.json]} {
        set fp [open /etc/docker/daemon.json w]
        puts $fp {"registry-mirrors":["https://mirror.gcr.io"]}
        close $fp
    }
    
    # Start docker daemon in background
    if {[catch {exec dockerd > /tmp/dockerd.log 2>@1 &} dockerd_pid]} {
        # Failed to start, continue anyway
    }
    
    # Wait for docker to start (max 15 seconds)
    for {set i 0} {$i < 15} {incr i} {
        if {![catch {exec docker info} docker_info]} {
            break
        }
        after 1000
    }
    
    if {![catch {exec docker info} docker_info]} {
        log "Docker-Daemon laeuft"
    } else {
        log "WARNUNG: Docker-Daemon nicht gestartet"
    }
}

# Final output with versions
log "Fertig. Versionen:"
set node_version [execute_command [list node --version]]
if {$node_version ne ""} {
    puts "\[sandbox-setup\]   node $node_version"
}

set python_version [execute_command [list python3 --version]]
if {$python_version ne ""} {
    puts "\[sandbox-setup\]   $python_version"
}

if {[command_exists ffmpeg]} {
    set ffmpeg_version [execute_command [list ffmpeg -version]]
    if {$ffmpeg_version ne ""} {
        set first_line [lindex [split $ffmpeg_version "\n"] 0]
        puts "\[sandbox-setup\]   $first_line"
    }
}

if {[command_exists convert]} {
    set convert_version [execute_command [list convert -version]]
    if {$convert_version ne ""} {
        set first_line [lindex [split $convert_version "\n"] 0]
        puts "\[sandbox-setup\]   $first_line"
    }
}

if {[command_exists gimp]} {
    set gimp_version [execute_command [list gimp --version]]
    if {$gimp_version ne ""} {
        set first_line [lindex [split $gimp_version "\n"] 0]
        puts "\[sandbox-setup\]   $first_line"
    }
}

if {[command_exists blender]} {
    set blender_version [execute_command [list blender --version]]
    if {$blender_version ne ""} {
        set first_line [lindex [split $blender_version "\n"] 0]
        puts "\[sandbox-setup\]   $first_line"
    }
}

exit 0
