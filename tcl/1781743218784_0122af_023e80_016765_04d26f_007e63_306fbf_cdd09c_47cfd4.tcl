# abstraction-provenance: {"artifact_sha256": "1ccc08597ab4ed3a5d27e9fff343d271aebb5607b68c70b777aeb70ef8e78b91", "source_sha256": "47cfd44a85ac39f400c522bae0ace1dfd2e70a7f54d3a172e80f826293bd850e", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_cdd09c.pl — portiert nach tcl
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_cdd09c.pl
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

stderr with script name and exit 1.

Script name: Perl `$0`; Tcl `$argv0`. The Perl code takes the last path component if `$0` contains a slash. Tcl equivalent:

```tcl
set script_name $argv0
if {[string first / $argv0] >= 0} {
    set script_name [lindex [file split $argv0] end]
}
```

Actually `file split` splits on platform separators; or `split $argv0 /` then `lindex ... end`. Perl splits on `/` explicitly. Use `split $argv0 "/"` and `lindex [split $argv0 "/"] end`. Note: `split` with empty string result... `split "/foo/bar" "/"` → `{} foo bar`, lindex end → `bar`. Good. Edge: trailing slash → `split "/foo/bar/" "/"` → `{} foo bar {}` → end is `{}` (empty). Perl `split('/', '/foo/bar/')` → `('', 'foo', 'bar')` — Perl split drops trailing empty fields. So `(split('/', '/foo/bar/'))[-1]` → `bar`. Tcl would give empty. Minor edge case, unlikely to matter (a script path ending in `/` is pathological). Could use `file tail` instead which handles it: `file tail "/foo/bar/"` → `bar`. `file tail` is the idiomatic Tcl equivalent of basename. I'll use: if contains `/`, `file tail $argv0` else `$argv0`. Actually `file tail` on Windows handles backslashes too; but we check for `/` presence like Perl. Fine.

Usage message: `Aufruf: $script_name <Ausgabedatei>` — note `<` `>` chars are literal, fine in Tcl.

Now the big heredoc. In Tcl, braced string. Let me also double check: does the content contain a line that is exactly `}` somewhere? That doesn't matter for braced strings — only brace balance matters.

Also need to make sure there are no unbalanced braces. I did a thorough scan above. But let me re-scan the JS template literal in renderEditor more carefully, especially this part:

```
    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
      <div class="row" style="margin-top:6px"><input class="nf" data-np="${esc(name)}" placeholder="${tr("newField")}" style="max-width:180px"><input class="nv" data-np="${esc(name)}" placeholder="${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="${esc(name)}">${tr("addField")}</button></div>`;
```

Braces: `${esc(name)}` ×3 (in h3), `${rows}`, `${esc(name)}` (nf), `${tr("newField")}`, `${esc(name)}` (nv), `${tr("newValue")}`, `${esc(name)}` (addf), `${tr("addField")}`. All pairs. Good.

And the `Object.keys(P[name]).forEach(k=>{ rows+=`...`; });` line: braces `=>{` open, template pairs, `});` close. Good.

Also the earlier line: 
```
root.querySelectorAll("input[data-k]").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });
```
Braces: `()=>{` +1, `}` -1. Good.

And `const [p,k]=b.dataset.del.split("|");` — brackets only. Good.

One more: `const P=VAULT.providers||{};` — `{}` pair. `if(!VAULT.providers)VAULT.providers={};` pair. Good.

CSS `--shadow:0 1px 2px rgba(20,20,40,.04),...` — parens fine.

`background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);` — `%` fine inside braces.

`linear-gradient(135deg,var(--accent),var(--accent2))` fine.

OK. Now also the JSON meta block:
```
{
  "name": "Secret Vault Public",
  "schemaVersion": 1,
  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-se
