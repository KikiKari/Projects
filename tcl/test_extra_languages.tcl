# abstraction-provenance: {"artifact_sha256": "52d91dd952ec348389e1564570e16f853b08240bce95246ea781ca6da6669302", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "tcl"}
# test_extra_languages.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

Hmm, I recall tcltest's test proc runs scripts with `uplevel 1`. Since our loop is at file top level (global scope), variables are global, so `uplevel 1` still resolves `$valid` as global. Even if tcltest used `uplevel #0`, globals are visible. Safe.

However — if the file is `package require`'d/sourced inside a proc... not our case; tclsh runs script at global level. Fine.

One more consideration: `test` name constraints — tcltest test names must match `[a-zA-Z0-9_.-]+`? Names like `valid_and_invalid_parser_results-java` contain `-` which is allowed I think. Python test method `test_valid_and_invalid_parser_results` with subTest language. Tcl name: `test_valid_and_invalid_parser_results-$lang`. Underscores allowed? tcltest test names: they're arbitrary strings basically; `tcltest::match` uses glob patterns. Fine.

Test 2: `test_css_target_requires_html_with_style`:

```tcl
test css_target_requires_html_with_style {...} -body {
    assertIn css [zielsprachen_fuer html {<style>a {color:red}</style>}]
    ...
}
```

Careful with the HTML strings in Tcl: `<style>a {color:red}</style>` — braces inside braces unbalanced! `a {color:red}` — a single `{` then `}`? `a {color:red}` has balanced `{...}`? "{color:red}" — yes balanced pair. Wait: `a {color:red}` = open brace before "color" and closing after "red" — balanced. And `</style>` fine. But the whole string inside `-body {...}`: tcltest -body script contains this string; if I brace-quote it inside the body script: `[zielsprachen_fuer html {<style>a {color:red}</style>}]` — inner braces balanced → OK. `<div>without style</div>` — no braces. Good. `print(1)` — fine.

Test 3: `test_missing_validator_is_not_accepted`:

```tcl
test missing_validator_is_not_accepted {...} -body {
    withUnavailableValidator {
        assertFalse [lindex [erzeugnis_pruefen [lindex $CASES(java) 0] java] 0] ...
    }
}
```

Hmm, `withUnavailableValidator` as a proc that renames `::ABSTRACTIONS_MANAGER::subprocess::run`, installs failing stub, `uplevel 1` the script, restores, returns result.

Edge: if `::ABSTRACTIONS_MANAGER::subprocess::run` doesn't exist (manager uses a different name), rename errors → test errors → reported as failing test. Since we define the ecosystem, it's consistent — the ported manager should have this command (structural analog). I'll add a comment noting the analog.

Hmm, wait. Let me reconsider whether the manager Tcl port would define `::ABSTRACTIONS_MANAGER::subprocess::run`. The Python manager does `import subprocess` then `subprocess.run(...)`. A direct Tcl port would likely use `exec` directly or define a helper. Given the test needs `patch.object(manager.subprocess,'run',...)`, the ported test needs something to patch. As the porter, I have freedom in how the *test* achieves the same behavior, but the test must interact with the *manager*, whose Tcl form is not shown. The pragmatic assumption: the manager (ported in a sibling task) exposes `::ABSTRACTIONS_MANAGER::subprocess::run` as its subprocess entry point (a direct structural translation). I'll go with that and comment it.

Alternative: make the patch helper flexible — try a list of candidate command names: `::ABSTRACTIONS_MANAGER::subprocess::run`, `::ABSTRACTIONS_MANAGER::subprocess_run`, `::ABSTRACTIONS_MANAGER::run_validator`. That's hacky. Or even more robust: rename Tcl's `exec`? No — global side effects, and the manager may not use `exec`.

Hmm, hold on. Maybe reconsider: Since `tcltest` runs tests in the same interpreter, and the manager is presumably a Tcl package in the same interpreter, patching a namespaced proc via rename is the standard Tcl mocking technique ("poor man's mock" — rename + redefinition). This is the idiomatic Tcl equivalent of `unittest.mock.patch`. Good.

Let me also handle: `patch.object(..., side_effect=OSError('validator unavailable'))` — the stub raises an OSError whenever called. Tcl: `proc` that does `error "validator unavailable"` (maybe with an error code to be tidy: `error "validator unavailable" {}
