#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c1f2cb9113a8edee82f772d33f7ab0ab757a77ba4a5d3e651cff0d86907494b6", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "perl6"}
# 3d_b9a6d1.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use v6;

# ---- Bausteine der Stylesheet-Struktur ---------------------------------

sub kommentar(Str $text) {
    %( art => 'kommentar', text => $text );
}

sub regel(Str $selektor, *@deklarationen) {
    %( art => 'regel', selektor => $selektor, dekls => @deklarationen );
}

sub atblock(Str $kopf, *@kinder) {
    %( art => 'at', kopf => $kopf, kinder => @kinder );
}

# ---- Serialisierung ----------------------------------------------------

sub rendern(@knoten, Int $tiefe = 0) {
    my $ind = '  ' x $tiefe;
    my @zeilen;

    for @knoten -> %k {
        given %k<art> {
            when 'kommentar' {
                @zeilen.push: $ind ~ '/* ' ~ %k<text> ~ ' */';
            }
            when 'regel' {
                @zeilen.push: $ind ~ %k<selektor> ~ ' {';
                for %k<dekls>.list -> @d {
                    @zeilen.push: $ind ~ '  ' ~ @d[0] ~ ': ' ~ @d[1] ~ ';';
                }
                @zeilen.push: $ind ~ '}';
            }
            when 'at' {
                @zeilen.push: $ind ~ %k<kopf> ~ ' {';
                @zeilen.append: rendern(%k<kinder>.list, $tiefe + 1);
                @zeilen.push: $ind ~ '}';
            }
            default {
                die "Unbekannter Knoten: {%k<art>}";
            }
        }
    }

    @zeilen;
}

# ---- Das Dokument ------------------------------------------------------

