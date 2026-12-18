# abstraction-provenance: {"artifact_sha256": "a07faa9261c50141c000f7c3bd588855ae95624137dcd6d80368d5195084af6d", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "tcl"}
# sync_clawhub_git.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
# auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

parts:
    return False
if parts[0] == root.name:
    return True
return any(parts[i] == parts[i-1] for i in range(1, len(parts)))
```

root.name = basename of root. E.g., root = CLAWHUB_DIR/skill_name, root.name = skill_name. So if the first component of rel_path equals the skill name → duplicate folder <skill>/<skill>. Also any consecutive equal components → e.g., scripts/scripts.

In Tcl: root name = [file tail $root]. rel_path parts = list. Check parts[0] == rootname; check consecutive equality.

Note: root could be like "skills/foo" — file tail gives "foo". But what if root is "." or has trailing slash? In our usage root is always a proper path. OK.

Now the walk in Tcl:

```tcl
proc _walk {root rootName relParts resultName} {
    global IGNORED_NAMES
    upvar 1 $resultName result
    set current [eval file join [list $root] $relParts]  ;# or file join $root {*}$relParts
    set keptDirs {}
    foreach directory [lsort [glob -nocomplain -directory $current -types d *]] {
        set name [file tail $directory]
        if {[lsearch -exact $IGNORED_NAMES $name] >= 0} { continue }
        if {[string match "__pycache__*" $name]} { continue }
        set relDir [linsert $relParts end $name]  ;# linsert? no: concat
        set relDir [list {*}$relParts $name]
        if {_is_generated_duplicate_path $rootName $relDir} { continue }
        lappend keptDirs $name
    }
    if {![_is_ignored_path_parts $relParts]} {
        foreach file [lsort [glob -nocomplain -directory $current -types f *]] {
            set name [file tail $file]
            if {[lsearch -exact $IGNORED_NAMES $name] >= 0} { continue }
            if {[string match "*.pyc" $name]} { continue }
            set relPath [list {*}$relParts $name]
            if {[_is_ignored_path_parts $relPath]} { continue }
            if {[_is_generated_duplicate_path $rootName $relPath]} { continue }
            if {$name eq "SKILL.md" && $relPath ne [list SKILL.md]} { continue }
            if {![file isfile $file]} { continue }
            lappend result [list $file $relPath]
        }
    }
    foreach d $keptDirs {
        _walk $root $rootName [list {*}$relParts $d] result
    }
}
```

Hmm wait — os.walk yields files and dirs; hidden files (starting with dot) are included by os.walk. `glob *` in Tcl — does glob include hidden files? By default, Tcl's glob does NOT match files beginning with a dot? Let me recall: "If the pattern does not start with a dot, then files starting with a dot are not matched"? Hmm. Actually Tcl glob: unlike Unix shells, glob patterns DO match leading dots? Let me think. Tcl `glob *.tcl` — does it return `.hidden.tcl`? I believe Tcl's glob does match hidden files — no wait. From the Tcl man page on glob: "If the first character of a filename is a period, it must be matched explicitly"? Hmm, that's fnmatch behavior. Let me recall Tcl glob specifics.

Tcl glob man page: "glob ... Returns a list of the files whose names match any of the pattern arguments." And there's a note: "If a pattern starts with './' ..." Hmm. I recall that Tcl's glob does NOT have special handling of dotfiles — `glob *` returns all entries including dotfiles? Actually no. Let me think about known behavior: In Tcl, `glob *` in a directory containing `.foo` — I believe it DOES include `.foo`. Hmm, wait. I've seen discussions: Tcl's glob matches hidden files with `*`? Let me recall the source: Tcl's glob uses its own pattern matching (Tcl_StringMatch) on entries from readdir, without skipping dotfiles. Yes — I'm fairly confident Tcl glob does not skip dotfiles; `glob *` includes `.hidden`. For example, `glob -directory ~ *` returns dotfiles too. Yes, Tcl's glob has no dotfile special-casing. Good — that matches os.walk behavior (includes hidden files).

But careful: glob with `-types f` and pattern `*` — matches all names. Also glob might error on unreadable directories; use `-
