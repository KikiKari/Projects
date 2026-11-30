#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "427b58763e806427cb669134a359d24c7b41d743d1098e0fa6fbac35b473f46a", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "perl6"}
# 3d_6d5dca.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_6d5dca.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#| Schreibe CSS-Inhalt in eine Datei
sub MAIN(Str $output-file) {
    my $css = generate-css();
    spurt($output-file, $css);
}

#| Generiere den CSS-Inhalt
sub generate-css() {
    my @rules;

    # Root-Variablen für Light-Modus
    push @rules, q[:root{
  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;
  --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;
  color-scheme: light;
}];

    # Dark-Modus Media Query
    push @rules, q[@media (prefers-color-scheme: dark){
  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
         color-scheme: dark; }
}];

    # Allgemeine Box-Sizing Regel
    push @rules, q[*{box-sizing:border-box}];

    # Body-Stil
    push @rules, q[body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}];

    # Wrap-Klasse
    push @rules, q[.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}];

    # Technik-Klasse
    push @rules, q[.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
         color:var(--ac);margin:0 0 10px}];

    # Überschrift h1
    push @rules, q[h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}];

    # Lede-Klasse
    push @rules, q[.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}];

    # Raster-Layout
    push @rules, q[.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}];

    # Raster Responsive
    push @rules, q[@media (max-width:880px){ .raster{grid-template-columns:1fr} }];

    # Bühne-Klasse
    push @rules, q[.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
        min-height:520px;aspect-ratio:16/11}];

    # Canvas in Bühne
    push @rules, q[.buehne canvas{display:block;width:100%;height:100%}];

    # Knöpfe-Positionierung
    push @rules, q[.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}];

    # Button-Stil
    push @rules, q[button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}];

    # Button Hover-Effekt
    push @rules, q[button:hover{border-color:var(--ac)}];

    # Aktiver Button
    push @rules, q[button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}];

    # Karte-Klasse
    push @rules, q[.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}];

    # Kartenüberschrift h2
    push @rules, q[.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin:0 0 12px}];

    # Kartenüberschrift h3
    push @rules, q[.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}];

    # Sub-Klasse in Karte
    push @rules, q[.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}];

    # Feld-Klasse (Description List)
    push @rules, q[.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}];

    # Description Term
    push @rules, q[.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
         color:var(--muted);margin:0 0 3px}];

    # Description Description
    push @rules, q[.feld dd{margin:0;font-weight:650}];

    # Blättern-Navigation
    push @rules, q[.blaettern{display:flex;gap:8px;margin-top:16px}];

    # Blättern-Buttons
    push @rules, q[.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}];

    # Legende
    push @rules, q[.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}];

    # Legenden-Eintrag
    push @rules, q[.legende span{display:inline-flex;align-items:center;gap:9px}];

    # Strich-Element
    push @rules, q[.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}];

    # Fußzeile
    push @rules, q[.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}];

    # Fehlermeldung
    push @rules, q[.fehler{padding:40px;text-align:center;color:var(--muted)}];

    # Link-Farbe
    push @rules, q[a{color:var(--ac)}];

    # Kombiniere alle Regeln mit doppelten Zeilenumbrüchen
    return @rules.join("\n\n") ~ "\n";
}
