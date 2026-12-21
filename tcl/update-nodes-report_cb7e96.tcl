#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "554b479efc74b57656a7993910ea943c9db656f1a9bc7dfa76cb72d400c93ac3", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "tcl"}
# update-nodes-report.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Pfade
set scriptDir [file dirname [file normalize [info script]]]
set dashboardPath [file normalize [file join $scriptDir .. dashboards nodes-overview.md]]

# Farbcodes für Konsole
array set C {
    green  "\033\[32m"
    yellow "\033\[33m"
    red    "\033\[31m"
    blue   "\033\[34m"
    reset  "\033\[0m"
}

# JSON-Parser für Tcl 8.6
namespace eval json {
    variable text
    variable pos
    variable length
}

proc json::skipWhitespace {} {
    variable text
    variable pos
    variable length

    while {$pos < $length && [string index $text $pos] in {" " "\t" "\r" "\n"}} {
        incr pos
    }
}

proc json::parseString {} {
    variable text
    variable pos
    variable length

    if {[string index $text $pos] ne "\""} {
        error "Erwarteter JSON-String"
    }
    incr pos
    set result ""

    while {$pos < $length} {
        set ch [string index $text $pos]
        incr pos

        if {$ch eq "\""} {
            return $result
        }
        if {$ch ne "\\"} {
            append result $ch
            continue
        }
        if {$pos >= $length} {
            error "Unvollständige JSON-Escape-Sequenz"
        }

        set escape [string index $text $pos]
        incr pos
        switch -- $escape {
            "\"" { append result "\"" }
            "\\" { append result "\\" }
            "/"  { append result "/" }
            "b"  { append result "\b" }
            "f"  { append result "\f" }
            "n"  { append result "\n" }
            "r"  { append result "\r" }
            "t"  { append result "\t" }
            "u" {
                if {$pos + 4 > $length} {
                    error "Unvollständige Unicode-Escape-Sequenz"
                }
                set hex [string range $text $pos [expr {$pos + 3}]]
                if {![regexp {^[0-9a-fA-F]{4}$} $hex]} {
                    error "Ungültige Unicode-Escape-Sequenz"
                }
                scan $hex %x code
                incr pos 4

                if {$code >= 0xD800 && $code <= 0xDBFF &&
                    $pos + 6 <= $length &&
                    [string range $text $pos [expr {$pos + 1}]] eq "\\u"} {
                    set lowHex [string range $text [expr {$pos + 2}] [expr {$pos + 5}]]
                    if {[regexp {^[0-9a-fA-F]{4}$} $lowHex]} {
                        scan $lowHex %x lowCode
                        if {$lowCode >= 0xDC00 && $lowCode <= 0xDFFF} {
                            set code [expr {0x10000 + (($code - 0xD800) << 10) + ($lowCode - 0xDC00)}]
                            incr pos 6
                        }
                    }
                }
                append result [format %c $code]
            }
            default {
                error "Ungültige JSON-Escape-Sequenz"
            }
        }
    }
    error "Nicht abgeschlossener JSON-String"
}

proc json::parseValue {} {
    variable text
    variable pos
    variable length

    skipWhitespace
    if {$pos >= $length} {
        error "Unerwartetes Ende der JSON-Eingabe"
    }

    set ch [string index $text $pos]
    switch -- $ch {
        "\"" {
            return [list string [parseString]]
        }
        "\{" {
            incr pos
            skipWhitespace
            set object [dict create]
            if {$pos < $length && [string index $text $pos] eq "\}"} {
                incr pos
                return [list object $object]
            }

            while {1} {
                skipWhitespace
                set key [parseString]
                skipWhitespace
                if {$pos >= $length || [string index $text $pos] ne ":"} {
                    error "Erwarteter Doppelpunkt in JSON-Objekt"
                }
                incr pos
                dict set object $key [parseValue]
                skipWhitespace

                if {$pos >= $length} {
                    error "Nicht abgeschlossenes JSON-Objekt"
                }
                set delimiter [string index $text $pos]
                incr pos
                if {$delimiter eq "\}"} {
                    break
                }
                if {$delimiter ne ","} {
                    error "Ungültiges Trennzeichen in JSON-Objekt"
                }
            }
            return [list object $object]
        }
        "\[" {
            incr pos
            skipWhitespace
            set array {}
            if {$pos < $length && [string index $text $pos] eq "\]"} {
                incr pos
                return [list array $array]
            }

            while {1} {
                lappend array [parseValue]
                skipWhitespace
                if {$pos >= $length} {
                    error "Nicht abgeschlossenes JSON-Array"
                }
                set delimiter [string index $text $pos]
                incr pos
                if {$delimiter eq "\]"} {
                    break
                }
                if {$delimiter ne ","} {
                    error "Ungültiges Trennzeichen in JSON-Array"
                }
            }
            return [list array $array]
        }
        default {
            set remainder [string range $text $pos end]
            foreach {token type value} {
                true  boolean 1
                false boolean 0
                null  null    ""
            } {
                if {[string first $token $remainder] == 0} {
                    incr pos [string length $token]
                    return [list $type $value]
                }
            }

            if {[regexp {^-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?} $remainder number]} {
                incr pos [string length $number]
                return [list number $number]
            }
            error "Ungültiger JSON-Wert"
        }
    }
}

proc json::decode {input} {
    variable text $input
    variable pos 0
    variable length [string length $input]

    set value [parseValue]
    skipWhitespace
    if {$pos != $length} {
        error "Unerwartete Zeichen nach dem JSON-Wert"
    }
    return $value
}

