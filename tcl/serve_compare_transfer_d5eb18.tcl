#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "221d1689297ca627434e53dfc297b6542b84a0bfdc9a38b8c2d791d7c5641824", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "tcl"}
# serve_compare_transfer.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

set COMPARE_DIR "/home/openclaw/.openclaw/workspace/vscode/compare"
set TRANSFER_DIR "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
set HOST_IP "152.53.145.65"
set PORT "80"
set SELF_PATH [file normalize $argv0]

# Finde alle Dateien im Vergleichsverzeichnis
set FILES {}
set dirHandle [glob -nocomplain -directory $COMPARE_DIR -types f *]
foreach src $dirHandle {
    if {$src ne $SELF_PATH} {
        lappend FILES $src
    }
}

# Sortiere die Dateien
set FILES [lsort $FILES]

if {[llength $FILES] == 0} {
    puts "Keine Dateien in $COMPARE_DIR gefunden."
    exit 1
}

puts ""
puts "Bereitgestellte Dateien aus $COMPARE_DIR:"
foreach src $FILES {
    set filename [file tail $src]
    puts "- $filename"
}

puts ""
puts "Copy/Paste auf anderem Gateway (Download nach $TRANSFER_DIR):"
foreach src $FILES {
    set file [file tail $src]
    puts "curl -fL --retry 3 --connect-timeout 10 -o $TRANSFER_DIR/$file http://$HOST_IP:$PORT/$file"
}

puts ""
puts "Server auf Port $PORT aktiv. Beenden mit STRG+C."
puts ""

# Wechsle ins Vergleichsverzeichnis und starte HTTP-Server
cd $COMPARE_DIR

# Erstelle einen einfachen HTTP-Server
proc serve_file {sock addr port} {
    set request ""
    set timeout 0
    while {[gets $sock line] >= 0 && [string length $line] > 0} {
        append request "$line\n"
        if {$timeout > 100} break
        incr timeout
    }
    
    # Parse die Anfrage
    if {[regexp {GET /([^ ]*) } $request -> filename]} {
        set filepath [file join [pwd] $filename]
        if {[file exists $filepath] && [file isfile $filepath]} {
            if {[catch {open $filepath r} fd]} {
                puts $sock "HTTP/1.1 403 Forbidden"
                puts $sock "Content-Type: text/plain"
                puts $sock ""
                puts $sock "Forbidden"
            } else {
                fconfigure $fd -translation binary
                set content [read $fd]
                close $fd
                
                puts $sock "HTTP/1.1 200 OK"
                puts $sock "Content-Length: [string length $content]"
                puts $sock "Content-Type: application/octet-stream"
                puts $sock ""
                puts -nonewline $sock $content
            }
        } else {
            puts $sock "HTTP/1.1 404 Not Found"
            puts $sock "Content-Type: text/plain"
            puts $sock ""
            puts $sock "File not found"
        }
    } else {
        puts $sock "HTTP/1.1 400 Bad Request"
        puts $sock "Content-Type: text/plain"
        puts $sock ""
        puts $sock "Bad Request"
    }
    
    flush $sock
    close $sock
}

# Starte den Server
set server_socket [socket -server serve_file $PORT 0.0.0.0]
vwait forever
