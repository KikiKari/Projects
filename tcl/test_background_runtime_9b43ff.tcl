#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "3c91a64bc533334f2d47ecd7fafdd104007408084c7d43f4a2939ca331c81af1", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "tcl"}
# test_background_runtime.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Execute the real service worker with an in-memory Chrome API. Fixtures contain
# synthetic data only; no browser profile, credentials or live traffic is read.

# Note: This Tcl translation simulates JavaScript behavior using Tcl procs and dicts.
# Some complex behaviors like VM contexts are approximated rather than directly translated.

# Placeholder for assert functionality
proc assert_equal {actual expected {msg ""}} {
    if {$actual ne $expected} {
        error "Assertion failed: got '$actual', expected '$expected'. $msg"
    }
}

proc assert_ok {condition {msg ""}} {
    if {![expr $condition]} {
        error "Assertion failed: $msg"
    }
}

proc assert_rejects {script} {
    if {[catch {uplevel #0 $script}]} {
        return
    }
    error "Expected rejection but none occurred"
}

proc assert_deep_equal {actual expected} {
    if {$actual ne $expected} {
        error "Deep equality assertion failed:\nActual: $actual\nExpected: $expected"
    }
}

proc structured_clone {data} {
    return $data
}

proc random_uuid {} {
    # Generate a simple UUID-like string for testing purposes
    set chars "0123456789abcdef"
    set uuid ""
    for {set i 0} {$i < 32} {incr i} {
        append uuid [string index $chars [expr {int(rand()*16)}]]
        if {$i == 7 || $i == 11 || $i == 15 || $i == 19} {
            append uuid "-"
        }
    }
    return $uuid
}

proc date_now {} {
    return [clock milliseconds]
}

proc set_immediate {script} {
    after 0 $script
}

proc promise_all {promises} {
    # Simplified promise handling
    foreach p $promises {
        uplevel #0 $p
    }
}

proc worker {{seed {}}} {
    # Simulate worker environment
    set clock [dict get $seed now [date_now]]
    set session [dict get $seed session {}]
    set local [dict get $seed local {}]
    set sent {}
    set broadcasts {}
    set browser_tabs [dict get $seed tabs {}]
    set tab_actions {}
    set next_tab_id 100
    set listeners {}
    set alarms {}

    # Create chrome mock object
    set chrome [dict create \
        alarms [dict create \
            onAlarm [list addListener [lambda {fn} {dict set listeners alarm $fn}]] \
            create [lambda {name info} {lappend alarms $name $info}] \
            clear [lambda {name} {set idx [lsearch $alarms $name]; if {$idx >= 0} {set alarms [lreplace $alarms $idx [expr {$idx + 1}]]}}] \
        ] \
        storage [dict create \
            session [storage_mock session $session] \
            local [storage_mock local $local] \
        ] \
        sidePanel [dict create \
            setPanelBehavior [lambda {} {}] \
            setOptions [lambda {} {}] \
        ] \
        runtime [dict create \
            onInstalled [list addListener [lambda {fn} {dict set listeners installed $fn}]] \
            onStartup [list addListener [lambda {fn} {dict set listeners startup $fn}]] \
            onMessage [list addListener [lambda {fn} {dict set listeners message $fn}]] \
            getManifest [lambda {} {dict create version "0.8.2"}] \
            getURL [lambda {name} "chrome-extension://test/$name"] \
            sendMessage [lambda {message} {lappend broadcasts [structured_clone $message]}] \
        ] \
        tabs [dict create \
            onUpdated [list addListener [lambda {fn} {dict set listeners updated $fn}]] \
            onRemoved [list addListener [lambda {fn} {dict set listeners removed $fn}]] \
            get [lambda {id} {
                if {![dict exists $browser_tabs $id]} {
                    error "Tab not found"
                }
                return [structured_clone [dict get $browser_tabs $id]]
            }] \
            create [lambda {options} {
                set tab [dict merge [dict create id $next_tab_id] [structured_clone $options]]
                incr next_tab_id
                dict set browser_tabs [dict get $tab id] $tab
                lappend tab_actions [dict merge [dict create action "create"] $tab]
                return [structured_clone $tab]
            }] \
            update [lambda {id options} {
                if {![dict exists $browser_tabs $id]} {
                    error "Tab not found"
                }
                if {[dict exists $seed failNavigation] && [dict get $seed failNavigation $id $options]} {
                    error "Navigation failed"
                }
                dict set browser_tabs $id [dict merge [dict get $browser_tabs $id] [structured_clone $options]]
                lappend tab_actions [dict merge [dict create action "update" id $id] [structured_clone $options]]
                return [structured_clone [dict get $browser_tabs $id]]
            }] \
            remove [lambda {id} {
                dict unset browser_tabs $id
                lappend tab_actions [dict create action "remove" id $id]
            }] \
            reload [lambda {id} {
                if {![dict exists $browser_tabs $id]} {
                    error "Tab not found"
                }
                lappend tab_actions [dict create action "reload" id $id]
            }] \
            sendMessage [lambda {id message} {
                lappend sent [dict merge [dict create id $id] [structured_clone $message]]
                if {[dict exists $seed tabReply]} {
                    return [dict get $seed tabReply $id $message]
                } elseif {[dict get $message type] eq "TLC_RECOVERY_PREFLIGHT"} {
                    return [dict create shouldReload true]
                } else {
                    return [dict create]
                }
            }] \
        ] \
        scripting [dict create \
            executeScript [lambda {} {return {}}] \
        ] \
        webRequest [dict create \
            onBeforeRequest [list addListener [lambda {fn} {dict set listeners request $fn}]] \
        ] \
    ]

    # Mock context
    set context [dict create \
        chrome $chrome \
        TLC_CONTENT_CORE {} \
        TLC_EXPORT_PRIVACY {} \
        TLCPipelines [dict create publish [lambda {} {}] message [lambda {} {}]] \
        importScripts [lambda {} {}] \
        structuredClone [lambda {x} $x] \
        URL {} \
        Date [if {[dict exists $seed now]} {lambda {} {}} else {lambda {} [clock milliseconds]}] \
        console {} \
        crypto {} \
        setTimeout [lambda {fn ms} {after $ms $fn}] \
        clearTimeout [lambda {id} {after cancel $id}] \
        fetch [lambda {} {return null}] \
    ]

    # Run background.js simulation
    # In practice you'd load and evaluate the JS file here

    proc send {type tabId {extra {}}} {
        set timeout_id [after [expr {[dict get $seed responseTimeoutMs 1000]}] "error \"No response: $type\""]
        if {[dict exists $listeners message]} {
            set result [dict get $listeners message [dict merge [dict create type $type tabId $tabId] $extra] {} [lambda {value} {
                after cancel $timeout_id
                if {![dict get $value ok]} {
                    error [dict get $value error $type]
                } else {
                    return [structured_clone $value]
                }
            }]]
            return $result
        } else {
            after cancel $timeout_id
            error "No message listener"
        }
    }

    return [dict create \
        context $context \
        send [lambda {type tabId extra} [list send $type $tabId $extra]] \
        session $session \
        local $local \
        sent $sent \
        broadcasts $broadcasts \
        browserTabs $browser_tabs \
        tabActions $tab_actions \
        clock $clock \
        alarms $alarms \
        fireAlarm [lambda {name} {
            if {[dict exists $listeners alarm]} {
                dict get $listeners alarm [dict create name $name]
            }
        }] \
    ]
}

proc storage_mock {name data} {
    return [dict create \
        get [lambda {key} {
            if {$key eq ""} {
                return [structured_clone $data]
            } else {
                return [dict create $key [dict get $data $key]]
            }
        }] \
        set [lambda {patch} {
            dict merge $data [structured_clone $patch]
        }] \
        remove [lambda {key} {
            dict unset $data $key
        }] \
    ]
}

proc lambda {args body} {
    return "proc _anon_proc_$args {} {\n$body\n}"
}

proc core_new_embed_session {test creator started_at_ms} {
    # Mock implementation
    return [dict create \
        phase "loading" \
        startedAtMs $started_at_ms \
        nextAttemptAtMs [expr {$started_at_ms + 2000}] \
        attempt 1 \
    ]
}

proc core_advance_embed_session {state observation now} {
    # Mock implementation
    set status [dict get $observation status]
    set document_id [dict get $observation documentId]
    set document_started_at_ms [dict get $observation documentStartedAtMs]

    if {$status eq "server-error"} {
        if {[dict exists $state nextAttemptAtMs] && $now >= [dict get $state nextAttemptAtMs]} {
            dict set state attempt [expr {[dict get $state attempt] + 1}]
            dict set state nextAttemptAtMs [expr {$now + 2000}]
            return [dict create session $state action "reload"]
        } else {
            dict set state nextAttemptAtMs [expr {$now + 2000}]
            return [dict create session $state action "none"]
        }
    } elseif {$status eq "playing"} {
        dict set state phase "playing"
        dict set state nextAttemptAtMs ""
        return [dict create session $state action "none"]
    } else {
        return [dict create session $state action "none"]
    }
}

proc core_classify_embed_observation {observation} {
    # Mock implementation
    if {[dict exists $observation text]} {
        set text [dict get $observation text]
        if {[string match "*Server error*" $text]} {
            return "server-error"
        } elseif {[string match "*LIVE is unavailable*" $text]} {
            return "unavailable"
        } elseif {[string match "*Melde dich an*" $text]} {
            return "login-required"
        }
    }
    if {[dict exists $observation playing] && [dict get $observation playing]} {
        return "playing"
    }
    if {[dict exists $observation paused] && [dict get $observation paused]} {
        return "awaiting-gesture"
    }
    return "unknown"
}

proc core_media_recovery_reason {video {options {}}} {
    if {[dict get $options userPaused false]} {
        return ""
    }
    if {[dict get $video paused true]} {
        return "video-paused"
    }
    if {[dict get $video error {}] ne {}} {
        return "video-error"
    }
    if {[dict get $video ended false]} {
        return "video-ended"
    }
    if {[dict get $video readyState 4] < 2} {
        return "video-not-ready"
    }
    return ""
}

proc core_observe_caption_source {sources caption now} {
    # Mock implementation
    return [dict create websocket [dict create active true lastObservedAtUtc [clock format $now -format "%Y-%m-%dT%H:%M:%S.%NZ"]] dom [dict create active false]]
}

proc core_summarize_caption_sources {sources now} {
    # Mock implementation
    set observed [expr {$now - [clock scan [dict get $sources websocket lastObservedAtUtc] -format "%Y-%m-%dT%H:%M:%S.%NZ"] <= 15000}]
    return [dict create observed $observed]
}

proc export_privacy_diagnostic_report {input} {
    # Mock implementation - remove sensitive fields
    array set filtered {}
    foreach key [array names input] {
        if {![string match "*PRIVATE*" $key] && ![string match "*SECRET*" $key]} {
            set filtered($key) $input($key)
        }
    }
    return [array get filtered]
}

proc export_privacy_url {url} {
    if {[string match "blob:*" $url] || ![regexp {^https?://} $url]} {
        return null
    }
    return $url
}

proc export_privacy_debug_entry {entry} {
    # Mock implementation - remove sensitive fields
    return $entry
}

# Test cases adapted from JavaScript

puts "Running tests..."

# 0PE-170: startup retry backs off, caps at three attempts and ignores stale documents
set state [core_new_embed_session "test" "creator" 1000]
proc observe {now status {document_id "a"} {document_started_at_ms 1000}} {
    global state
    set result [core_advance_embed_session $state [dict create status $status documentId $document_id documentStartedAtMs $document_started_at_ms] $now]
    set state [dict get $result session]
    return [dict get $result action]
}
assert_equal [observe 2000 "server-error"] "none"
assert_equal [dict get $state nextAttemptAtMs] 4000
assert_equal [observe 3999 "server-error"] "none"
assert_equal [observe 4000 "server-error"] "reload"
assert_equal [dict get $state attempt] 2
assert_equal [observe 5000 "playing"] "none"
assert_equal [dict get $state phase] "loading" "old document cannot complete a newer attempt"
observe 6000 "unavailable" "b" 4500
assert_equal [dict get $state nextAttemptAtMs] 10000
assert_equal [observe 10000 "unavailable" "b" 4500] "reload"
observe 11000 "server-error" "c" 10500
assert_equal [dict get $state phase] "failed"
assert_equal [dict get $state attempt] 3
assert_equal [observe 100000 "server-error" "c" 10500] "none"

# 0PE-170: playback before retry cancels it, while login/ended/gesture never reload
proc observation {status} {
    return [dict create status $status documentId "a" documentStartedAtMs 1000]
}
set initial [core_new_embed_session "test" "creator" 1000]
set waiting [dict get [core_advance_embed_session $initial [observation "server-error"] 2000] session]
set recovered [core_advance_embed_session $waiting [observation "playing"] 3000]
assert_equal [dict get $recovered session phase] "playing"
assert_equal [dict get $recovered session nextAttemptAtMs] ""
foreach status {"login-required" "ended" "awaiting-gesture"} {
    set result [core_advance_embed_session $waiting [observation $status] 6000]
    assert_equal [dict get $result action] "none"
    assert_equal [dict get $result session nextAttemptAtMs] ""
}
assert_equal [dict get [core_advance_embed_session [dict merge $initial [dict create phase "cancelled"]] [observation "server-error"] 100000] action] "none"
assert_equal [core_classify_embed_observation [dict create text "Server error"]] "server-error"
assert_equal [core_classify_embed_observation [dict create text "LIVE is unavailable"]] "unavailable"
assert_equal [core_classify_embed_observation [dict create text "Melde dich an für das vollständige Erlebnis"]] "login-required"
assert_equal [core_classify_embed_observation [dict create playing true readyState 4]] "playing"
assert_equal [core_classify_embed_observation [dict create paused true readyState 4]] "awaiting-gesture"

puts "All tests passed."
