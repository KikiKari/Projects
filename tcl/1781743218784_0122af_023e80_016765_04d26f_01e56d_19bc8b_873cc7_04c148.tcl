# abstraction-provenance: {"artifact_sha256": "98ad0365916bf10a8dbcf758c701e58c3c560017a66da8ce71d6d839052174d1", "source_sha256": "adf04e3950d34bfc1638295c161138ab36e1b291527d017c0cec8bd4add794d5", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7_04c148.lua — portiert nach tcl
# Quelle: lua, Projects@abstractions:lua/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7_04c148.lua
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

Hmm, I need to be careful. Let me recall: Tcl 8.1 introduced UTF-8 internally. The `source` command: "The file is read using the current system encoding"? I believe there was a TIP. TIP 19? Hmm.

Actually, I now recall clearly: In Tcl 8.5 and later, `source` defaults to reading the file as UTF-8? No wait — I think the default is the system encoding, and TIPs proposed changing it. Let me think about practical experience: Scripts with UTF-8 literals in Tcl on Windows... People often need `encoding system` issues. Hmm.

Let me check my memory of the actual man page text (Tcl 8.6 source.n):

> NAME: source — evaluate a file or resource as a Tcl script
> SYNOPSIS: source ?-encoding name? fileName
> ...
> "This command takes the contents of the given file and evaluates it as a Tcl script... If the file cannot be read... The -encoding option is used to specify the encoding of the file... **If the -encoding option is not specified, the file is assumed to be UTF-8 encoded?**"

Hmm. I actually believe the man page says: "the encoding of the file is assumed to be the system encoding" for older versions, but 8.5+... 

OK let me think about this differently. Tcl 8.5 release notes / TIP 19? TIP #19 was something else. There's a known fact: `source` in Tcl 8.5+ reads files as UTF-8 by default? Hmm, I recall the `source` man page stating: "Files read by source are assumed to be UTF-8 encoded" — no...

Let me recall the actual behavior: I'm fairly confident that in Tcl 8.6, when you `source` a file without `-encoding`, it uses the system encoding. Because on Windows, non-ASCII literals in .tcl files get mangled unless you save them in the system code page or use `-encoding utf-8` or `encoding system` tricks. Hmm, but actually... I also recall that Tcl 8.6.1+ might auto-detect BOM.

Hmm, wait. Actually I now remember more concretely: The Tcl source man page says:

> If fileName starts with a tilde... 
> ... 
> The -encoding option is used to specify the encoding to use... **If no encoding is given, the file is read using the system encoding.**

Hmm no. Let me think about `Tcl_FSEvalFileEx`: it reads the file and uses `encoding` parameter; if NULL, uses... In Tcl source code, `Tcl_FSEvalFileEx(interp, pathPtr, encodingName)` — when encodingName is NULL, it checks for a BOM? I recall Tcl 8.5 added BOM detection? Hmm.

Actually — I remember now! Tcl 8.5's `source` does check: "the file is assumed to be UTF-8, unless..." no.

OK, practical approach: To be safe regardless of platform, I can avoid relying on source-file encoding by... hmm, but the HTML content inherently contains non-ASCII characters (ö, ü, —, ✕, …). These are in the source. If Tcl mis-decodes the source, the output bytes would be wrong.

Options to be robust:
1. Rely on UTF-8 source decoding (works on typical Linux/macOS where system encoding is UTF-8; on Windows with cp1252 it would mangle).
2. Escape all non-ASCII characters in the Tcl source using `\uXXXX` escapes or UTF-8 byte escapes, so the source is pure ASCII. Then the runtime encoding doesn't matter.

Option 2 is safest for correctness. But the content is huge; replacing every non-ASCII char with `\uXXXX` inside a braced string won't work — brace-quoted strings don't process backslash escapes! So I'd need to use double quotes or handle it differently.

Alternative: keep the braced string with literal UTF-8 characters, and then... the issue is only how tclsh decodes the source file. Hmm.

Wait — actually, let me reconsider. I'm now fairly sure about Tcl 8.5+: The `source` man page states:

> source ?-encoding name? fileName
> ...
> The -encoding option is used to specify the encoding of fileName... **If the -encoding option is not specified, the file is assumed to be encoded in UTF-8?** or system?

Let me recall TIP 19: "Add a -encoding option to source"? That's TIP 19? Hmm, TIP 19 is "Add a -encoding option
