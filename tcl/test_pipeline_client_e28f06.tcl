# abstraction-provenance: {"artifact_sha256": "8e70356d8df099355f0c856a1ba0ffba875f626a523574cb2a6c6e2b33951af7", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "tcl"}
# test_pipeline_client.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

or something... In tcltest.tcl:

```tcl
    if {[catch {uplevel 1 $body} result]} ...
```

Hmm. I think it does run in caller's level. But to be safe, I'll structure the test body to only call procs and use fully-qualified variable names where needed. Actually, simplest: make the whole test scenario a proc `run_test` that returns nothing, and:

```tcl
tcltest::test one_key_two_tabs ... -body { run_test } -result {}
```

Hmm wait, but then assertion failures inside run_test raise errors → tcltest records failure. Good.

Alternatively, skip tcltest and write:

```tcl
if {[catch {run_scenario} err]} { puts stderr ...; exit 1 }
puts "ALL TESTS PASSED"; exit 0
```

Hmm. Let me decide: I'll use tcltest. It's the idiomatic choice, it's in core. And at the end, after `tcltest::cleanupTests`, check failures and exit non-zero if any:

Actually, hmm, tcltest's cleanupTests prints "ALL TESTS PASSED" or failure summary. For exit code: I can do:

```tcl
tcltest::cleanupTests
if {$::tcltest::numTests(Failed) > 0} { exit 1 }
exit 0
```

Is `numTests` accessible? In tcltest namespace, there's `::tcltest::numTests` array with keys Total, Passed, Skipped, Failed? I recall `tcltest::numTests(Total)` etc. Yes, tcltest maintains `numTests` array: Total, Passed, Skipped, Failed... Hmm, I think it's `::tcltest::numTests(Total)`, `::tcltest::numTests(Passed)`, `::tcltest::numTests(Skipped)`, `::tcltest::numTests(Failed)`. I'm fairly confident these exist (used by test counters). Hmm, but relying on internals is fragile.

Alternative: track failures myself. Since I define assert procs that throw, I can have tcltest catch them. Then for exit code, I can count via my own mechanism... 

You know what, let me simplify: write my own tiny test framework mimicking node:test's essentials. It's ~15 lines, fully deterministic, no dependency on tcltest internals:

```tcl
proc test {title body} {
    set code [catch {uplevel 1 $body} err opts]
    if {$code == 0} {
        puts "ok - $title"
    } else {
        puts "not ok - $title"
        puts stderr $opts(-errorinfo)
        exit 1
    }
}
```

Hmm, but "Verwende die Mittel der Zielsprache" — tcltest is a core package (requires tcltest → part of Tcl distribution, though technically it's in the `tcl` package set, always shipped with tclsh). Using tcltest is more idiomatic. But the custom harness gives exact control.

Decision: Use `package require tcltest` and `tcltest::test`. It's the standard. For exit code, I'll check `tcltest::numTests` — hmm. Actually, you know what? Let me look at this from a different angle: what would a careful human port look like? They'd probably use tcltest:

```tcl
#!/usr/bin/env tclsh
package require tcltest 2
namespace import tcltest::*

test one-key-two-tabs {one key, two tabs, reload and delayed old-document events stay separate} -body {
    ...
} -result {}

cleanupTests
```

And that's it. The exit code question: tcltest's cleanupTests — I'm now trying hard to remember whether it exits non-zero on failure. Searching memory of tcltest.tcl (Tcl 8.6):

```tcl
proc tcltest::cleanupTests {} {
    variable numTests
    ...
    if {[array exists numTests]} { ... }
    ...
}
```

I recall at the end of cleanupTests:

```tcl
    if {[info exists ::tcltest::testSingleFile]} ...
```

Hmm. I also recall that tcltest does NOT call exit; the .test file is expected to be run by tclsh and the harness (e.g., Tcl's own `make test`) parses output. So exit code is 0 even on failure. Hmm, that's bad for CI-like usage.

Wait, actually — I now recall that in newer tcltest (Tcl 8
