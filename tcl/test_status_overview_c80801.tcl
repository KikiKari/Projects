# abstraction-provenance: {"artifact_sha256": "c369e2b83c707bfa840a2df23ce97cdefc9ee7005b25817ce4c396a992c04de4", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "tcl"}
# test_status_overview.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

No wait, that's me designing the worker. Let me just pick: response dict keys `ok`, `status`, `text` (body string), `body` (chunk string for streams). The worker: for text → `dict get $resp text`; for streams → `dict get $resp body` gives the chunk. But JS distinguishes text-response vs stream-response by presence of `text` vs `body` methods. In Tcl: `dict exists $resp text` vs `dict exists $resp body`. 

Hmm, but the JS mock's stream response has no `text` method, and text responses have no `body`. So the worker checks which exists. In the "exact search wins" test: `if(url.endsWith('bad.m3u8'))return denied; return {ok:true,body:{getReader...}}` — the worker fetches CDN URLs and reads first bytes. And `denied` = `{ok:false,status:403}` (no body). So worker: if `ok` and `body` exists → read chunk → check FLV prefix.

OK convention: response dict: `ok`, `status` (optional), `text` (optional, string), `body` (optional, string = first chunk). Simple, consistent, and the test can construct these easily.

But wait — the JS `text` is a function; some tests' fetchImpls return `{ok:true,text:async()=>...}` where the text content depends on mutable state (e.g., `html('one',2,[{url:'...test.flv?v='+n}])` uses current n; `profile(user)` builds from data). Eager evaluation at fetch time is equivalent since the body is computed when fetch is called and consumed right after. Fine.

Also `response = data=>({ok:true,status:200,text:async()=>JSON.stringify(data)})` → `{ok 1 status 200 text [json-encode data]}`. We need a JSON encoder in Tcl 8.6! Tcl 8.6 doesn't ship `::json` (that's tcllib). Rule 4: "Wo eine Bibliothek fehlt, loese es mit Bordmitteln der Zielsprache." So implement a small JSON dict→string encoder (and maybe parser? The worker parses JSON — the SIGI_STATE script content, the search/user responses, profile data). Wait — who parses JSON? The worker parses the HTML to extract `<script id="SIGI_STATE">` content and JSON.parse it. In the Tcl port, the worker would need a JSON parser. But the worker isn't in this file. However, the test's `html` helper builds the JSON: `JSON.stringify({LiveRoom:{liveRoomUserInfo:{user:{uniqueId:handle},liveRoom:{status,media}}}})`. So the test needs a JSON *encoder* for building fixtures. And `profile` builds JSON with nested structure. And `response` encodes arbitrary data dicts.

So the Tcl test needs a `jsonEncode` proc that converts Tcl dicts (with nested dicts, lists, strings, numbers, booleans) into JSON. Tcl 8.6 has no built-in JSON. I'll write a small encoder:

```tcl
proc jsonEncode {value} {
    # Werte: dict → Objekt, list → Array, sonst Skalar.
}
```

But ambiguity: in Tcl, a dict and a list are the same representation. `html` builds `{LiveRoom {liveRoomUserInfo {user {uniqueId $handle} liveRoom {status $status media $media}}}}}` — a dict. `media` is a list of dicts `{url ... audioOnly ...}` — a list of dicts. When encoding, a list of dicts: each element is a dict → object. But a dict with odd elements isn't a valid dict... We need a heuristic: if the value is a valid dict with even length and nonempty → object; else array? That's fragile: a list of two strings "a b" is a valid dict {a b} → would encode as object {"a":"b"} instead of ["a","b"]. Hmm.

In the fixtures, do we have plain lists of scalars? `user_list` is a list of dicts. `media` list of dicts. `handles` list of strings — but handles go through the message API, not JSON. In `response` data: `{status_code:0,user_list:[{user_info:{unique_id:'one2',room_id:'11'}},...]}` — lists of dicts. `{status_code:0,data:{status:2,id_str:'22',owner:{display_id:'one'},stream_url:{media:[{url:...}]}}}` — media list of dicts. `profile`: `{__DEFAULT_SCOPE__:{'webapp.user-detail
