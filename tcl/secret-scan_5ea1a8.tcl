#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "2794ea3f3df23e1e850614dba08e3f0a7e8812c12fb5f3d6c9f0cf3e6c47a503", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "tcl"}
# secret-scan.mjs — portiert nach tcl
# Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

# Globale Variablen
set root [file normalize [file dirname [info script]]]
set skipped [dict create \
    node_modules 1 \
    .next 1 \
    .git 1 \
    .pytest_cache 1 \
    __pycache__ 1 \
    "media-production/raw" 1 \
    "media-production/private" 1 \
]
set patterns [list \
    {sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}} \
    {(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}} \
    {ELEVENLABS_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}} \
    {WAVESPEED_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}} \
]
set findings [list]

# Funktion zum rekursiven Durchlaufen des Verzeichnisses
proc walk {dir {relative ""}} {
    global skipped patterns findings root
    
    # Prüfe, ob das aktuelle Verzeichnis übersprungen werden soll
    if {[dict exists $skipped $relative]} {
        return
    }
    
    # Hole alle Einträge im Verzeichnis
    if {[catch {glob -nocomplain -directory $dir *} entries]} {
        return
    }
    
    foreach entry $entries {
        set basename [file tail $entry]
        set rel [file join $relative $basename]
        
        # Überspringe bestimmte Dateien/Verzeichnisse
        set skip 0
        if {$basename eq ".env" || 
            ([string match ".env.*" $basename] && $basename ne ".env.example")} {
            continue
        }
        
        # Prüfe, ob der Pfad übersprungen werden soll
        set path_parts [split $rel "/"]
        foreach part $path_parts {
            if {[dict exists $skipped $part]} {
                set skip 1
                break
            }
        }
        
        if {$skip} continue
        
        # Prüfe, ob es sich um ein Verzeichnis handelt
        if {[file isdirectory $entry]} {
            walk $entry $rel
        } else {
            # Prüfe Dateigröße (< 2MB)
            if {[file size $entry] < 2000000} {
                # Lese Dateiinhalt
                if {![catch {open $entry r} fh]} {
                    set content [read $fh]
                    close $fh
                    
                    # Prüfe auf Muster
                    foreach pattern $patterns {
                        if {[regexp $pattern $content]} {
                            lappend findings $rel
                            break
                        }
                    }
                }
            }
        }
    }
}

# Hauptausführung
walk $root

# Entferne Duplikate
if {[llength $findings] > 0} {
    set unique_findings [lsort -unique $findings]
    puts stderr "Secret-Scan fehlgeschlagen: [join $unique_findings ", "]"
    exit 1
} else {
    puts "Secret-Scan bestanden."
}
