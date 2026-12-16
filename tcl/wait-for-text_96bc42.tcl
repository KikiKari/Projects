# abstraction-provenance: {"artifact_sha256": "13bb3de58ea7af926bbdd4edcf0f815f545e0af6c78adb1fcc4ff11510937fac", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "tcl"}
# wait-for-text.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

dev/null` the error is hidden and grep's failure → the if condition `if printf ... | grep ...` — grep exiting 2 means the pipeline exit status is 2, which is truthy → the `if` branch not taken → continue polling. So invalid regex in bash: grep errors each iteration, never matches, loops until timeout. In Tcl, regexp with invalid pattern throws → uncaught → script dies with error. Different behavior! To mimic: catch regexp errors and treat as no-match:

```tcl
if {[catch {regexp -line -- $pattern $text} matched]} {
    set matched 0
}
```

Hmm, is that over-engineering? The bash behavior with invalid regex: grep prints error to stderr (redirected to /dev/null), exits 2, pipeline exit code 2 → `if ! pipeline` → wait, the bash code is:

```bash
if printf '%s\n' "$pane_text" | grep $grep_flag -- "$pattern" >/dev/null 2>&1; then
    exit 0
fi
```

grep exit 2 (error) → condition false → no exit → continue loop. So yes, invalid regex → poll until timeout → timeout message → exit 1. To be faithful, catch the regexp error and treat as no match. I'll do that. It's a small addition.

Also note `grep $grep_flag` unquoted — word splitting, fine, it's just `-E` or `-F`.

Also `-- "$pattern"` — pattern starting with `-` handled. In Tcl, regexp pattern is just a string, no issue.

Now the main loop:

```tcl
set start_epoch [clock seconds]
set deadline [expr {$start_epoch + $timeout}]

while {1} {
    # -J joins wrapped lines, -S uses negative index to read last N lines
    set pane_text ""
    catch {exec tmux capture-pane -p -J -t $target -S -$lines 2>@stdout} ...
```

Hmm wait. `2>/dev/null` in Tcl exec: `exec tmux capture-pane -p -J -t $target -S -$lines 2>/dev/null`. Hmm, but there's a subtlety: Tcl's exec redirection `2>/dev/null` — Tcl opens /dev/null. On non-Unix... whatever, target is Unix (tmux). Fine.

Actually, alternative: `2>@stderr`? No, we want to discard. `2>/dev/null` works in Tcl exec. Yes: "2>/dev/null" is valid Tcl exec redirection.

But hold on: when `catch {exec ... 2>/dev/null} pane_text` catches an error, pane_text is set to the error message, e.g., "tmux: can't find session ..." — wait no, stderr was redirected to /dev/null, so the error message would be like "child process exited abnormally". So pane_text would contain "child process exited abnormally" — which could theoretically match the pattern! E.g., pattern "child" would falsely match. Bash: `$(tmux ... 2>/dev/null || true)` — on failure, command substitution captures stdout (empty), `|| true` makes status 0, pane_text="". So bash sets pane_text to "" on failure. To be faithful, on catch failure set pane_text to "".

```tcl
set pane_text ""
catch {exec tmux capture-pane -p -J -t $target -S -$lines 2>/dev/null} pane_text
if {$catch_status != 0} { set pane_text "" }
```

Hmm, catch returns status; I need to capture it:

```tcl
if {[catch {exec tmux capture-pane -p -J -t $target -S -$lines 2>/dev/null} text]} {
    set pane_text ""
} else {
    set pane_text $text
}
```

Wait, but there's another subtlety: exec trims trailing newline(s) from output? Tcl exec: "If the last character of the output is a newline, it is removed"? Actually Tcl exec removes a single trailing newline from the output. Bash `$(...)` strips ALL trailing newlines. Minor difference; for grep matching purposes irrelevant. For the timeout dump, bash printf '%s\n' adds one newline back. Tcl puts adds one. If tmux output ends with "\n\n", bash strips both, printf adds one → single \n. Tcl exec strips one → text ends with "\n", puts adds another → "\n\n". Minor difference in the error dump. Not critical. Could normalize: `set pane_text [string trimright $pane_text "\n"]`? Hmm, that would mimic bash exactly. Bash strips all trailing newlines.
