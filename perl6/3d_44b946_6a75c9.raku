#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "66d4a861805c8c5db9b934e4a92985e54fc58db8edaecb1bf9dcbace3fa27303", "source_sha256": "6a75c99c60db4154a2a0f765da8126d4f34bba61eb74e6beb379994d505544fd", "target_language": "perl6"}
# 3d_44b946.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_44b946.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#| CSS generator for 3D visualization styles
sub MAIN($output-file! where *.ends-with('.css')) {
    my $css = generate-css();
    spurt($output-file, $css);
}

sub generate-css() {
    my @rules;

    # Root variables
    @rules.push(':root{
  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;
  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;
  color-scheme: light;
}');

    # Dark mode media query
    @rules.push('@media (prefers-color-scheme: dark){
  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
         color-scheme: dark; }
}');

    # Universal selector
    @rules.push('*{box-sizing:border-box}');

    # Body styles
    @rules.push('body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}');

    # Wrapper
    @rules.push('.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}');

    # Technical heading
    @rules.push('.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
         color:var(--ac);margin:0 0 10px}');

    # Main heading
    @rules.push('h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}');

    # Lede text
    @rules.push('.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}');

    # Grid layout
    @rules.push('.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}');

    # Responsive grid
    @rules.push('@media (max-width:880px){ .raster{grid-template-columns:1fr} }');

    # Stage container
    @rules.push('.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
        min-height:520px;aspect-ratio:16/11}');

    # Canvas
    @rules.push('.buehne canvas{display:block;width:100%;height:100%}');

    # Button container
    @rules.push('.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}');

    # Buttons
    @rules.push('button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}');

    # Hover state
    @rules.push('button:hover{border-color:var(--ac)}');

    # Active state
    @rules.push('button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}');

    # Card
    @rules.push('.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}');

    # Card headings
    @rules.push('.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin:0 0 12px}');
    @rules.push('.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}');

    # Card subtitle
    @rules.push('.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}');

    # Field definitions
    @rules.push('.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}');
    @rules.push('.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
         color:var(--muted);margin:0 0 3px}');
    @rules.push('.feld dd{margin:0;font-weight:650}');

    # Navigation buttons
    @rules.push('.blaettern{display:flex;gap:8px;margin-top:16px}');
    @rules.push('.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}');

    # Legend
    @rules.push('.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}');
    @rules.push('.legende span{display:inline-flex;align-items:center;gap:9px}');

    # Line indicator
    @rules.push('.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}');

    # Footer
    @rules.push('.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}');

    # Error message
    @rules.push('.fehler{padding:40px;text-align:center;color:var(--muted)}');

    # Links
    @rules.push('a{color:var(--ac)}');

    return @rules.join("\n\n");
}
