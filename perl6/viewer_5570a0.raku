#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "0809a37d775efbed25e125fa5a8052ceea407592fae9c08333c6fc5f4ae1674f", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "perl6"}
# viewer_5570a0.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "css"}
# viewer.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:public/viewer.html
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

sub MAIN(Str :$out = 'viewer_5570a0.css') {
    my @rules;

    # :root
    @rules.push: q:to/CSS/;
:root{
  --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
  --tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;
  color-scheme: dark;
}
CSS

    # media query light
    @rules.push: q:to/CSS/;
@media (prefers-color-scheme: light){
  :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }
}
CSS

    # * { box-sizing:border-box }
    @rules.push: '*{box-sizing:border-box}';

    # body
    @rules.push: q:to/CSS/;
body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
CSS

    # .wrap
    @rules.push: '.wrap{max-width:1180px;margin:0 auto;padding:16px}';

    # header
    @rules.push: 'header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:12px}';

    # h1
    @rules.push: 'h1{font-size:17px;margin:0;font-weight:650}';

    # .badge
    @rules.push: q:to/CSS/;
.badge{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;font-weight:700;
       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}
.badge.live{background:var(--tt);color:#fff}
.badge .dot{width:6px;height:6px;border-radius:50%;background:currentColor}
.badge.live .dot{animation:pulse 1.6s infinite}
@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}
CSS

    # input, select, button
    @rules.push: q:to/CSS/;
input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);
                    background:var(--card);color:var(--text);padding:9px 12px}
input{min-width:220px}
button{cursor:pointer;font-weight:600}
button.primary{background:var(--tt);border-color:var(--tt);color:#fff}
CSS

    # .row
    @rules.push: '.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:10px}';

    # .grid
    @rules.push: '.grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(280px,1fr);gap:14px}';

    # media query for grid
    @rules.push: '@media (max-width:900px){ .grid{grid-template-columns:1fr} }';

    # .card
    @rules.push: '.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}';

    # .player
    @rules.push: q:to/CSS/;
.player{position:relative;width:100%;aspect-ratio:9/16;max-height:80vh;background:#000;
        border-radius:12px;overflow:hidden;border:1px solid var(--line)}
.player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}
.ph{position:absolute;inset:0;display:flex;flex-direction:column;gap:10px;
    align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:26px}
CSS

    # h2
    @rules.push: q:to/CSS/;
h2{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);
   margin:0 0 8px;font-weight:650}
CSS

    # .meta
    @rules.push: '.meta{color:var(--muted);font-size:13px}';

    # .strong
    @rules.push: '.strong{color:var(--text);font-weight:600}';

    # .stream
    @rules.push: q:to/CSS/;
.stream{display:flex;gap:10px;padding:6px 0;border-bottom:1px solid var(--line);font-size:13px}
.stream:last-child{border-bottom:0}
.stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}
.stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.stream.now{color:var(--tt);font-weight:650}
CSS

    # .hint
    @rules.push: '.hint{font-size:12.5px;color:var(--muted);line-height:1.45;margin-top:10px}';

    # a
    @rules.push: 'a{color:var(--tt)} a:hover{text-decoration:underline}';

    # code
    @rules.push: q:to/CSS/;
code{background:rgba(127,127,127,.15);padding:1px 5px;border-radius:4px;font-size:12.5px;
     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
CSS

    my $css = @rules.join("\n") ~ "\n";

    spurt($out, $css);
}