my @stylesheet =
    kommentar('abstraction-provenance: {"artifact_sha256": "44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a", "source_sha256": "b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3", "target_language": "css"}'),
    kommentar('3d.html — portiert nach css'),
    kommentar('Quelle: html, Projects@clawhub:public/3d.html'),
    kommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

    regel(':root',
        ['--bg', '#fbfaf7'],
        ['--panel', '#fff'],
        ['--line', '#e6e3dc'],
        ['--text', '#16191d'],
        ['--muted', '#5f6773'],
        ['--ac', '#f5654a'],
        ['--buehne', '#0e1420'],
        ['--buehne-line', '#1d2739'],
        ['color-scheme', 'light'],
    ),

    atblock('@media (prefers-color-scheme: dark)',
        regel(':root',
            ['--bg', '#0f1115'],
            ['--panel', '#171a21'],
            ['--line', '#262b36'],
            ['--text', '#f2f4f8'],
            ['--muted', '#9aa3b2'],
            ['color-scheme', 'dark'],
        ),
    ),

    regel('*',
        ['box-sizing', 'border-box'],
    ),

    regel('body',
        ['margin', '0'],
        ['background', 'var(--bg)'],
        ['color', 'var(--text)'],
        ['font', '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'],
    ),

    regel('.wrap',
        ['max-width', '1240px'],
        ['margin', '0 auto'],
        ['padding', '34px 22px 60px'],
    ),

    regel('.technik',
        ['font-size', '12px'],
        ['font-weight', '700'],
        ['letter-spacing', '.1em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--ac)'],
        ['margin', '0 0 10px'],
    ),

    regel('h1',
        ['font-size', 'clamp(30px,5vw,52px)'],
        ['line-height', '1.05'],
        ['margin', '0 0 14px'],
        ['letter-spacing', '-.03em'],
    ),

    regel('.lede',
        ['font-size', '16.5px'],
        ['color', 'var(--muted)'],
        ['max-width', '62ch'],
        ['margin', '0 0 26px'],
    ),

    regel('.raster',
        ['display', 'grid'],
        ['grid-template-columns', 'minmax(0,1fr) 288px'],
        ['gap', '18px'],
        ['align-items', 'start'],
    ),

    atblock('@media (max-width:880px)',
        regel('.raster',
            ['grid-template-columns', '1fr'],
        ),
    ),

    regel('.buehne',
        ['position', 'relative'],
        ['background', 'var(--buehne)'],
        ['border-radius', '14px'],
        ['overflow', 'hidden'],
        ['min-height', '520px'],
        ['aspect-ratio', '16/11'],
    ),

    regel('.buehne canvas',
        ['display', 'block'],
        ['width', '100%'],
        ['height', '100%'],
    ),

    regel('.knoepfe',
        ['position', 'absolute'],
        ['top', '14px'],
        ['right', '14px'],
        ['display', 'flex'],
        ['gap', '8px'],
        ['z-index', '2'],
    ),

    regel('button',
        ['font', 'inherit'],
        ['font-size', '14px'],
        ['font-weight', '650'],
        ['padding', '9px 14px'],
        ['border-radius', '9px'],
        ['border', '1px solid var(--line)'],
        ['background', 'var(--panel)'],
        ['color', 'var(--text)'],
        ['cursor', 'pointer'],
    ),

    regel('button:hover',
        ['border-color', 'var(--ac)'],
    ),

    regel('button[aria-pressed="true"]',
        ['background', 'var(--ac)'],
        ['border-color', 'var(--ac)'],
        ['color', '#fff'],
    ),

    regel('.karte',
        ['background', 'var(--panel)'],
        ['border', '1px solid var(--line)'],
        ['border-radius', '14px'],
        ['padding', '20px'],
    ),

    regel('.karte h2',
        ['font-size', '11px'],
        ['font-weight', '700'],
        ['letter-spacing', '.09em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--muted)'],
        ['margin', '0 0 12px'],
    ),

    regel('.karte h3',
        ['font-size', '23px'],
        ['margin', '0 0 4px'],
        ['letter-spacing', '-.02em'],
    ),

    regel('.karte .sub',
        ['color', 'var(--muted)'],
        ['margin', '0 0 18px'],
        ['font-size', '14.5px'],
    ),

    regel('.feld',
        ['border-top', '1px solid var(--line)'],
        ['padding', '12px 0 0'],
        ['margin', '0 0 12px'],
    ),

    regel('.feld dt',
        ['font-size', '11px'],
        ['font-weight', '700'],
        ['letter-spacing', '.08em'],
        ['text-transform', 'uppercase'],
        ['color', 'var(--muted)'],
        ['margin', '0 0 3px'],
    ),

    regel('.feld dd',
        ['margin', '0'],
        ['font-weight', '650'],
    ),

    regel('.blaettern',
        ['display', 'flex'],
        ['gap', '8px'],
        ['margin-top', '16px'],
    ),

    regel('.blaettern button',
        ['flex', '1'],
        ['text-align', 'center'],
        ['line-height', '1.25'],
        ['padding', '11px 8px'],
    ),

    regel('.legende',
        ['display', 'flex'],
        ['gap', '22px'],
        ['flex-wrap', 'wrap'],
        ['margin', '16px 0 0'],
        ['font-size', '13.5px'],
        ['color', 'var(--muted)'],
    ),

    regel('.legende span',
        ['display', 'inline-flex'],
        ['align-items', 'center'],
        ['gap', '9px'],
    ),

    regel('.strich',
        ['width', '30px'],
        ['height', '0'],
        ['border-top-width', '3px'],
        ['border-top-style', 'solid'],
        ['display', 'inline-block'],
    ),

    regel('.fuss',
        ['margin', '14px 0 0'],
        ['font-size', '13px'],
        ['color', 'var(--muted)'],
        ['max-width', '80ch'],
    ),

    regel('.fehler',
        ['padding', '40px'],
        ['text-align', 'center'],
        ['color', 'var(--muted)'],
    ),

    regel('a',
        ['color', 'var(--ac)'],
    ),
;

# ---- Ausgabe -----------------------------------------------------------

my $ziel = @*ARGS[0] // '3d_b9a6d1.css';
my $css  = rendern(@stylesheet).join("\n") ~ "\n";

$ziel.IO.spurt($css, :enc('utf-8'));

note "CSS geschrieben nach $ziel (" ~ $css.chars ~ " Zeichen)";
