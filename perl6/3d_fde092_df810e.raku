#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6c7232e99dc8236f180ac1bb9c2859dd8d142927ea253b3afce5f2b5bff0907b", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "perl6"}
# 3d_fde092.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_fde092.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

use v6;

# 3d.html — portiert nach css
# Quelle: html, Projects@secret-vault-public:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

my @kopf =
  '/* abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"} */',
  '/* 3d.html — portiert nach css */',
  '/* Quelle: html, Projects@secret-vault-public:public/3d.html */',
  '/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */';

# Ein Dokument ist eine geordnete Folge von Knoten.
# Ein Knoten ist entweder eine Regel (sel + decls) oder ein @media-Block (at + rules).
my @dokument = (
  {
    sel   => ':root',
    decls => [
      '--bg'          => '#fbfaf7',
      '--panel'       => '#fff',
      '--line'        => '#e6e3dc',
      '--text'        => '#16191d',
      '--muted'       => '#5f6773',
      '--ac'          => '#5b5bd6',
      '--buehne'      => '#0e1420',
      '--buehne-line' => '#1d2739',
      'color-scheme'  => 'light',
    ],
  },
  {
    at    => '@media (prefers-color-scheme: dark)',
    rules => [
      {
        sel   => ':root',
        decls => [
          '--bg'         => '#0f1115',
          '--panel'      => '#171a21',
          '--line'       => '#262b36',
          '--text'       => '#f2f4f8',
          '--muted'      => '#9aa3b2',
          'color-scheme' => 'dark',
        ],
      },
    ],
  },
  {
    sel   => '*',
    decls => [ 'box-sizing' => 'border-box' ],
  },
  {
    sel   => 'body',
    decls => [
      'margin'     => '0',
      'background' => 'var(--bg)',
      'color'      => 'var(--text)',
      'font'       => '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
    ],
  },
  {
    sel   => '.wrap',
    decls => [
      'max-width' => '1240px',
      'margin'    => '0 auto',
      'padding'   => '34px 22px 60px',
    ],
  },
  {
    sel   => '.technik',
    decls => [
      'font-size'      => '12px',
      'font-weight'    => '700',
      'letter-spacing' => '.1em',
      'text-transform' => 'uppercase',
      'color'          => 'var(--ac)',
      'margin'         => '0 0 10px',
    ],
  },
  {
    sel   => 'h1',
    decls => [
      'font-size'      => 'clamp(30px,5vw,52px)',
      'line-height'    => '1.05',
      'margin'         => '0 0 14px',
      'letter-spacing' => '-.03em',
    ],
  },
  {
    sel   => '.lede',
    decls => [
      'font-size' => '16.5px',
      'color'     => 'var(--muted)',
      'max-width' => '62ch',
      'margin'    => '0 0 26px',
    ],
  },
  {
    sel   => '.raster',
    decls => [
      'display'               => 'grid',
      'grid-template-columns' => 'minmax(0,1fr) 288px',
      'gap'                   => '18px',
      'align-items'           => 'start',
    ],
  },
  {
    at    => '@media (max-width:880px)',
    rules => [
      {
        sel   => '.raster',
        decls => [ 'grid-template-columns' => '1fr' ],
      },
    ],
  },
  {
    sel   => '.buehne',
    decls => [
      'position'      => 'relative',
      'background'    => 'var(--buehne)',
      'border-radius' => '14px',
      'overflow'      => 'hidden',
      'min-height'    => '520px',
      'aspect-ratio'  => '16/11',
    ],
  },
  {
    sel   => '.buehne canvas',
    decls => [
      'display' => 'block',
      'width'   => '100%',
      'height'  => '100%',
    ],
  },
  {
    sel   => '.knoepfe',
    decls => [
      'position' => 'absolute',
      'top'      => '14px',
      'right'    => '14px',
      'display'  => 'flex',
      'gap'      => '8px',
      'z-index'  => '2',
    ],
  },
  {
    sel   => 'button',
    decls => [
      'font'          => 'inherit',
      'font-size'     => '14px',
      'font-weight'   => '650',
      'padding'       => '9px 14px',
      'border-radius' => '9px',
      'border'        => '1px solid var(--line)',
      'background'    => 'var(--panel)',
      'color'         => 'var(--text)',
      'cursor'        => 'pointer',
    ],
  },
  {
    sel   => 'button:hover',
    decls => [ 'border-color' => 'var(--ac)' ],
  },
  {
    sel   => 'button[aria-pressed="true"]',
    decls => [
      'background'   => 'var(--ac)',
      'border-color' => 'var(--ac)',
      'color'        => '#fff',
    ],
  },
  {
    sel   => '.karte',
    decls => [
      'background'    => 'var(--panel)',
      'border'        => '1px solid var(--line)',
      'border-radius' => '14px',
      'padding'       => '20px',
    ],
  },
  {
    sel   => '.karte h2',
    decls => [
      'font-size'      => '11px',
      'font-weight'    => '700',
      'letter-spacing' => '.09em',
      'text-transform' => 'uppercase',
      'color'          => 'var(--muted)',
      'margin'         => '0 0 12px',
    ],
  },
  {
    sel   => '.karte h3',
    decls => [
      'font-size'      => '23px',
      'margin'         => '0 0 4px',
      'letter-spacing' => '-.02em',
    ],
  },
  {
    sel   => '.karte .sub',
    decls => [
      'color'     => 'var(--muted)',
      'margin'    => '0 0 18px',
      'font-size' => '14.5px',
    ],
  },
  {
    sel   => '.feld',
    decls => [
      'border-top' => '1px solid var(--line)',
      'padding'    => '12px 0 0',
      'margin'     => '0 0 12px',
    ],
  },
  {
    sel   => '.feld dt',
    decls => [
      'font-size'      => '11px',
      'font-weight'    => '700',
      'letter-spacing' => '.08em',
      'text-transform' => 'uppercase',
      'color'          => 'var(--muted)',
      'margin'         => '0 0 3px',
    ],
  },
  {
    sel   => '.feld dd',
    decls => [
      'margin'      => '0',
      'font-weight' => '650',
    ],
  },
  {
    sel   => '.blaettern',
    decls => [
      'display'    => 'flex',
      'gap'        => '8px',
      'margin-top' => '16px',
    ],
  },
  {
    sel   => '.blaettern button',
    decls => [
      'flex'        => '1',
      'text-align'  => 'center',
      'line-height' => '1.25',
      'padding'     => '11px 8px',
    ],
  },
  {
    sel   => '.legende',
    decls => [
      'display'    => 'flex',
      'gap'        => '22px',
      'flex-wrap'  => 'wrap',
      'margin'     => '16px 0 0',
      'font-size'  => '13.5px',
      'color'      => 'var(--muted)',
    ],
  },
  {
    sel   => '.legende span',
    decls => [
      'display'     => 'inline-flex',
      'align-items' => 'center',
      'gap'         => '9px',
    ],
  },
  {
    sel   => '.strich',
    decls => [
      'width'            => '30px',
      'height'           => '0',
      'border-top-width' => '3px',
      'border-top-style' => 'solid',
      'display'          => 'inline-block',
    ],
  },
  {
    sel   => '.fuss',
    decls => [
      'margin'    => '14px 0 0',
      'font-size' => '13px',
      'color'     => 'var(--muted)',
      'max-width' => '80ch',
    ],
  },
  {
    sel   => '.fehler',
    decls => [
      'padding'    => '40px',
      'text-align' => 'center',
      'color'      => 'var(--muted)',
    ],
  },
  {
    sel   => 'a',
    decls => [ 'color' => 'var(--ac)' ],
  },
);

sub render-regel($regel, $einzug = '') {
  my @zeilen;
  @zeilen.push($einzug ~ $regel<sel> ~ '{');
  for $regel<decls>.List -> $d {
    @zeilen.push($einzug ~ '  ' ~ $d.key ~ ':' ~ $d.value ~ ';');
  }
  @zeilen.push($einzug ~ '}');
  @zeilen.join("\n") ~ "\n";
}

sub render-media($block, $einzug = '') {
  my @zeilen;
  @zeilen.push($einzug ~ $block<at> ~ '{');
  for $block<rules>.List -> $r {
    @zeilen.push(render-regel($r, $einzug ~ '  ').chomp);
  }
  @zeilen.push($einzug ~ '}');
  @zeilen.join("\n") ~ "\n";
}

sub render-knoten($knoten, $einzug = '') {
  $knoten<at>:exists ?? render-media($knoten, $einzug) !! render-regel($knoten, $einzug);
}

my $ziel = @*ARGS[0] // '3d_fde092.css';

my $css = @kopf.join("\n") ~ "\n\n"
        ~ @dokument.map({ render-knoten($_) }).join("\n");

spurt $ziel, $css;
