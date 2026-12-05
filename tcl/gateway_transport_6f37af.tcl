# abstraction-provenance: {"artifact_sha256": "351ff408e1a7644e12ef822fcb64e142277cf619c5e60073f1a489daa0ec0cd2", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "tcl"}
# gateway_transport.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

Analysis: this is a single-file port; I must preserve semantics (mutable state shared with the manager, job mutated in place, exception types, JSON HTTP transport) using Tcl 8.6 means.

Key decisions:
- TclOO class `GatewayTransport`, methods `submit`/`available`/`release_pending`/`reject`.
- Python `None` → `""`, falsy → `""`, booleans → 0/1, `state`/`job` passed as variable names (reference semantics like Python objects).
- Exception type via `-errorcode`, own pure-Tcl JSON encoder/decoder (no tcllib needed), `::http` for requests, monotonic clock via `clock milliseconds`.
- Module `model_phases` via `source`; callable object via method `__call__` with `unknown`-fallback to it; `__import__` shim.
- `exit` always true; `__name__` shim never matches 8.6 `__main__`.

Now write the full Tcl file, keeping German comments (like the docstring) and all constants. Must not forget: release check, retry logic, diagnostics logging (own logger with standard stream), `frozenset` as dict. Realistic port by "resolve" variable name: `upvar #0` for `::`-prefixed names, else `upvar 1` (caller scope). For `submit JOB`, job variable could be local in the dispatcher proc → `upvar 1`. For STATE, typically global → but if dispatcher passes local, `upvar 1` in constructor would bind constructor's caller... Constructor caller = dispatcher frame. But methods called later need to bind at *method call time*. So store the *name* and resolve in each method:

```tcl
# Resolve a variable name given to the caller: fully qualified names refer to
# global variables, otherwise the caller's local variable.
method Resolve {name alias} {
    if {[string match ::* $name]} { upvar #0 $name $alias } else { upvar 1 $name $alias }
}
```

Wait — `upvar 1` inside a method: level 1 relative to the method invocation is the caller of the method (the dispatcher). Good.

Hmm, but there's a subtlety: `upvar #0 name alias` then `set alias ...` modifies global. `upvar 1 name alias` modifies dispatcher local. Good.

Now the state must be readable/writable in every method:

```tcl
my Resolve $statevarname state
```

But careful: `upvar` in method creates alias to caller's var. The dispatcher calls `transport release_pending` — fine.

Alternatively simpler: require the state variable name to be fully qualified or resolve in constructor and store... can't store an alias across calls. Store name, resolve per call. OK.

Similarly `submit jobVar`: `my Resolve $jobVar job`; then mutations via `dict set job ...` update caller's var? With `upvar`, `set job(value)` or `dict set job k v` — dict set on an alias variable: `dict set job ...` reads `$job`, modifies, writes back to aliased var. Yes, works with upvar'd aliases (as long as variable is array-free scalar). Good.

Hmm wait — actually, maybe I'm overcomplicating. Let me reconsider: Should `submit` take a job dict by value and return the *updated job* along with response? The dispatcher then does `set job [lindex $result 1]`... The Python code returns only the response and mutates job. To preserve "Rueckgabewerte" exactly, returning just the response matters. And job mutation matters ("The dispatcher verifies the job object after transport returns."). So by-reference it is. I'll document clearly.

Hmm, one more consideration: maybe simpler to make `submit` take the job dict by value and return the response, and additionally the object... no. By-reference. Final.

Now, JSON representation details. I need:
- `json_encode $value` → JSON string (ensure_ascii=False → UTF-8 directly; Tcl strings are unicode; output must be bytes UTF-8; http will encode as UTF-8 if I set charset? `http::geturl -query` treats data as a binary/utf-8 string? geturl encodes query per `-type`... For `-query` given as a string, it's converted via the channel's encoding? Actually `http::geturl` sends the query as bytes of the string in the system encoding? Hmm. To be safe, I'll pass the payload via `-querychannel`? Or encode to UTF-8 bytes: `encoding convertto utf-8 $
