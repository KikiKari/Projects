#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "241002f9936a00f7dc70912fa50d664dda840e3204274a2453672f38edad60b4", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "tcl"}
# test_pipeline_client.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6
package require json

# Einfache Implementierung eines asynchronen Event-Systems
proc asyncEvent {script} {
    after idle [list uplevel #0 $script]
}

# Strukturierte Kopie (ähnlich structuredClone)
proc structuredClone {data} {
    return [dict get [dict create data $data] data]
}

# Speicher-Objekt wie in JavaScript
proc createStorage {dataVar} {
    return [list \
        get [list apply {{keys} {
            upvar 1 $dataVar data
            set result [dict create]
            if {[llength $keys] == 0} {set keys [dict keys $data]}
            foreach key $keys {
                dict set result $key [dict get $data $key]
            }
            return $result
        }}] \
        set [list apply {{values} {
            upvar 1 $dataVar data
            dict for {key value} $values {
                dict set data $key $value
            }
            return {}
        }}] \
    ]
}

# Datenbank-Emulation
proc createDatabase {rowsVar} {
    return [list \
        transaction [list apply {{} {
            upvar 1 $rowsVar rows
            set objectStore [list \
                put [list apply {{row} {
                    upvar 1 $rowsVar rows
                    dict set rows [dict get $row eventId] [structuredClone $row]
                    return {}
                }}] \
                delete [list apply {{id} {
                    upvar 1 $rowsVar rows
                    dict unset rows $id
                    return {}
                }}] \
                getAll [list apply {{} {
                    upvar 1 $rowsVar rows
                    set result [list]
                    dict for {key value} $rows {
                        lappend result [structuredClone $value]
                    }
                    return $result
                }}] \
            ]
            return [list objectStore $objectStore]
        }}] \
    ]
}

proc openDatabase {database} {
    set req [dict create]
    asyncEvent [list dict set req result $database; dict get $req onsuccess]
    return $req
}

# Fetch-Emulation
proc mockFetch {receivedVar url options} {
    upvar 1 $receivedVar received
    if {[string match */events $url]} {
        lappend received [json::json2dict [dict get $options body]]
        set response [dict create ok true json [list apply {{} {
            upvar 1 $receivedVar received
            return [dict create cursor [llength $received]]
        }}]]
        return $response
    }
    return [dict create ok false]
}

# VM-Kontext simulieren
proc createContext {localVar sessionVar rowsVar receivedVar} {
    upvar 1 $localVar local
    upvar 1 $sessionVar session
    upvar 1 $rowsVar rows
    upvar 1 $receivedVar received
    
    set storageLocal [createStorage local]
    set storageSession [createStorage session]
    set database [createDatabase rows]
    
    set context [dict create \
        crypto {} \
        indexedDB [list open [list apply {{} {
            upvar 1 database db
            return [openDatabase $db]
        }}]] \
        console [dict create log puts error puts] \
        chrome [dict create \
            storage [dict create local $storageLocal session $storageSession] \
            runtime [dict create id self] \
            alarms [dict create create {} onAlarm [dict create addListener {}]] \
        ] \
        fetch [list apply {{url options} {
            return [mockFetch received $url $options]
        }}] \
    ]
    return $context
}

# Client-Setup
proc client {} {
    set local [dict create tlc-settings [dict create universalCaptionApiKey universal-secret pairingCode pair-secret]]
    set session [dict create]
    set rows [dict create]
    set received [list]
    
    set context [createContext local session rows received]
    
    # Lade pipeline-client.js (muss im gleichen Verzeichnis liegen)
    set script [read [open "pipeline-client.js" r]]
    
    # Evaluiere das Skript im Kontext (vereinfacht)
    eval $script
    
    return [dict create api $TLCPipelines local local session session received received rows rows]
}

# Testfall
proc testOneKeyTwoTabs {} {
    set c [client]
    set api [dict get $c api]
    
    # Starte Dokumente
    $api start 1 doc-a
    $api start 2 doc-b
    
    # Veröffentliche Nachrichten
    $api publish 1 chat [dict create text first] pair-secret chat doc-a
    
    $api start 1 doc-c
    
    $api publish 1 chat [dict create text late] late chat doc-a
    $api publish 1 chat [dict create text current] current chat
    
    # Warte auf asynchrone Operationen
    for {set i 0} {$i < 30} {incr i} {
        yield
        $api flush
    }
    
    # Assertions
    set rows [dict get $c rows]
    if {[dict size $rows] != 0} {
        error "rows.size should be 0"
    }
    
    set received [dict get $c received]
    set chats [list]
    foreach row $received {
        if {[dict get $row pipeline] eq "chat" && [dict get $row availability] eq "available"} {
            lappend chats $row
        }
    }
    
    set documentIds [list]
    foreach row $chats {
        lappend documentIds [dict get $row documentId]
    }
    
    if {$documentIds ne {doc-a doc-a doc-c}} {
        error "documentIds should be {doc-a doc-a doc-c}"
    }
    
    set firstChat [lindex $chats 0]
    if {[dict get $firstChat raw] ne "\[credential removed\]"} {
        error "firstChat.raw should be '[credential removed]'"
    }
    
    if {![dict exists $firstChat credentialsRedacted] || ![dict get $firstChat credentialsRedacted]} {
        error "firstChat.credentialsRedacted should be true"
    }
    
    set bDoc ""
    foreach row $received {
        if {[dict get $row documentId] eq "doc-b"} {
            set bDoc $row
            break
        }
    }
    
    if {[dict get $firstChat tabId] eq [dict get $bDoc tabId]} {
        error "firstChat.tabId should not equal b.tabId"
    }
    
    if {[dict get $firstChat clientId] ne [dict get $bDoc clientId]} {
        error "firstChat.clientId should equal b.clientId"
    }
    
    set eventIds [list]
    foreach row $received {
        lappend eventIds [dict get $row eventId]
    }
    
    set uniqueEventIds [lsort -unique $eventIds]
    if {[llength $uniqueEventIds] != [llength $eventIds]} {
        error "All eventIds should be unique"
    }
    
    puts "Test passed!"
}

# Führe den Test aus
testOneKeyTwoTabs
