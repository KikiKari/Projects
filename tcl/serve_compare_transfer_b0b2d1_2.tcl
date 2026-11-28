#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "c809b9741aad02bdbf56a62c7c588fd3710ea7ccb7a80a7e8b1551cdbc86aace", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "tcl"}
# serve_compare_transfer.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

set COMPARE_DIR "/home/openclaw/.openclaw/workspace/vscode/compare"
set TRANSFER_DIR "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
set HOST_IP "89.58.15.220"
set PORT "80"
set SELF_PATH [file normalize $argv0]

# Finde alle Dateien im Vergleichsverzeichnis
set FILES {}
set dirContents [glob -nocomplain -types f -directory $COMPARE_DIR *]
foreach item $dirContents {
    if {$item ne $SELF_PATH} {
        lappend FILES $item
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
    puts "- [file tail $src]"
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
proc serveFile {chan addr port} {
    global COMPARE_DIR
    if {[catch {gets $chan request}]} {
        close $chan
        return
    }
    
    if {[regexp {GET /([^ ]*) } $request -> filename]} {
        set filepath [file join $COMPARE_DIR $filename]
        if {[file exists $filepath] && [file isfile $filepath]} {
            if {[catch {open $filepath r} fd]} {
                puts $chan "HTTP/1.1 403 Forbidden\r"
                puts $chan "Content-Type: text/plain\r"
                puts $chan "\r"
                puts $chan "Forbidden"
            } else {
                fconfigure $fd -translation binary
                set content [read $fd]
                close $fd
                
                puts $chan "HTTP/1.1 200 OK\r"
                puts $chan "Content-Length: [string length $content]\r"
                puts $chan "Content-Type: application/octet-stream\r"
                puts $chan "\r"
                puts -nonewline $chan $content
            }
        } else {
            puts $chan "HTTP/1.1 404 Not Found\r"
            puts $chan "Content-Type: text/plain\r"
            puts $chan "\r"
            puts $chan "File not found"
        }
    } else {
        puts $chan "HTTP/1.1 400 Bad Request\r"
        puts $chan "Content-Type: text/plain\r"
        puts $chan "\r"
        puts $chan "Bad Request"
    }
    flush $chan
    close $chan
}

# Starte den Server
socket -server serveFile $PORT 0.0.0.0
vwait forever
