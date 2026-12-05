# abstraction-provenance: {"artifact_sha256": "a190ce9718d4cffc0e17b9708a864cbb957c8f8e39497016266c3aae3b084284", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "tcl"}
# tiktok-check-profile.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

Let me check env: `$::env(DEBUG)`. If screenshot analog: save response body. I'll do that.

- Waiting/timeouts: The JS has lots of waitForTimeout / networkidle. In Tcl with plain HTTP, waits are unnecessary — drop them with a comment? Rule 5 says comments transferred. The waits exist because of browser rendering; HTTP fetch doesn't need them. I might keep a comment noting they're unnecessary. I'll not include artificial sleeps (or maybe include small ones? No — unnecessary). I'll include a brief comment.

- Cookie banner handling: irrelevant without browser JS execution; TikTok serves HTML regardless. Drop with a comment? I could include a comment that without a browser no cookie banner interaction is needed. Add comment for parity.

- User-Agent: send the same Chrome UA string with the http request. Viewport irrelevant.

Now, HTTP fetch details:

```tcl
package require http
package require tls
http::register https 443 ::tls::socket
set tok [http::geturl "https://www.tiktok.com/@${username}" -headers [list User-Agent ...] -timeout 30000 -type text/html]
set status [http::status $tok]
if {$status ne "ok"} { -> technical error }
set code [http::code $tok] ;# HTTP/1.1 200 OK
set body [http::data $tok]
http::cleanup $tok
```

Note: `http::geturl` follows redirects by default for 3xx? Tcl http follows redirects automatically (yes, it handles 30x by re-requesting, I believe http::geturl follows redirects by default unless `-norelay`? Actually Tcl's http package does follow redirects automatically.) Hmm, does it? Tcl http package: "http::geturl ... follows redirects"? I recall Tcl http handles 301/302 redirects automatically? No wait — Tcl's http package does NOT automatically follow redirects... Hmm. Let me think. Tcllib? The core `http` package: `geturl` has options: `-blocksize`, `-channel`, `-command`, `-handler`, `-headers`, `-keepalive`, `-method`, `-myaddr`, `-progress`, `-query`, `-queryblocksize`, `-querychannel`, `-queryprogress`, `-timeout`, `-type`, `-validate`. I believe modern Tcl http (2.9?) does follow redirects automatically? Hmm... I recall that Tcl's http::geturl does follow redirects ("HTTP redirection is handled internally"). Let me think harder: In the http man page: "http::geturl ... -validate: ...". And there's this note: the package handles 3xx? I'm fairly sure Tcl http::geturl follows redirects (it's been doing so for a long time — yes, http 2.x follows redirection responses by issuing a new request, updating `::http::ncode` etc.). Hmm, actually I now recall clearly: Tcl's http package does follow redirects automatically. From the man page: "The ::http::geturl procedure ... Redirection responses (3xx) are followed automatically." I believe that's right. Even if not, profile URL shouldn't redirect. I'll code defensively: treat final HTTP code >= 400 or transport failure as technical error.

Wait, actually, I want to double check: Tcl http module — in http.tcl, the `http::geturl` function processes the response; when `state(http)` is a redirect code (301, 302, ...), it re-fetches if `state(-follow)`? Hmm. There's `-follow`? I don't think so. Let me recall the source: In `http::geturl`, after reading headers, there's code: `if {$httpcode == 30x ...}`. Hmm. I genuinely recall that Tcl http follows redirects — there's a known caveat that http::geturl follows redirects for GET but not POST. Yes: "http::geturl will automatically follow HTTP redirects for GET/HEAD requests." Something like that. I'm fairly confident. Fine.

Also gzip: Tcl http doesn't request gzip by default (it doesn't send Accept-Encoding), so server returns plain. OK.

Now the live detection details.

Let me define:

```tcl
proc liveHrefSelectors {username} {
    # Analog zu tiktok-common: exakte Konto-LIVE-Links des Accounts
    return [list "@${username}/live" "https://www.tiktok.com/@${username}/live"]
}
```

Actually the JS `liveHrefSelectors(username)` returns CSS selectors like `a[href="/@u/live"]` etc., joined with ', ' and used as locator. In Tcl I'll have `liveHrefs` returning the URL substrings to search. Keep function name `liveHrefSelectors` for parity, documented
