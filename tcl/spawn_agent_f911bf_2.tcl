#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "18d8fa587f5b15fa406aa0ed9a7a9003efbf7b53438ded32e5364d6ca75bc12f", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "tcl"}
# spawn_agent.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Sub-Agent spawner - Einfache CLI für sessions_spawn

package require cmdline
package require json

# WORKSPACE ist fest eingestellt
set WORKSPACE "/home/openclaw/.openclaw/workspace"

# Füge WORKSPACE zum auto_path hinzu, falls noch nicht vorhanden
if {[lsearch -exact $::auto_path $WORKSPACE] == -1} {
    set ::auto_path [linsert $::auto_path 0 $WORKSPACE]
}

# Lade openclaw_models Modul
if {[catch {package require openclaw_models} error]} {
    puts stderr "Modellkonfiguration kann nicht geladen werden: $error"
    exit 1
}

# Verfügbare Modelle abrufen
if {[catch {configured_models} MODELS]} {
    puts stderr "Modellkonfiguration kann nicht geladen werden: $::errorInfo"
    exit 1
}

# Hilfsfunktion zur Erstellung der Konfiguration
proc get_spawn_config {args} {
    global MODELS
    array set params $args
    
    set config [dict create task $params(task)]
    
    if {[info exists params(label)] && $params(label) ne ""} {
        dict set config label $params(label)
    }
    if {[info exists params(model)] && $params(model) in $MODELS} {
        dict set config model $params(model)
    }
    if {[info exists params(thinking)] && $params(thinking) ne ""} {
        dict set config thinking $params(thinking)
    }
    if {[info exists params(timeout)] && $params(timeout) != ""} {
        dict set config runTimeoutSeconds $params(timeout)
    }
    if {[info exists params(thread)] && $params(thread)} {
        dict set config thread true
        if {$params(mode) eq "run"} {
            dict set config mode "session"
        } else {
            dict set config mode $params(mode)
        }
    } else {
        dict set config mode $params(mode)
    }
    
    return $config
}

# Gibt das equivalente Tool-Kommando aus
proc print_spawn_command {config} {
    puts "\n🛠️  Tool-Aufruf:"
    puts "=================================================="
    puts "sessions_spawn("
    
    dict for {key value} $config {
        if {[string is integer $value] || [string is boolean $value]} {
            puts "    $key=$value"
        } else {
            puts "    $key=\"$value\""
        }
    }
    puts ")"
    puts "=================================================="
}

# Gibt das equivalente Slash-Kommando aus
proc print_slash_command {config} {
    set task [dict get $config task ""]
    set label [dict get $config label "agent"]
    set model [dict get $config model ""]
    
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

# Hauptprogramm
proc main {} {
    global MODELS argv
    
    # Optionen definieren
    set options {
        {task.arg "" "Aufgabenbeschreibung"}
        {label.arg "" "Optionaler Label"}
        {model.arg "" "KI-Modell"}
        {thinking.arg "" "Thinking Level"}
        {timeout.arg 900 "Timeout in Sekunden (default: 900)"}
        {thread "Thread-Binding aktivieren"}
        {mode.arg "run" "Run mode"}
        {output.arg "tool" "Output format"}
        {help "Zeige Hilfe"}
    }
    
    # Beschreibung für die Hilfe
    set usage "Sub-Agent Spawn Helper\n\nOptionen:\n"
    
    # Parse Kommandozeilenargumente
    if {[catch {cmdline::typedGetoptions argv $options} result]} {
        puts stderr $result
        exit 1
    }
    
    array set opts $result
    
    # Wenn help angefordert wurde
    if {$opts(help)} {
        puts [cmdline::typedUsage $options $usage]
        puts ""
        puts "Beispiele:"
        puts "  [file tail $argv0] --task \"Analyze logs\""
        puts "  [file tail $argv0] --task \"Code review\" --model openrouter/anthropic/claude-haiku-4.5 --timeout 1800"
        puts "  [file tail $argv0] --task \"Batch process\" --label \"batch-worker\" --thread"
        return
    }
    
    # Validierung der Pflichtoption
    if {$opts(task) eq ""} {
        puts stderr "Fehler: --task ist erforderlich"
        exit 1
    }
    
    # Validierung von model
    if {$opts(model) ne "" && $opts(model) ni $MODELS} {
        puts stderr "Fehler: Ungültiges Modell '$opts(model)'. Gültige Modelle sind: [join $MODELS ", "]"
        exit 1
    }
    
    # Validierung von thinking
    if {$opts(thinking) ne "" && $opts(thinking) ni {"low" "medium" "high"}} {
        puts stderr "Fehler: Ungültiger Thinking-Wert '$opts(thinking)'. Gültige Werte sind: low, medium, high"
        exit 1
    }
    
    # Validierung von mode
    if {$opts(mode) ni {"run" "session"}} {
        puts stderr "Fehler: Ungültiger Mode-Wert '$opts(mode)'. Gültige Werte sind: run, session"
        exit 1
    }
    
    # Validierung von output
    if {$opts(output) ni {"tool" "slash" "json"}} {
        puts stderr "Fehler: Ungültiger Output-Wert '$opts(output)'. Gültige Werte sind: tool, slash, json"
        exit 1
    }
    
    # Konfiguration erstellen
    set config_params [list \
        task $opts(task) \
        label $opts(label) \
        model $opts(model) \
        thinking $opts(thinking) \
        timeout $opts(timeout) \
        thread $opts(thread) \
        mode $opts(mode) \
    ]
    
    set config [get_spawn_config {*}$config_params]
    
    puts "✅ Sub-Agent Konfiguration:"
    puts [::json::writeobject $config]
    
    switch $opts(output) {
        "tool" {
            print_spawn_command $config
        }
        "slash" {
            print_slash_command $config
        }
        "json" {
            puts "\n📄 JSON:"
            puts [::json::writeobject $config]
            
            # Speichere als Datei
            set label [dict get $config label "spawn"]
            set output_file "/tmp/subagent_${label}.json"
            set fh [open $output_file w]
            puts $fh [::json::writeobject $config]
            close $fh
            puts "💾 Gespeichert: $output_file"
        }
    }
}

# Starte das Programm
if {[info script] eq $argv0} {
    main
}
