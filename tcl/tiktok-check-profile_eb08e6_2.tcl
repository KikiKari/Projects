#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "00e1dd032900164ef067c2ae6e7c2b22c3ba464fbba68a636fee228ec2d670da", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "tcl"}
# tiktok-check-profile.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# -----------------------------------------------------------------------------
# Erweiterter TikTok-LIVE-Statuspruefer (Tcl 8.6).
#
# Da Tcl kein Playwright-Bindungs hat, wird die Browser-Engine durch die
# Bor
dartmittel von Tcl ersetzt: HTTP-Zugriffe ueber das "http"-Paket,
# HTML-Auswertung ueber regul ndefiniertere Ausdruecke.
# -----------------------------------------------------------------------------
#
# Erweiterter TikTok-LIVE-Statuspruefer.
#
# Nutzt exakte Account-Selektoren und die direkte /@benutzername/live-Seite,
# um live, restricted, offline, dependency_missing, technical_error oder
# overloaded zurueckzugeben. Ein zugaenglicher LIVE erfordert eine
# erfolgreiche erlaubte TikTok-CDN-FLV-Antwort; unzusammenhaengende
# Sidebar-LIVE-Labels zaehlen niemals mit.
#
# Browser-Ressourcen werden auf jedem Beendigungspfad geschlossen.

package require Tcl 8.6

# Gemeinsame Helfer einbinden (Aequivalent zu require('./tiktok-common'))
set ::scriptDir [file dirname [file normalize [info script]]]
if {[catch {source [file join $::scriptDir tiktok-common.tcl]} err]} {
    puts stderr "tiktok-common.tcl konnte nicht geladen werden: $err"
    exit 2
}

# Hilfsfunktionen aus tiktok-common werden unten benutzt:
#   normalizeUsername            - Benutzernamen validieren und normalisieren
#   enforceLoadLimit             - Lastbegrenzung erzwingen
#   isSuccessfulStreamResponse   - erfolgreiche Stream-Antwort pruefen
#   liveHrefSelectors            - exakte LIVE-Link-Selektoren
#   classifyDirectLiveState      - direkten LIVE-Zustand klassifizieren

# -----------------------------------------------------------------------------
# Hilfsroutinen fuer URL-Handling
# -----------------------------------------------------------------------------

# URL in Bestandteile zerlegen (Protokoll, Host, Pfad).
proc urlParse {url} {
    if {![regexp {^(https?)://([^/?#]+)([^?#]*)([?#].*)?$} $url -> scheme host path tail]} {
        return [dict create scheme "" host "" path $url]
    }
    if {$path eq ""} { set path "/" }
    return [dict create scheme $scheme host $host path $path]
}

# Relative Referenz gegen eine Basis-URL aufloesen.
proc urlResolve {base ref} {
    if {[regexp {^(https?)://} $ref]} { return $ref }
    set base [urlParse $base]
    set scheme [dict get $base scheme]
    set host [dict get $base host]
    if {[string index $ref 0] eq "/"} {
        return "${scheme}://${host}${ref}"
    }
    set dir [file dirname [dict get $base path]]
    if {$dir eq "."} { set dir "" }
    return "${scheme}://${host}${dir}/${ref}"
}

# Pfadkomponente einer URL inklusive Query/Fragment zurueckgeben.
proc urlPathWithQuery {url} {
    set parts [urlParse $url]
    set path [dict get $parts path]
    set tail ""
    regexp {([?#].*)$} $url -> tail
    return "${path}${tail}"
}

proc urlEncode {value} {
    set map {}
    foreach byte [split [encoding convertto utf-8 $value] ""] {
        if {[string is alnum -strict $byte]} {
            lappend map $byte
        } else {
            scan $byte %c code
            lappend map [format %%%02X $code]
        }
    }
    join $map ""
}

# =============================================================================
# HTTP-Engine: Ersetzt die Playwright-Browser-Engine durch Bordmittel.
# Verwaltet Cookies, folgt Weiterleitungen und misst Antwortzeiten.
# =============================================================================

proc initHttpStack {} {
    if {[catch {package require tls} err]} {
        # "Playwright Chromium unavailable" entspricht hier fehlender
        # TLS-Unteruetzung: die Abhaengigkeit ist nicht nutzbar.
        set result [dict create \
            error true \
            status dependency_missing \
            method http_enhanced \
            message "TLS/HTTPS support unavailable: $err" \
            timestamp [clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%SZ" -gmt 1]]
        puts stderr [jsonEncode $result]
        exit 2
    }
    package require http
