# abstraction-provenance: {"artifact_sha256": "0e9e6e277dfde150538037545bc5513ba3364232a3a9e0bef6197a460809cfd9", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "tcl"}
# update_readme_stats.py — portiert nach tcl
# Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

.9 in Tcl 8.7 added `-redirect`. For 8.6, no automatic redirect following.

Does it matter? The API endpoint `https://clawhub.ai/api/v1/skills/{slug}` — a fictional API. Python urllib follows redirects. For faithfulness, I could implement redirect following manually: if ncode is 301/302/303/307/308, get `Location` header and re-request, up to some limit. That's doable with `::http::meta $token` to get headers.

Hmm, but is it necessary? The script is for a specific API that presumably returns 200 directly. Adding redirect handling adds complexity but improves faithfulness. Let me add a simple redirect loop (max 5 hops) — it's not too much code and makes the port more robust/faithful.

Actually, let me keep it reasonably simple but correct: a loop that follows redirects up to 5 times.

Wait, also `https` — Tcl's http package handles https via `tls` package (`package require tls` and `::http::register https ::tls::socket 443`? Actually in newer tls versions, `http` automatically loads tls? In Tcl 8.6 + tcllib's `tls`... The standard way:

```tcl
package require http
package require tls
::http::register https ::tls::socket 443
```

Hmm, `::http::register` — actually the command is `::http::register`? Let me recall: `::http::register proto port command`. Yes: `::http::register https 443 ::tls::socket`. In Tcl 8.6's http package, the command is `::http::register`. Yes.

But `tls` is not part of core Tcl. Hmm. Rule 4: "Wo eine Bibliothek fehlt, loese es mit Bordmitteln der Zielsprache." — where a library is missing, solve with the language's own means. But TLS from scratch in pure Tcl is absurd. The pragmatic approach: try to `package require tls` and register; if unavailable, error out with a clear message. Actually, in many Tcl installations (e.g., ActiveTcl, Debian tcl8.6 + tcl-tls), tls is available. Also, since Tcl 8.6.x, hmm.

Actually, there's another consideration: newer versions of the `http` package (2.9.x, bundled with Tcl 8.7, and also http 2.8.13+? no...) can auto-load tls. Hmm. Let me just do:

```tcl
package require http
if {![catch {package require tls}]} {
    ::http::register https 443 ::tls::socket
}
```

Wait, but if tls isn't available, https requests will fail with "unsupported protocol". The Python script requires https to work. I'll attempt to load tls and register; if it fails, the fetch will produce an error which is caught per-skill and counted — matching Python's behavior when network fails (error counted, script continues). Actually if TLS is entirely missing, all fetches fail, stats empty → "No data fetched — aborting." exit 1. That mirrors Python failing on network errors. Acceptable.

Hmm, but maybe I should try harder: `package require tls` might work. Also `http` version 2.9 in 8.7 handles it. For 8.6 target, I'll do the register approach. Also note: some tls versions need `tls::init -ssl3 false`... no, keep simple.

Actually, wait. Let me reconsider. In Tcl 8.6, `package require http` gives http 2.8.x. `::http::register` exists? Let me verify: The http man page lists `::http::register proto port command` — yes, it exists in 8.6 (it's how tls is hooked in). Good.

Now, the main flow:

```python
def main():
    stats = {}
    errors = 0
    for name, slug in SKILLS:
        try:
            data = fetch_skill(slug)
            s = parse_skill(data)
            stats[slug] = s
            print(f"  OK  {slug}: {s['downloads']} downloads, {s['version']}, {s['security']}")
        except Exception as exc:
            print(f"  ERR {slug}: {exc}", file=sys.stderr)
            errors += 1
```

Tcl:

```tcl
proc main {} {
    set stats [dict create]
    set errors 0
    foreach {name slug} $::SKILLS {
        if {[catch {fetch_skill $slug} data]} {
            puts
