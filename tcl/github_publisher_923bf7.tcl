# abstraction-provenance: {"artifact_sha256": "bf5f22c8cb3cf311c7b4cd646d3c1e9157d8b795bb8842be60c871312d6663ae", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "tcl"}
# github_publisher.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

key` returns whether the key exists; an empty-list value is still a value... Actually in Tcl, `dict set st observer_commit_outbox {}` then `dict exists $st observer_commit_outbox` → 1. Good. But careful: an empty dict `{}` as a value — `dict exists` still true since the key exists in the parent dict. Good.

`isinstance(pending, list)` → in Tcl, check `::tcl::mathop`? We can check it's a valid Tcl list: `catch {llength $pending}` → but almost any string is a valid list. Hmm. For a dict key holding a list, the Python type check distinguishes list vs non-list (e.g., dict or string). In Tcl, strings are lists... We can approximate: check that it's a proper list (catch llength) — nearly everything is. Alternatively skip the strict type check but preserve error raising: "invalid observer outbox" ValueError. We should raise an error if the value is not a list. In Tcl, we can attempt `foreach` over it — any string that's a valid list works; if it's a dict (even-numbered), it would iterate as key-value pairs... but we can't truly distinguish. Hmm.

Given the port context (other Tcl files in this project — this looks like the "OpenClaw"/"abstractions" porting exercise where code gets ported language-to-language and correctness of behavior matters), I'll implement reasonable type checks:
- list check: `string is list` doesn't exist... `catch {llength $v}` returns 0 only for invalid lists (unbalanced braces/quotes). A dict is also a list. A string "abc" is a list of one element. So the check is weak but harmless. For "not a list", e.g., value could be a dict — but in our state it's created by us as a list. The Python check is defensive. I'll implement: `if {[catch {llength $pending} len] || ...}` hmm. Let me just check it's a valid list: `if {![github_publisher::is_list $pending]} { error ... }`. Actually let me think about what values could break: if pending is a dict (from JSON state load, maybe), llength gives even count, foreach iterates elements — keys and values mixed. That would differ from Python. But in the Tcl port, state is managed consistently. I'll do a best-effort check: valid list AND (if it's also a valid dict with even length... no, can't distinguish). I'll keep it simple: check `llength` parses.

Similarly `isinstance(pending, dict)` for observer_uncertain_publications: check `dict isdict`? There's no built-in `dict isdict`... Actually there IS: `dict isdict`? Hmm, no. Tcl 8.6 has `dict isdict value`? Let me recall dict subcommands: `dict append, dict create, dict exists, dict filter, dict for, dict get, dict getdef, dict getwithdefault, dict incr, dict info, dict keys, dict lappend, dict map, dict merge, dict remove, dict replace, dict size, dict unset, dict update, dict values, dict with`. No `isdict`. I can implement: `catch {dict size $value}` — a dict size on invalid dict raises. But any list is a dict... e.g. "a b" → dict size 1? "a b c d" → 2. A string "hello" → dict size... `dict size "hello"` → error? "hello" is not a valid dict (odd number of... it's 1 element — odd → not a dict). `dict size {a b}` = 1 (valid dict). So again, lists with even length are dicts. Can't distinguish. Best-effort: `catch {dict size $v} size` and check `$size >= 0`. Fine.

Now, the JSON parse: I need to parse GitHub API JSON responses:
- commits list: `[{"sha": "...", ...}, ...]`
- contents item: `{"encoding": "base64", "content": "...", "sha": "...", ...}`
- receipt (from PUT): `{"content": {...}, "commit": {"sha": "...", ...}}`

And generate JSON bodies: `{"message": "...", "branch": "...", "content": "...", "sha": "..."}`.

I'll write a recursive-descent JSON parser in Tcl producing Tcl values: objects → dicts, arrays → lists, strings → strings, numbers → strings or numbers (Tcl has ints/doubles), true/false → `true`/`false` (or
