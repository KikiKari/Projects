#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "ee051f6569a92024eb5eaddbaa90f97064e6ccb4e02cbcab17249255d4eeaacc", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "tcl"}
# sync-local.ps1 — portiert nach tcl
# Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# SYNOPSIS
#   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
#
# DESCRIPTION
#   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
#   der Diff, was nötig ist:
#     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
#     - package.json / package-lock.json  -> Frontend-Container neu starten
#                                            (Entrypoint installiert Dependencies nur
#                                            bei geändertem Lockfile-Hash nach)
#     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
#     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
#   Es wird nie „blind" der ganze Branch neu gebaut.
#
# EXAMPLE
#   tclsh scripts/sync-local.tcl                # Dauerbetrieb, 20-s-Intervall
#   tclsh scripts/sync-local.tcl -once         # genau ein Sync-Durchlauf
#   tclsh scripts/sync-local.tcl -branch main  # anderen Branch verfolgen

package require Tcl 8.6

# Default-Werte für Parameter
set branch "claude/onboarding-persistent-sandbox-vjfmcx"
set intervalSeconds 20
set composeFile "docker-compose.dev.yml"
set once false

# Kommandozeilenargumente parsen
for {set i 0} {$i < $argc} {incr i} {
    set arg [lindex $argv $i]
    switch -exact -- $arg {
        -branch {
            incr i
            set branch [lindex $argv $i]
        }
        -interval {
            incr i
            set intervalSeconds [lindex $argv $i]
        }
        -composefile {
            incr i
            set composeFile [lindex $argv $i]
        }
        -once {
            set once true
        }
        default {
            puts stderr "Unbekanntes Argument: $arg"
            exit 1
        }
    }
}

# Repository-Root bestimmen
set scriptDir [file dirname [info script]]
set repoRoot [file normalize "$scriptDir/.."]
cd $repoRoot

proc log {msg} {
    puts "\[[clock format [clock seconds] -format "%H:%M:%S"]\] $msg"
}

proc execWithErrorHandling {cmd} {
    if {[catch {exec {*}$cmd} result]} {
        log "WARNUNG: [join $cmd " "] fehlgeschlagen: $result"
        return 1
    } else {
        return 0
    }
}

proc invokeCompose {args} {
    global composeFile
    set cmd [concat docker compose -f $composeFile {*}$args]
    return [execWithErrorHandling $cmd]
}

# Sicherstellen, dass der Ziel-Branch ausgecheckt ist
if {[catch {exec git rev-parse --abbrev-ref HEAD} current]} {
    log "Fehler beim Bestimmen des aktuellen Branches"
    exit 1
}
set current [string trim $current]

if {$current ne $branch} {
    log "Wechsle von '$current' auf '$branch' …"
    if {[catch {exec git fetch origin $branch}]} {
        log "Fetch von origin/$branch fehlgeschlagen"
        exit 1
    }
    
    if {[catch {exec git switch $branch}]} {
        if {[catch {exec git switch -c $branch --track "origin/$branch"}]} {
            log "Branch '$branch' konnte nicht ausgecheckt werden."
            exit 1
        }
    }
}

log "Sync aktiv: origin/$branch -> $repoRoot (Intervall ${intervalSeconds}s, Compose: $composeFile)"

while {true} {
    if {[catch {exec git fetch origin $branch --quiet}]} {
        log "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${intervalSeconds}s"
    } else {
        if {[catch {exec git rev-parse HEAD} local]} {
            log "Fehler beim Lesen des lokalen HEAD"
            if {!$once} { after [expr {$intervalSeconds * 1000}] }; continue
        }
        set local [string trim $local]
        
        if {[catch {exec git rev-parse "origin/$branch"} remote]} {
            log "Fehler beim Lesen des Remote HEAD"
            if {!$once} { after [expr {$intervalSeconds * 1000}] }; continue
        }
        set remote [string trim $remote]

        if {$local ne $remote} {
            # Prüfen, ob lokaler Stand Vorfahre des Remotes ist
            if {[catch {exec git merge-base --is-ancestor $local $remote}]} {
                log "ACHTUNG: Lokaler Stand ist von origin/$branch abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen."
            } else {
                # Änderungen ermitteln und mergen
                if {[catch {exec git diff --name-only "$local..$remote"} changedOutput]} {
                    log "Fehler beim Ermitteln der Änderungen"
                    if {!$once} { after [expr {$intervalSeconds * 1000}] }; continue
                }
                
                set changed [split [string trim $changedOutput] "\n"]
                if {$changed eq ""} { set changed {} }
                
                if {[catch {exec git merge --ff-only $remote --quiet}]} {
                    log "Merge fehlgeschlagen"
                    if {!$once} { after [expr {$intervalSeconds * 1000}] }; continue
                }
                
                log "Aktualisiert [string range $local 0 6] -> [string range $remote 0 6] ([llength $changed] Datei(en))"
                
                # Änderungen klassifizieren
                set frontendDeps {}
                set backendImage {}
                set composeChanged {}
                
                foreach file $changed {
                    if {$file in {"package.json" "package-lock.json"}} {
                        lappend frontendDeps $file
                    }
                    if {[regexp {^backend/(Dockerfile|requirements.*\.txt)$} $file]} {
                        lappend backendImage $file
                    }
                    if {$file eq $composeFile} {
                        set composeChanged 1
                    }
                }
                
                # Aktionen basierend auf Änderungen ausführen
                if {$composeChanged} {
                    log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
                    invokeCompose up -d
                }
                
                if {$backendImage ne ""} {
                    log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
                    invokeCompose up -d --build backend
                }
                
                if {$frontendDeps ne ""} {
                    log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
                    invokeCompose restart frontend
                }
                
                if {($composeChanged eq "") && ($backendImage eq "") && ($frontendDeps eq "")} {
                    log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
                }
            }
        }
    }
    
    if {$once} { break }
    after [expr {$intervalSeconds * 1000}]
}
