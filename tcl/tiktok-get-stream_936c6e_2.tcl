# abstraction-provenance: {"artifact_sha256": "27f4e4480289f3f6ed99454d1ed8ef1d962f395962eed1704ce9e27a06615545", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "tcl"}
# tiktok-get-stream.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

<arg>`, username would be `--json`. The JS takes argv[2] blindly. Port: `$::argv` first element similarly blindly? To preserve behavior, take `lindex $::argv 0` as username, and check `--json` in full argv. Yes, mirror exactly: username = first argv element (or "" if none) → normalize throws on empty → usage + exit 64.

2. `enforceLoadLimit('playwright_network_basic')`:
Preflight overload check → exit 75. Implement: read load average (via /proc/loadavg on Linux, `sysctl -n vm.loadavg`? or just /proc; fallback to uptime output). Define a threshold, e.g. max load 8? Unknown. I'll implement: env override `TIKTOK_MAX_LOAD`; default threshold maybe 8.0; if loadavg > threshold → stderr message + exit 75. Something plausible. Keep it simple:

```tcl
proc enforceLoadLimit {method} {
    set threshold 8.0
    if {[info exists ::env(TIKTOK_MAX_LOAD)]} { set threshold $::env(TIKTOK_MAX_LOAD) }
    if {[catch {loadAverage} load]} { return }
    if {$load > $threshold} { puts stderr "..."; exit 75 }
}
```
loadAverage via /proc/loadavg first field.

3. `forcedOffline('playwright_network_basic', username)`:
Return true when offline mode is forced (env var). E.g., `TIKTOK_FORCE_OFFLINE` set to 1, or a marker file per method/username? Implement: env `TIKTOK_FORCE_OFFLINE` truthy → 1; also check env `TIKTOK_OFFLINE`. Keep simple: any of `TIKTOK_FORCE_OFFLINE`, `TIKTOK_OFFLINE` non-empty and not "0"/"false". Return boolean.

4. `isSuccessfulStreamResponse(status, url)`:
"Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx."
```tcl
proc isSuccessfulStreamResponse {status url} {
    if {![string is integer -strict $status] || $status < 200 || $status > 299} {return 0}
    if {![regexp -nocase {^https://} $url]} {return 0}
    if {![regexp -nocase {\.flv(\?|$|/)} $url]} {return 0}
    # TikTok CDN hosts observed in the wild
    if {![regexp -nocase {^(?:[a-z0-9-]+\.)*(?:tiktok(?:cdn)?(?:-us)?|byteoversea|tiktokv)\.(?:com|us|org|net)/} $url]} {return 0}
    return 1
}
```
Hmm, that host regex: `pull-flv-f6-va01.tiktokcdn.com` — labels before `tiktokcdn.com`: matches `(?:[a-z0-9-]+\.)*` then `tiktokcdn.com`. `www.tiktok.com` matches with `tiktok.com`. Also `va.tiktokcdn-us.com` — `(?:..)*\.tiktokcdn-us\.com` — my regex: `tiktok(?:cdn)?(?:-us)?` → "tiktokcdn-us" yes: tiktok + cdn + -us. Good. `pull-rtmp...`? Only flv. Also `http pull flv` might be on `tiktokcdn.com` subdomains or `akamai`? Real observed: e.g. `https://pull-flv-f9-va01.tiktokcdn.com/webcast/...flv?...`. Also `https://va-us-aweme...`. I'll also allow `byteoversea.com` and `ibyteimg`? Keep tiktok* and byteoversea. Also maybe muscdn? Keep it reasonable — it's a reconstruction.

Also "observed" might mean a static list of known patterns; the port just needs something sensible. Also allow `http://`? No — header says HTTPS only.

5. `qualityKeyFromUrl(url)`:
```tcl
proc qualityKeyFromUrl {url} {
    if {[regexp {(\d+)p} $url -> num]} { return "${num}p" }
    ... 
}
```
Hmm Tcl regexp: `{([0-9]+)p}`. Also check `_hd` `hd_` etc. Maybe: regexp `(?i)_?origin(al)?_` → "origin"; `_hd_?` → "hd"; `_sd_?` → "sd"; `(\d+)p`