proc jsonField {node key} {
    if {[lindex $node 0] ne "object"} {
        return [list missing ""]
    }
    set object [lindex $node 1]
    if {![dict exists $object $key]} {
        return [list missing ""]
    }
    return [dict get $object $key]
}

proc nodeMatches {node nodeId firstName} {
    set idValue [jsonField $node nodeId]
    if {[lindex $idValue 0] in {"string" "number"} &&
        [lindex $idValue 1] eq $nodeId} {
        return 1
    }

    set nameValue [jsonField $node name]
    if {[lindex $nameValue 0] eq "string" &&
        [string first $firstName [lindex $nameValue 1]] >= 0} {
        return 1
    }
    return 0
}

proc getNodeStatus {} {
    if {[catch {exec openclaw nodes status --json} output]} {
        global C
        puts stderr "${C(red)}❌ Fehler beim Abrufen des Node-Status:${C(reset)} $output"
        return {}
    }

    if {[catch {json::decode $output} decoded]} {
        global C
        puts stderr "${C(red)}❌ Fehler beim Abrufen des Node-Status:${C(reset)} $decoded"
        return {}
    }

    if {[lindex $decoded 0] ne "array"} {
        global C
        puts stderr "${C(red)}❌ Fehler beim Abrufen des Node-Status:${C(reset)} Ungültiges JSON-Format"
        return {}
    }
    return [lindex $decoded 1]
}

proc updateDashboard {nodes} {
    global C dashboardPath

    set now [clock format [clock seconds] -format "%d.%m.%Y, %H:%M:%S" -timezone :Europe/Berlin]

    # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    set nodeConfig [dict create \
        1 [dict create name "Gateway"       os "Ubuntu 22.04" ip "152.53.145.65" wg "10.10.0.1" tunnel "–"          mode "Gateway"] \
        2 [dict create name "Netcup Server" os "Ubuntu 22.04" ip "78.46.123.10"  wg "10.10.0.2" tunnel "–"          mode "Node"] \
        3 [dict create name "xNetX VPS"     os "Debian 11"    ip "5.45.105.20"   wg "–"        tunnel "Port 18794" mode "Node"] \
        4 [dict create name "Webhosting"    os "Shared Linux" ip "–"             wg "–"        tunnel "–"          mode "–"] \
        5 [dict create name "Redmi Note 11" os "Android"      ip "–"             wg "10.10.0.5" tunnel "–"          mode "Node"] \
        6 [dict create name "Lenovo (Win)"  os "Windows 11"   ip "–"             wg "–"        tunnel "–"          mode "Node"]]

    set rows {}
    dict for {nodeId cfg} $nodeConfig {
        set cfgName [dict get $cfg name]
        set firstName [lindex [split $cfgName " "] 0]
        set nodeFound 0
        set node {}

        foreach candidate $nodes {
            if {[nodeMatches $candidate $nodeId $firstName]} {
                set node $candidate
                set nodeFound 1
                break
            }
        }

        if {$nodeFound} {
            set statusValue [jsonField $node status]
            if {[lindex $statusValue 0] eq "string" &&
                [lindex $statusValue 1] eq "paired"} {
                set statusVPN "✅"
            } else {
                set statusVPN "🔴"
            }
        } else {
            set statusVPN "⚠️"
        }

        if {[dict get $cfg tunnel] ne "–"} {
            set statusSSH "✅"
        } else {
            set statusSSH "❌"
        }

        if {$nodeId in {"2" "3"}} {
            set sshKey "❌ (Pending)"
        } elseif {$nodeId eq "1"} {
            set sshKey "Local (id_ed25519)"
        } else {
            set sshKey "❌"
        }

        if {$nodeFound} {
            set lastSeenValue [jsonField $node lastSeen]
            if {[lindex $lastSeenValue 0] in {"number" "string"} &&
                [string is double -strict [lindex $lastSeenValue 1]]} {
                set timestamp [expr {int(double([lindex $lastSeenValue 1]))}]
                set lastCheck [clock format $timestamp -format "%d.%m.%Y, %H:%M:%S"]
            } else {
                set lastCheck "Invalid Date"
            }
        } else {
            set lastCheck "–"
        }

        lappend rows [format "| %s    | %s | %s | %s | %s       | %s             | %s | %s | %s | %s | %s |" \
            $nodeId $cfgName [dict get $cfg os] [dict get $cfg ip] \
            [dict get $cfg mode] [dict get $cfg wg] [dict get $cfg tunnel] \
            $statusVPN $statusSSH $sshKey $lastCheck]
    }

    set content [string map [list @ROWS@ [join $rows "\n"] @NOW@ $now] {
# Nodes Overview (Network Status)

| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |
|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|
@ROWS@

> 💡 **Legende:** 
> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes
> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)
> - **StatusVPN**: Verbunden über OpenClaw/WireGuard
> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv
> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist
> - Letzter Stand: **@NOW@ CET**

*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*}]

    if {[catch {
        set file [open $dashboardPath w]
        fconfigure $file -encoding utf-8 -translation lf
        puts -nonewline $file $content
        close $file
    } err]} {
        if {[info exists file]} {
            catch {close $file}
        }
        puts stderr "${C(red)}❌ Fehler beim Schreiben der Datei:${C(reset)} $err"
    } else {
        puts "${C(green)}✅ Dashboard aktualisiert:${C(reset)} $dashboardPath"
    }
}

# Hauptausführung
puts "${C(blue)}🔄 Aktualisiere Nodes-Übersicht...${C(reset)}"
set nodes [getNodeStatus]
updateDashboard $nodes
