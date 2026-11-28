#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "0b0025b5fae51d26cadbed4665eb056f6f73ff4ea26dec83416b25e65c41e458", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "tcl"}
# spawn_agent.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Sub-Agent spawner - Einfache CLI für sessions_spawn

package require json
package require cmdline

# Globale Variablen
set MODELS {}

# Lade Modellkonfiguration
proc load_models {} {
    global MODELS
    
    set configPath $::env(OPENCLAW_CONFIG)
    if {$configPath eq ""} {
        set configPath "/home/openclaw/.openclaw/openclaw.json"
    }
    
    if {![file exists $configPath]} {
        error "Konfigurationsdatei nicht gefunden: $configPath"
    }
    
    set fp [open $configPath r]
    set content [read $fp]
    close $fp
    
    if {[catch {::json::json2dict $content} config]} {
        error "JSON Parsing Fehler in $configPath: $config"
    }
    
    # Extrahiere Modelle
    set candidates {}
    if {[info exists config(agents)] && [info exists config(agents,defaults)] && [info exists config(agents,defaults,model)]} {
        set modelConfig $config(agents,defaults,model)
        lappend candidates {*}$modelConfig
        
        # Entferne Duplikate und filtere anthropic Modelle
        set uniqueModels {}
        foreach model $candidates {
            if {$model ne "" && ![string match "anthropic/*" $model] && $model ni $uniqueModels} {
                lappend uniqueModels $model
            }
        }
        set MODELS $uniqueModels
    } else {
        error "Modellkonfiguration nicht gefunden in $configPath"
    }
    
    if {[llength $MODELS] == 0} {
        error "Keine allgemein verfügbaren Modelle in $configPath"
    }
    
    return $MODELS
}

# Initialisiere Modelle
load_models

# Hilfsklasse für Sub-Agent Spawning
namespace eval SubAgentSpawner {
    # Erstellt Konfiguration für sessions_spawn
    proc get_spawn_config {args} {
        array set opts {
            task ""
            label ""
            model ""
            thinking ""
            timeout 0
            thread false
            mode "run"
        }
        
        foreach {key value} $args {
            if {[info exists opts($key)]} {
                set opts($key) $value
            }
        }
        
        set config [dict create task $opts(task)]
        
        if {$opts(label) ne ""} {
            dict set config label $opts(label)
        }
        
        global MODELS
        if {$opts(model) ne "" && [lsearch -exact $MODELS $opts(model)] != -1} {
            dict set config model $opts(model)
        }
        
        if {$opts(thinking) ne ""} {
            dict set config thinking $opts(thinking)
        }
        
        if {$opts(timeout) > 0} {
            dict set config runTimeoutSeconds $opts(timeout)
        }
        
        if {$opts(thread)} {
            dict set config thread true
            if {$opts(mode) eq "run"} {
                dict set config mode "session"
            }
        } else {
            dict set config mode $opts(mode)
        }
        
        return $config
    }
    
    # Gibt das equivalente Tool-Kommando aus
    proc print_spawn_command {config} {
        puts "\n🛠️  Tool-Aufruf:"
        puts "=================================================="
        puts "sessions_spawn("
        
        dict for {key value} $config {
            if {[string is alpha $value] || [string is alnum $value]} {
                puts "    $key=\"$value\""
            } else {
                puts "    $key=$value"
            }
        }
        
        puts ")"
        puts "=================================================="
    }
    
    # Gibt das equivalente Slash-Kommando aus
    proc print_slash_command {config} {
        set task [dict get $config task]
        set label "agent"
        if {[dict exists $config label]} {
            set label [dict get $config label]
        }
        set model ""
        if {[dict exists $config model]} {
            set model [dict get $config model]
        }
        
        set cmd "/subagents spawn $label \"$task\""
        if {$model ne ""} {
            append cmd " --model $model"
        }
        if {[dict exists $config thinking]} {
            set thinking [dict get $config thinking]
            append cmd " --thinking $thinking"
        }
        
        puts "\n💬 Slash Command:"
        puts "=================================================="
        puts $cmd
        puts "=================================================="
    }
}

# Hauptprogramm
proc main {} {
    global MODELS argv
    
    # Kommandozeilenoptionen parsen
    set options {
        {task.arg "" "Aufgabenbeschreibung"}
        {label.arg "" "Optionaler Label"}
        {model.arg "" "KI-Modell"}
        {thinking.arg "" "Thinking Level (low|medium|high)"}
        {timeout.arg 900 "Timeout in Sekunden (default: 900)"}
        {thread "Thread-Binding aktivieren"}
        {mode.arg "run" "Run mode (run|session)"}
        {output.arg "tool" "Output format (tool|slash|json)"}
    }
    
    if {[catch {array set params [cmdline::getoptions argv $options]} result]} {
        puts stderr "Fehler beim Parsen der Argumente: $result"
        exit 1
    }
    
    # Validierung
    if {$params(task) eq ""} {
        puts stderr "Fehler: --task ist erforderlich"
        exit 1
    }
    
    if {$params(model) ne "" && [lsearch -exact $MODELS $params(model)] == -1} {
        puts stderr "Ungültiges Modell: $params(model)"
        puts stderr "Verfügbare Modelle: [join $MODELS ", "]"
        exit 1
    }
    
    if {$params(thinking) ne "" && [lsearch -exact {low medium high} $params(thinking)] == -1} {
        puts stderr "Ungültiger Thinking-Wert: $params(thinking)"
        puts stderr "Erlaubt: low, medium, high"
        exit 1
    }
    
    if {$params(mode) ne "run" && $params(mode) ne "session"} {
        puts stderr "Ungültiger Mode: $params(mode)"
        puts stderr "Erlaubt: run, session"
        exit 1
    }
    
    if {$params(output) ne "tool" && $params(output) ne "slash" && $params(output) ne "json"} {
        puts stderr "Ungültiger Output-Typ: $params(output)"
        puts stderr "Erlaubt: tool, slash, json"
        exit 1
    }
    
    # Konfiguration erstellen
    set threadFlag [expr {$params(thread) ? "true" : "false"}]
    set config [SubAgentSpawner::get_spawn_config \
                    task $params(task) \
                    label $params(label) \
                    model $params(model) \
                    thinking $params(thinking) \
                    timeout $params(timeout) \
                    thread $threadFlag \
                    mode $params(mode)]
    
    # Ausgabe
    puts "✅ Sub-Agent Konfiguration:"
    puts [::json::dict2json $config]
    
    switch $params(output) {
        "tool" {
            SubAgentSpawner::print_spawn_command $config
        }
        "slash" {
            SubAgentSpawner::print_slash_command $config
        }
        "json" {
            puts "\n📄 JSON:"
            puts [::json::dict2json $config]
            
            # Speichere als Datei
            set label "spawn"
            if {[dict exists $config label]} {
                set label [dict get $config label]
            }
            set outputFile "/tmp/subagent_${label}.json"
            set fp [open $outputFile w]
            puts $fp [::json::dict2json $config]
            close $fp
            puts "💾 Gespeichert: $outputFile"
        }
    }
}

# Starte Hauptprogramm
if {[info script] eq $argv0} {
    main
}
