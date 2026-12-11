# abstraction-provenance: {"artifact_sha256": "aec05cf25099082e5d402d6af2a34cfa5fa6ce86082ed65ce48436090a175b9e", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "tcl"}
# sync_bulk.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

_dry` (dry_run as 1/0 boolean). Since the sibling Tcl module presumably takes a bool; we'll pass $dry_run which is 0/1. To be safe convert: `set dry $dry_run` already 0/1.

Now output formatting:

```python
print("\n" + "=" * 60)
print(f"Bulk Sync {'DRY-RUN' if dry_run else 'EXECUTED'} - Zusammenfassung")
...
```

Tcl:

```tcl
puts ""
puts [string repeat = 60]
puts "Bulk Sync [expr {$dry_run ? {DRY-RUN} : {EXECUTED}}] - Zusammenfassung"
```

Careful with expr string handling — use if instead:

```tcl
set mode [expr {$dry_run ? "DRY-RUN" : "EXECUTED"}]
puts "Bulk Sync $mode - Zusammenfassung"
```

Then:

```tcl
puts [string repeat = 60]
```

Wait — string repeat: `string repeat "=" 60`. Note `puts [string repeat = 60]` — "=" as literal? `string repeat = 60` — the parser takes first non-option arg? `string repeat ?-option? char count`? Usage: `string repeat string count`. `string repeat = 60` — "=" is the string, 60 count. But careful: Tcl might interpret "=" fine. Yes ok, but I'll quote: `string repeat "=" 60`.

Count of synced: `puts "✅ Synchronisiert: [llength $synced]"` — but wait, lists: we append strings like "$skill → Git". llength works if items are single elements — appended via lappend, so each appended string is one element even if it contains spaces? lappend treats the argument as one element, quoting as needed — yes, `lappend list "a b"` appends single element. Good.

But careful: if skill names contain characters that make lappend quoting — no, lappend always appends args as single elements. Good.

Skipped printing: `if {[llength $skipped] <= 10}` → print each with "   - $item"; else print "   - [llength $skipped] Skills (bereits synchron oder Validierung fehlgeschlagen)".

Note Python prints `f"   - {item}"` with three spaces then "- ". And `\n⏭️  Übersprungen:` — includes two spaces after the emoji. Reproduce strings exactly (UTF-8 emojis). Tcl handles UTF-8 fine.

Now the log call for errors: `log(f"Error processing {skill}: {e}", "ERROR")`.

Exception handling: `catch { ... } err` → log error, append failed.

Structure per skill:

```tcl
foreach skill $all_skills {
    set clawhub_path [file join $CLAWHUB_DIR $skill]
    set git_path [file join $GIT_DIR $skill]
    if {[catch {
        # body; errors propagate via "error"
    } err]} {
        log "Error processing $skill: $err" ERROR
        lappend failed $skill
    }
}
```

Inside body:

```tcl
set clawhub_exists [file isdirectory $clawhub_path]
set git_exists [file isdirectory $git_path]
```

Python uses `.exists()` — exists true for files too, but these are dir entries collected as dirs, so isdirectory appropriate. Edge: a dir entry was a dir at collection time but deleted later → exists False. Fine.

Branch 1: clawhub exists, git doesn't:
```tcl
if {$clawhub_exists && !$git_exists} {
    if {[validate_skill $clawhub_path]} {
        log "Syncing $skill to Git..."
        if {[sync_to_git $skill $dry]} {
            lappend synced "$skill → Git"
        } else {
            lappend failed $skill
        }
    } else {
        lappend skipped "$skill (validation failed)"
    }
}
```

Hmm wait, validate_skill truthiness: if the proc returns "0"/"1", Tcl `if` works. If it returns empty string → error → caught → failed. Python: `if validate_skill(...)` with False → skip branch → appended skipped. Empty-string return would differ. To be safe, wrap truthiness: `if {[is_true [validate_skill $clawhub_path]]}` where:

```tcl
proc is_true {value} {
    # Python-Wahrheit: leere Werte und explizite Falsch-Angaben gelten als falsch
    if {$value eq ""} { return 0 }
    if {![catch {expr {bool($value)}} res
