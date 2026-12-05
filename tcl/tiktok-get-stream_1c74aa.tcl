# abstraction-provenance: {"artifact_sha256": "8789f1b753fc3c40ee21c4e5b1c24253dbec080f1b0e0dc510a6601674523f8c", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "tcl"}
# tiktok-get-stream.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

overwritten. So keeps last item's data but first's position. Whatever — dedup by URL keeping first (or last) — behavior: same URLs. I'll keep first occurrence.)

Then `uniqueUrls[0]` is highest quality (after sort descending by rank) → vlcCommand `vlc "<url>"`.

JS `page.on('request')` — network request URLs containing `.flv` OR `pull-flv`. In Tcl: regexp scan of fetched content.

Also "Monitor network traffic" — I'll fetch the page and also any... hmm, the page's own resources (scripts) might contain the URLs, but the stream URLs are typically in the embedded state JSON in the HTML. I'll scan the HTML. Additionally maybe follow: if HTML doesn't yield, could fetch... let's keep it to scanning the HTML.

Now the HTTP fetch with timeout 60 s: `http::geturl $url -timeout 60000 -headers {...}`. Need `https` registered: `package require tls 1.7`? Then `http::register https 443 ::tls::socket` (Tcl 8.6: `tls::socket` or `::tls::socket`). Handle failure: if tls not available → error path (catch) → return the error JSON like the JS catch block.

But hmm, "Verwende die Mittel der Zielsprache statt einer woertlichen Abschrift. Wo eine Bibliothek fehlt, loese es mit Bordmitteln der Zielsprache." — Using `http` + `tls` is the idiomatic Tcl way. But if tls is missing at runtime, we should degrade gracefully. Option: attempt `package require tls`; if that fails, try using external `curl`? That adds complexity. I'll do: try `package require tls`; on failure, fall back to invoking... hmm. Actually, maybe better: implement fetch via `tls` if available else via `http` without tls (only http)... TikTok is https-only.

Let me decide: primary path `package require http` (core, fine). For TLS, `package require tls` — Tcllib's `tls` is extremely common with Tcl 8.6 installs (e.g., Debian `tcl-tls`, macOS tcl included? ActiveTcl includes it). I'll require it but wrap in catch, and if unavailable, fall back to spawning `curl` or `wget`? Hmm, "Bordmittel" strictly means core language means. But pragmatically, a fallback through the OS `curl` binary via `exec` maximizes robustness. Actually you know, I think the cleanest defensible approach:

```tcl
proc ensureTls {} {
    if {[catch {package require tls}]} { return 0 }
    http::register https 443 ::tls::socket
    return 1
}
```

And fetch via `http::geturl`. If tls missing → error "TLS package unavailable" → main error JSON path. Hmm, but then the script would be unusable without tls. Alternatively fallback to exec curl. Let me include a fallback: if `tls` can't be loaded, try `curl -s -L -A <ua> <url>` via exec; if curl missing too, error. That's a robust "solve with available means" approach. Wait — but http::geturl with https requires tls; without tls we can't do https. The exec-curl fallback is genuinely useful. But is it over-engineering? The rules emphasize completeness and idiomatic solutions. I think including the tls-first, curl-fallback is good engineering and stays within "Bordmittel" spirit (exec is core). Let me do that.

Hmm, wait. Let me reconsider the overall design more concretely. The JS flow in `getStreamUrl`:

1. verifyLiveStatus → if false: stderr JSON `{username, isLive:false, error:'User is not currently live.', timestamp}`; return false.
2. Launch browser, context with UA, page, request monitor collecting flvUrls.
3. goto `https://www.tiktok.com/@${username}/live` (waitUntil load, timeout 60s).
4. waits (3s, click cookie banner if present, 8s, 10s, try video play, 3s).
5. close browser.
6. If flvUrls non-empty: dedupe, sort, stdout JSON pretty with vlcCommand; return true. Else stderr JSON not-live-ish; return false.
7. On error: close browser, stderr JSON `{error:true,message,timestamp}`, return false.

Tcl port:

```tcl
#!/usr/bin/env tclsh
```

Header comment preserved in German.

```tcl
package require http
```

Also need `
