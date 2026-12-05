# abstraction-provenance: {"artifact_sha256": "edd4696e9d96f7662e746c147234ba5ccc1831eaa186e78fab86864f8d812a3c", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "tcl"}
# tiktok-check-profile.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

Oops — ignore that last paragraph; let me restate: whitespace strings → 0; so empty → return anyway. `Number("abc")` → NaN → return. Tcl: `string is double -strict` fails for "" and "abc". Good enough.

/proc/loadavg format: `0.52 0.58 0.59 1/3839 12345`. First field = 1-min load. os.loadavg() on Linux returns that. So:

```tcl
proc readLoadAvg {} {
    # os.loadavg()[0] -> 1-Minuten-Last aus /proc/loadavg
    if {[catch {open /proc/loadavg} f]} {return ""}
    set data [read $f]
    close $f
    if {[regexp {^\s*([0-9]+(?:\.[0-9]+)?)} $data -> one]} {return $one}
    return ""
}
```

CPU count: parse /proc/cpuinfo count of lines starting with "processor". Or /sys/devices/system/cpu/online? Simplest: 

```tcl
proc readCpuCount {} {
    set n 0
    if {![catch {open /proc/cpuinfo} f]} {
        set n [llength [regexp -all -inline -line {^processor\s*:} [read $f]]]
        close $f
    }
    if {$n < 1} {
        # Fallback: Anzahl CPU-Verzeichnisse unter /sys
        set n [llength [glob -nocomplain -directory /sys/devices/system/cpu cpu*]]
    }
    if {$n < 1} {set n 1}
    return $n
}
```

Hmm, glob cpu* includes cpufreq, cpuidle... directories like "cpu0","cpu1", but also "cpufreq","cpuletter"? /sys/devices/system/cpu contains: cpu0, cpu1, ..., cpufreq, cpuidle, hotplug, isolated, kernel_max, modalias, offline, online, possible, powernow!, present, uevent... glob cpu* matches cpufreq, cpuidle too. Filter with regexp `^cpu\d+$`. Fine:

```tcl
set n [llength [regexp -all -inline {^cpu\d+$} [join [glob -tails -nocomplain -directory /sys/devices/system/cpu cpu*] " "]]]
```
Messy. Simpler: count via loop:
```tcl
set n 0
foreach d [glob -nocomplain -directory /sys/devices/system/cpu cpu*] {
    if {[regexp {(^|/)cpu\d+$} $d]} {incr n}
}
```

OK.

Alternatively use `tcl_platform`? In Tcl 8.6.10+ there is `::tcl::numberOfProcessors`? No. Tcl 8.7 added `tcl::mathfunc`? No. There's `$tcl_platform(machine)` no. Keep /proc parsing with fallbacks.

Also there's `nproc` command — but that's external; /proc parsing is fine with fallback.

Normalized load > limit → stderr `NODE_BUSY normalizedLoad=%.2f limit=%s`. toFixed(2) → %.2f. limit printed as JS would print the number: e.g., "2" if 2, "2.5" if 2.5. Tcl: if limit is integer-valued, print without decimals. Format: use `expr {$limit}` string rep? Tcl's string rep of double 2.0 is "2.0" whereas JS prints 2. Handle: if limit == int(limit) → format %d. Let me write helper `jsNumber`:

```tcl
proc jsNumberString {n} {
    if {$n == wide($n)} {return [format %lld [expr {wide($n)}]]}
    return [string map [list "," "."] [format %.17g $n]] ... 
}
```
Hmm overkill; simpler: 
```tcl
if {$limit == int($limit)} { set limitStr [expr {int($limit)}] } else { set limitStr $limit }
```
That prints "2" or "2.5". Good.

Now the fetch and parsing. Let me write the whole script.

Structure:

```tcl
#!/usr/bin/env tclsh
# TikTok Live Status Checker
# Prüft ausschließlich profilgebundene Live-Indikatoren.
# ...
```

Global variables: UA constant.

Main flow:

```tcl
set rawUsername [lindex $argv 0]
if {$rawUsername eq ""} {
    puts stderr "Usage: tclsh tiktok-check
