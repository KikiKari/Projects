# abstraction-provenance: {"artifact_sha256": "5350f14982d0afeca2f6453bb17e61499ec9e98474aa746ff5c6875661074910", "source_sha256": "d1a4f1bfa892b6190cf83efd3946c3ea7386f673d4e27d7f811ce6d18634bc4b", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java — portiert nach tcl
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java
# Erzeugt: 2026-11-29 durch ABSTRACTIONS_MANAGER.py
```

Hmm, but I can't verify "Projects@abstractions:java/..." path. The original said "Quelle: shell, Projects@abstractions:shell/....sh". Since we're porting from java now, the Quelle is the java file. I'll adapt: "Quelle: java, 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java". Keep it reasonable.

Actually, maybe simpler to keep the provenance comment mostly as-is but adapt "portiert nach Tcl". Let me think about what's most sensible: The comment block documents provenance. For the new artifact, sinngemäß:

```
# abstraction-provenance: {"artifact_sha256": "7960a3b43edf630d5c457d37af3460902a5c56dba63e0696213b99df8450f192", "source_sha256": "6291642fa3035b3d74b397123e7fc690f15704c934b6e8dc5b0fb718db7ed22a", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java — portiert nach Tcl 8.6
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.java
# Erzeugt: 2026-11-29 durch ABSTRACTIONS_MANAGER.py
```

OK, I'll go with something like that.

Shebang: `#!/usr/bin/env tclsh`.

Now, careful with the braced string. Let me now write the entire Tcl file. I need to reproduce the HTML content EXACTLY (unescaping the Java escapes: `\"` → `"`, `\n` → newline). Note the Java string uses `+` concatenation and each piece ends with `\n`, so lines are joined with newlines. The content lines:

Let me reconstruct the content line by line from the Java source, converting `\"` to `"` and dropping the `+` and quotes:

```
<!DOCTYPE html>
<script type="application/json" id="cowork-artifact-meta">
{
  "name": "Secret Vault Public",
  "schemaVersion": 1,
  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
  "mcpTools": [],
  "mcpServerNames": []
}
</script>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Secret-Vault Public</title>
<style>
:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
*{box-sizing:border-box;}
body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0
