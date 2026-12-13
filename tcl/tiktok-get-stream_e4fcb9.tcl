# abstraction-provenance: {"artifact_sha256": "4e20bc1e8d69e6b7c1ca29d8c546c217b732cd79ac078055223396d6aa025e17", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "tcl"}
# tiktok-get-stream.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

Tcl 8.6: `dict get` errors if missing. I'll write a helper:

   ```tcl
   proc getdef {d key default} {
       if {[catch {dict get $d $key} v]} { return $default }
       return $v
   }
   ```

   Or use `dict exists`. I'll write helper `dictGet`.

   ```tcl
   proc classifyFinalFailure {results} {
       # Gemeinsamen Fehlerstatus über alle Methoden bestimmen
       set status technical_error
       foreach r $results {
           set s [getdef $r status technical_error]
           switch -- $s {
               dependency_missing { 
                   if {$status ne "dependency_missing"} { set status dependency_missing }
               }
               offline {
                   if {$status eq "technical_error"} { set status offline }
               }
               restricted { return restricted }
               overloaded { return overloaded }
               quality_unavailable {
                   if {$status eq "technical_error"} { set status quality_unavailable }
               }
           }
       }
       return $status
   }
   ```

   Hmm, priority: restricted > overloaded (but main already handles those early), dependency_missing > offline > quality_unavailable > technical_error. Let me define priority list and pick highest priority present:

   ```tcl
   proc classifyFinalFailure {results} {
       set priorities {restricted overloaded dependency_missing offline quality_unavailable technical_error}
       foreach p $priorities {
           foreach r $results {
               if {[getdef $r status ""] eq $p} { return $p }
           }
       }
       return technical_error
   }
   ```

   Cleaner.

   ```tcl
   proc normalizeExtractorResult {value method username} {
       # Schema-Normalisierung: Erfolg nur mit erlaubter HTTPS-TikTok-CDN-FLV-URL
       set success [getdef $value success 0]
       set url [getdef $value url ""]
       if {$success && [isSuccessfulStreamResponse 200 $url]} {
           set quality [getdef $value quality ""]
           if {$quality eq ""} { set quality [qualityKeyFromUrl $url] }
           return [dict create success 1 status live method $method username $username \
                       url $url quality $quality timestamp [nowIso]]
       }
       set status [getdef $value status technical_error]
       set message [getdef $value message ""]
       if {$message eq ""} { set message [getdef $value error ""] }
       if {$message eq ""} { set message [getdef $value reason ""] }
       if {$message eq ""} { set message "extraction failed" }
       return [dict create success 0 status $status method $method username $username message $message timestamp [nowIso]]
   }
   ```

   Hmm wait, in the JS, normalizeExtractorResult is called with the parsed JSON from fallback scripts. The fallback scripts output JSON like {success, status, method, username, url, message}. The normalizer validates. OK.

   But careful: in JS, `normalizeExtractorResult(value, method, username)` — value could have `success: true` and url. My implementation is a reasonable equivalent.

3. JSON parsing in Tcl 8.6: no core JSON. I need to parse fallback output JSON. Options: use `regexp` to extract fields, or write a small JSON parser. Since fallback outputs are simple flat objects (or maybe nested?), a minimal JSON parser handling objects/arrays/strings/numbers/bools/null is doable in ~60 lines. Let me write a small recursive-descent JSON parser producing Tcl dicts (nested as dicts, arrays as lists).

   Actually, tcllib has `json` package but may not be installed. "Bordmittel" — I'll hand-roll. Let me write:

   ```tcl
   proc jsonParse {s} {
       set s [string trim $s]
       set pos 0
       return [jsonValue $s pos]
   }
   ```

   With helper procs. Let me write a compact parser:

   ```tcl
   namespace eval json {}

   proc json::skipWs {s varName} {
       upvar 1 $varName pos
       while {$pos < [string length $s] && [string is space -strict [string index $s $pos]]} {
           incr pos
       }
   }

   proc json::parseValue {s varName} {
       upvar 1 $varName pos
       skipWs $s pos
       set c [string index $s $pos]
       switch -- $c {
           "{" { return [parseObject $s pos] }
           "\[" { return [parseArray $s pos]
