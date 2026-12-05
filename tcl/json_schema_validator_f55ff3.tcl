# abstraction-provenance: {"artifact_sha256": "5cf5713a091e6001b32ef230a11819e2be42cf6d4ff25a870be7ac3c1b915738", "source_sha256": "f55ff3c9a1d0fb13ff0d5dd08f91e1c1a304c7d83f3d1bb93f165f2437d276b9", "target_language": "tcl"}
# json_schema_validator.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_schema_validator.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_schema_validator.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

...

Let me just think about how to be most correct. Since we control the parser, I can preserve string-ness losslessly IF I ensure that JSON string values never alias the canonical literals. But that breaks round-tripping.

Alternative: Dual representation. `parse_json` returns natural form. Additionally, I could validate directly against the raw JSON? No — validate_with_jsonschema takes parsed data.

Another approach: use Tcl's ability to represent JSON values distinctly by wrapping strings? E.g., tcllib's `json2dict` also can't. Some Tcl JSON libs (e.g., rl_json) use paths. 

OK here's a cleaner idea: Since Tcl 8.6, I can attach type info via... no.

Pragmatic decision: Accept tcllib-style ambiguity, but reduce it: 
- Represent booleans as `true`/`false` and null as `null`, numbers as canonical numbers.
- Type inference: value exactly "true"/"false" → boolean; "null" → null; numeric-looking → number; else → string.
- For `type: string` check: value must be a string per inference... a JSON string "true" would fail. To mitigate: when parsing, I could convert quoted "true"/"false"/"null" strings to something unambiguous? No, that changes data.

Hmm, hold on — what about validating the ORIGINAL JSON text alongside? Like, validator works on parsed data; but our parse_json could return a structure where each scalar node knows its JSON type. What if parse_json returns natural values, but I keep a side-table? Complex.

Alternative clean solution: use tagged pairs ONLY inside validation, i.e., the validator receives data and schema, and re-derives types — accept the standard tcllib ambiguity. Honestly, for this port, the ambiguity is an accepted trade-off of pure-Tcl JSON handling. Many real-world validators in Tcl would do this. The Python original used a full jsonschema lib; rule 4 says use the target language's means — tcllib json has this ambiguity, so it's "idiomatic". I'll go with natural representation and document the inference rules.

Wait, wait. Actually there's a neat trick: I can make parse_json return values where JSON strings that would be ambiguous get preserved as-is, and my type inference prefers string when the value could be interpreted multiple ways? No — then `"type": "boolean"` with data `true` (unquoted) fails.

Hmm, actually let me reconsider tagged representation more seriously, because correctness of type validation is the CORE of a schema validator. Getting `type` wrong on strings like "true" is a real bug but an edge case; getting it wrong on... hmm. Which is worse?

You know what, there IS a way to disambiguate losslessly in Tcl: use lists for everything except plain scalars... no.

OK here's another thought: represent JSON strings as-is, booleans as `true`/`false`, null as `null`. For type inference, a JSON string can contain ANY text, including "true". Collision only for strings exactly "true", "false", "null", or numeric-looking like "42". A JSON string "42" with schema type "string" would be inferred as number → validation error incorrectly; with schema type "number", "42" quoted would incorrectly PASS. Edge cases.

Alternatively: tagged values: `{\$type\$ value}` like `{string 42}`, `{bool true}`, `{number 3.14}`, `{null {}}`, objects `{object {key ... }}`, arrays `{array {...}}`. This is unambiguous and robust. The downside: data returned by validate_and_convert is tagged, unlike Python which returns plain data. Rule 3: preserve inputs/outputs... Python returns parsed data (dict). Tagged Tcl values are the Tcl-idiomatic way to preserve typing. Hmm.

But also validate_with_jsonschema(data, schema) — callers may pass programmatically-built data (natural Tcl dicts/lists) OR parse_json output (tagged). The validator should handle both: if value is a 2-element list whose first element is a known type tag → tagged; else infer. That's doable! `inferType` handles both.

Hmm, but tagged strings collide with JSON arrays of 2 elements... e.g., JSON array `[1, 2]` tagged → `{array {1 2}}`. Natural list `{1 2}` (from JSON array [1,2]) → infer: first element "1" is not a type tag → treat as array. But JSON string "string foo"? Quoted string "number 42" → natural representation is the string "number 42" which is... `llength` = 2, first elem "number" is a type tag → misinterpreted as tagged
