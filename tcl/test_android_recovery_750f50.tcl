# abstraction-provenance: {"artifact_sha256": "159e90434129c359e1886dc2acbd6e7fb38758fb61dd0295401d14f742f5a2a5", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "tcl"}
# test_android_recovery.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

can access variables via `upvar` or via storing state in a dict passed around.

Let me think about the ergonomics of the test bodies:

Test 1:
```tcl
test "player recovery waits configured interval once and never touches navigation" {
    set s [setup]
    [$s api] command set-auto-reconnect {enabled true delaySeconds 3}
    ...
}
```

Hmm. Let me design `setup` to return a dict with command references:

Actually, the most idiomatic Tcl: `setup` returns an ensemble-like command. E.g., `set s [setup]` then `$s api`, `$s tick 2999`, `$s plays`, `$s dispatch {...}`, `$s timers size`, `$s video set currentTime 2`, `$s events`, `$s root`... 

Hmm, that's a lot of subcommands. Alternatively return a dict and write the tests with helper procs:

```tcl
set s [setup]
s_api $s command set-auto-reconnect {enabled true delaySeconds 3}
s_api $s recover stalled
assert equal [s_timers_size $s] 1
s_tick $s 2999
assert equal [s_plays $s] 0
```

Hmm. Or use a namespace-based object:

```tcl
set s [setup]          ;# returns name of a command (ensemble)
$s api command set-auto-reconnect {enabled true delaySeconds 3}
$s api recover stalled
$s tick 2999
puts [$s plays]
```

I think a command ensemble is cleanest. Let me define `setup` to create a namespace `::recovery::S<n>` with procs, and return a proc path... Actually simplest: return the fully-qualified name of a proc created via `proc` with a unique name, whose body dispatches subcommands. Or use `namespace ensemble`.

Hmm, let me simplify: I'll implement setup as a proc that creates a unique namespace, defines the mock state and procs inside it, sources the recovery script into a slave interpreter... 

Wait — slave interp vs namespace. Let me decide.

**Slave interp approach**: `vm.runInNewContext` → `interp create`. The recovery script runs in the slave. Mock commands are aliases to master procs. The api (`TLC_MOBILE_RECOVERY`) is defined in the slave by the sourced script. Test calls `$slave eval [list TLC_MOBILE_RECOVERY command set-auto-reconnect {...}]`.

**Namespace approach**: source the recovery script into a fresh namespace; mock commands defined in that namespace; api procs in that namespace.

The slave interp is closer to vm semantics (isolation, fresh globals). But aliases add complexity. The namespace approach is simpler and fully Tcl-idiomatic. But `vm.runInNewContext(code, root)` — the root object provides globals. With namespaces, "globals" of the script become variables/procs in that namespace — fine.

However! There's a catch with the namespace approach: the recovery script (ported) would itself be written for some environment. Since we're inventing the contract anyway, either works. But the slave interp better mirrors "new context" and prevents the recovery script from clobbering test state. Also `interp alias` is a standard Tcl pattern for this.

Hmm, actually, let me reconsider using a slave interp with aliases — it's really not that complex, and it's the faithful equivalent. Let me sketch:

```tcl
proc setup {{ios 0}} {
    set slave [interp create -safe]   ;# hmm, -safe? vm contexts are not safe... use plain create
    ...
}
```

Actually `interp create` (unsafe) is fine and simpler (aliases work either way).

State in master: I'll store per-setup state in a namespace `::mockstate` keyed by slave name, or in global arrays. Let me use a namespace per setup for state, plus the slave interp for execution.

Hmm, wait. Actually — do I even need a slave interp? Let me think about what the recovery script needs:

- Register listeners: `addEventListener message $handler`
- Schedule: `setTimeout`, `clearTimeout`, `setInterval`, `clearInterval`
- Time: `dateNow` (Date.now)
- UUID: `cryptoRandomUUID`
- Video: `documentQuerySelectorAll video` → list of video handles; `videoPlay $video`; `videoGet $video currentTime` etc.
- Location: `locationGet pathname` / `locationGet origin`
- Bridge: `tlcBridgePostMessage $dict` (Android) or `webkitMessageHandlersTlcBridgePostMessage` (iOS)
- `postMessage` on root: `postMessage $dict`
- `top` self-reference: `isTop` or `top
