#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "3e2f8aba57f036b146879b5bef8389303ca858721fb4d3574410c5a64a1a2bc6", "source_sha256": "0a544f696fa6adcfd2abc921a34651e3da8c00330caa5cc5c57bf5db23a967c0", "target_language": "perl6"}
# 3d_948857.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_948857.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

use v6.d;

sub MAIN(Str $ziel = '3d_948857.css') {

    my @out;

    # Kommentarzeile ausgeben
    my sub kommentar(Str $t) {
        @out.push: "/* $t */";
    }

    # Eine CSS-Regel aus Selektor und Deklarationsliste erzeugen
    my sub regel(Str $sel, @dekl, Int $tiefe = 0) {
        my $pad = '  ' x $tiefe;
        @out.push: $pad ~ $sel ~ '{';
        for @dekl -> $d {
            @out.push: $pad ~ '  ' ~ $d.key ~ ':' ~ $d.value ~ ';';
        }
        @out.push: $pad ~ '}';
    }

    # Eine @media-Regel mit eingebettetem Regelblock erzeugen
    my sub media(Str $q, &koerper, Int $tiefe = 0) {
        my $pad = '  ' x $tiefe;
        @out.push: $pad ~ '@media ' ~ $q ~ '{';
        koerper($tiefe + 1);
        @out.push: $pad ~ '}';
    }

    # --- Kopfkommentare -------------------------------------------------
    kommentar 'abstraction-provenance: {"artifact_sha256": "53a49e111e71471caba88613b8b30aa7d1b36d0e3a85061120424c4596cfd917", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "css"}';
    kommentar '3d.html — portiert nach css';
    kommentar 'Quelle: html, Projects@tiktok-monitor:public/3d.html';
    kommentar 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py';

    # --- Farbvariablen (hell) -------------------------------------------
    my @root-hell =
        '--bg'          => '#fbfaf7',
        '--panel'       => '#fff',
        '--line'        => '#e6e3dc',
        '--text'        => '#16191d',
        '--muted'       => '#5f6773',
        '--ac'          => '#fe2c55',
        '--buehne'      => '#0e1420',
        '--buehne-line' => '#1d2739',
        'color-scheme'  => 'light';

    regel ':root', @root-hell;

    # --- Farbvariablen (dunkel) -----------------------------------------
    my @root-dunkel =
        '--bg'         => '#0f1115',
        '--panel'      => '#171a21',
        '--line'       => '#262b36',
        '--text'       => '#f2f4f8',
        '--muted'      => '#9aa3b2',
        'color-scheme' => 'dark';

    media '(prefers-color-scheme: dark)', -> Int $t {
        regel ':root', @root-dunkel, $t;
    };

    # --- Grundlayout ----------------------------------------------------
    regel '*', ['box-sizing' => 'border-box'];

    regel 'body', [
        'margin'     => '0',
        'background' => 'var(--bg)',
        'color'      => 'var(--text)',
        'font'       => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
    ];

    regel '.wrap', [
        'max-width' => '1240px',
        'margin'    => '0 auto',
        'padding'   => '34px 22px 60px',
    ];

    regel '.technik', [
        'font-size'      => '12px',
        'font-weight'    => '700',
        'letter-spacing' => '.1em',
        'text-transform' => 'uppercase',
        'color'          => 'var(--ac)',
        'margin'         => '0 0 10px',
    ];

    regel 'h1', [
        'font-size'      => 'clamp(30px,5vw,52px)',
        'line-height'    => '1.05',
        'margin'         => '0 0 14px',
        'letter-spacing' => '-.03em',
    ];

    regel '.lede', [
        'font-size' => '16.5px',
        'color'     => 'var(--muted)',
        'max-width' => '62ch',
        'margin'    => '0 0 26px',
    ];

    regel '.raster', [
        'display'               => 'grid',
        'grid-template-columns' => 'minmax(0,1fr) 288px',
        'gap'                   => '18px',
        'align-items'           => 'start',
    ];

    media '(max-width:880px)', -> Int $t {
        regel '.raster', ['grid-template-columns' => '1fr'], $t;
    };

    # --- Buehne ---------------------------------------------------------
    regel '.buehne', [
        'position'      => 'relative',
        'background'    => 'var(--buehne)',
        'border-radius' => '14px',
        'overflow'      => 'hidden',
        'min-height'    => '520px',
        'aspect-ratio'  => '16/11',
    ];

    regel '.buehne canvas', [
        'display' => 'block',
        'width'   => '100%',
        'height'  => '100%',
    ];

    regel '.knoepfe', [
        'position' => 'absolute',
        'top'      => '14px',
        'right'    => '14px',
        'display'  => 'flex',
        'gap'      => '8px',
        'z-index'  => '2',
    ];

    # --- Schaltflaechen -------------------------------------------------
    regel 'button', [
        'font'          => 'inherit',
        'font-size'     => '14px',
        'font-weight'   => '650',
        'padding'       => '9px 14px',
        'border-radius' => '9px',
        'border'        => '1px solid var(--line)',
        'background'    => 'var(--panel)',
        'color'         => 'var(--text)',
        'cursor'        => 'pointer',
    ];

    regel 'button:hover', [
        'border-color' => 'var(--ac)',
    ];

    regel 'button[aria-pressed="true"]', [
        'background'   => 'var(--ac)',
        'border-color' => 'var(--ac)',
        'color'        => '#fff',
    ];

    # --- Karte ----------------------------------------------------------
    regel '.karte', [
        'background'    => 'var(--panel)',
        'border'        => '1px solid var(--line)',
        'border-radius' => '14px',
        'padding'       => '20px',
    ];

    regel '.karte h2', [
        'font-size'      => '11px',
        'font-weight'    => '700',
        'letter-spacing' => '.09em',
        'text-transform' => 'uppercase',
        'color'          => 'var(--muted)',
        'margin'         => '0 0 12px',
    ];

    regel '.karte h3', [
        'font-size'      => '23px',
        'margin'         => '0 0 4px',
        'letter-spacing' => '-.02em',
    ];

    regel '.karte .sub', [
        'color'     => 'var(--muted)',
        'margin'    => '0 0 18px',
        'font-size' => '14.5px',
    ];

    # --- Detailfelder ---------------------------------------------------
    regel '.feld', [
        'border-top' => '1px solid var(--line)',
        'padding'    => '12px 0 0',
        'margin'     => '0 0 12px',
    ];

    regel '.feld dt', [
        'font-size'      => '11px',
        'font-weight'    => '700',
        'letter-spacing' => '.08em',
        'text-transform' => 'uppercase',
        'color'          => 'var(--muted)',
        'margin'         => '0 0 3px',
    ];

    regel '.feld dd', [
        'margin'      => '0',
        'font-weight' => '650',
    ];

    # --- Blaettern ------------------------------------------------------
    regel '.blaettern', [
        'display'    => 'flex',
        'gap'        => '8px',
        'margin-top' => '16px',
    ];

    regel '.blaettern button', [
        'flex'        => '1',
        'text-align'  => 'center',
        'line-height' => '1.25',
        'padding'     => '11px 8px',
    ];

    # --- Legende --------------------------------------------------------
    regel '.legende', [
        'display'    => 'flex',
        'gap'        => '22px',
        'flex-wrap'  => 'wrap',
        'margin'     => '16px 0 0',
        'font-size'  => '13.5px',
        'color'      => 'var(--muted)',
    ];

    regel '.legende span', [
        'display'     => 'inline-flex',
        'align-items' => 'center',
        'gap'         => '9px',
    ];

    regel '.strich', [
        'width'            => '30px',
        'height'           => '0',
        'border-top-width' => '3px',
        'border-top-style' => 'solid',
        'display'          => 'inline-block',
    ];

    # --- Fusszeile und Fehlerzustand ------------------------------------
    regel '.fuss', [
        'margin'    => '14px 0 0',
        'font-size' => '13px',
        'color'     => 'var(--muted)',
        'max-width' => '80ch',
    ];

    regel '.fehler', [
        'padding'    => '40px',
        'text-align' => 'center',
        'color'      => 'var(--muted)',
    ];

    regel 'a', [
        'color' => 'var(--ac)',
    ];

    # --- Dokument schreiben ---------------------------------------------
    spurt $ziel, @out.join("\n") ~ "\n";
}
