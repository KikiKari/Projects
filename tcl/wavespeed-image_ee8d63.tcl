# abstraction-provenance: {"artifact_sha256": "630a71c2889eb4c576804509c8e15dd58e5f1ff6ec263fe690f26a786ffe5688", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "tcl"}
# wavespeed-image.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

Wait, I wrote a stray ``` above — ignore; continue.

```tcl
        # Kostenhinweis anzeigen
        showCostWarning [llength $imagePaths]

        # Dry run
        if {[argvContains "--dry-run"]} {
            puts "✅ Dry-run: Keine API-Anfrage gesendet\n"
            exit 0
        }

        # Bestätigung prüfen
        if {![confirmExecution]} {
            puts "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen"
            puts "   Befehl: wavespeed-image analyze [join $imagePaths { }] --prompt \"$prompt\" --confirm\n"
            exit 0
        }

        # Ausführen
        set result [analyzeImages $imagePaths $prompt]

        if {[dict get $result success]} {
            puts "✅ Analyse abgeschlossen\n"
            foreach r [dict get $result results] {
                puts "📄 [dict get $r file]:"
                puts "   [dict get $r analysis]\n"
            }
        }
    } else {
        puts stderr "❌ Unbekannter Befehl: $command"
        showUsage
        exit 1
    }
}
```

Wait — JS dry-run check: `args.includes('--dry-run')` — checks whole args. My argvContains checks $::argv — same. But note: I skip `--dry-run` in the parse loop; using argvContains is faithful.

Hmm, but there's a subtle difference: JS checks `args.includes('--dry-run')` where args = process.argv.slice(2). argvContains on $::argv — $::argv is exactly the args. Equivalent. Good.

The "Befehl:" line: JS: `wavespeed-image analyze ${imagePaths.join(' ')} --prompt "${prompt}" --confirm\n` — join with space. Tcl: `[join $imagePaths { }]`. Good.

Note: `puts "...--confirm\n"` — puts adds another newline → JS console.log with trailing \n in string → same double newline. Match.

Now the trailing catch:

```tcl
if {[catch {main} err]} {
    puts stderr "❌ Fehler: $err"
    exit 1
}
```

JS: `main().catch(err => { console.error('❌ Fehler:', err.message); process.exit(1); })`. Tcl equivalent good.

Also, JS main is async and analyzeImages awaited; no real async needed in Tcl.

One more check: `dict get $result success` returns 1 → truthy. Good.

Also `format %-44s $imageCount` — imageCount is number like 3 → "3" padded to 44. JS String(3).padEnd(44). Match.

Now about `set args $::argv` inside proc main — variable named `args` inside a proc: `args` is special only in proc argument lists, not as a local variable name. `set args $::argv` is fine. But to avoid confusion, maybe name it `argv` or `cliArgs`. I'll use `cliArgs` or just `args` — it's fine as a local var. Actually, careful: inside a proc, `args` as a local variable is perfectly legal. But some linters complain. I'll use `args` anyway or rename to `allArgs`. Let me use `args` — no, let me be safe and use `cliArgs`.

Also the parse loop uses `set a [lindex $cliArgs $i]`.

Global constants: I define them at top level as globals; inside procs reference with `$::MAX_IMAGES` etc. Or use `variable` inside procs. Using `::` prefix is fine.

Wait, `showCostWarning` uses `$::PRICE_PER_IMAGE` — defined at top level → global namespace. Good.

Also `expr {$imageCount * $::PRICE_PER_IMAGE}` — PRICE_PER_IMAGE = 0.14 → double math. format %.2f → good.

Edge: JS `(imageCount * PRICE_PER_IMAGE).toFixed(2)` — e.g., 3*0.14=0.42 → "0.42". Tcl: expr {3*0.14} = 0.42 (0.41999999999999998?) → format %.2f → "0.42". Good.

Now, about `fconfigure stdout -encoding utf-8`: If stdout is a terminal with non-utf-8 encoding... setting utf-8 ensures emojis output as UTF-8 bytes. Reasonable.

Also, should I handle the case where script is run with `tclsh script.tcl`? Shebang `#!/usr/bin/env tclsh` per rule
