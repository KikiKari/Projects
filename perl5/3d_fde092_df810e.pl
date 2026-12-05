#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "56b42bb2fd5f9565622dacd12d12c246a7000cdb586a259795c8a295f53ace74", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "perl5"}
# 3d_fde092.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/3d_fde092.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

# Ziel-Datei kommt aus dem ersten Aufrufparameter.
my $ziel = shift @ARGV;
$ziel = '3d_fde092.css' if !defined $ziel || $ziel eq '';

# ---------------------------------------------------------------------
# Bausteine der CSS-Struktur
# ---------------------------------------------------------------------
sub kommentar {
    my ($text) = @_;
    return { art => 'kommentar', text => $text };
}

sub regel {
    my ($selektor, @deklarationen) = @_;
    return { art => 'regel', selektor => $selektor, dekl => [@deklarationen] };
}

sub at_regel {
    my ($prelude, @kinder) = @_;
    return { art => 'at', prelude => $prelude, kinder => [@kinder] };
}

# ---------------------------------------------------------------------
# Ausgabe der Struktur als CSS-Text
# ---------------------------------------------------------------------
sub rendern {
    my ($knoten, $tiefe) = @_;
    my $einzug = '  ' x $tiefe;
    my $text   = '';

    if ($knoten->{art} eq 'kommentar') {
        $text .= $einzug . '/* ' . $knoten->{text} . ' */' . "\n";
    }
    elsif ($knoten->{art} eq 'regel') {
        $text .= $einzug . $knoten->{selektor} . "{\n";
        for my $d (@{ $knoten->{dekl} }) {
            $text .= $einzug . '  ' . $d . ";\n";
        }
        $text .= $einzug . "}\n";
    }
    elsif ($knoten->{art} eq 'at') {
        $text .= $einzug . $knoten->{prelude} . "{\n";
        for my $kind (@{ $knoten->{kinder} }) {
            $text .= rendern($kind, $tiefe + 1);
        }
        $text .= $einzug . "}\n";
    }

    return $text;
}

# ---------------------------------------------------------------------
# Das Dokument
# ---------------------------------------------------------------------
my @dokument;

push @dokument, kommentar(
    'abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", '
  . '"source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", '
  . '"target_language": "css"}'
);
push @dokument, kommentar('3d.html — portiert nach css');
push @dokument, kommentar('Quelle: html, Projects@secret-vault-public:public/3d.html');
push @dokument, kommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py');

# Farbvariablen und Farbschema für den hellen Modus
push @dokument, regel(
    ':root',
    '--bg:#fbfaf7',
    '--panel:#fff',
    '--line:#e6e3dc',
    '--text:#16191d',
    '--muted:#5f6773',
    '--ac:#5b5bd6',
    '--buehne:#0e1420',
    '--buehne-line:#1d2739',
    'color-scheme: light',
);

# Farbvariablen und Farbschema für den dunklen Modus
push @dokument, at_regel(
    '@media (prefers-color-scheme: dark)',
    regel(
        ':root',
        '--bg:#0f1115',
        '--panel:#171a21',
        '--line:#262b36',
        '--text:#f2f4f8',
        '--muted:#9aa3b2',
        'color-scheme: dark',
    ),
);

push @dokument, regel('*', 'box-sizing:border-box');

push @dokument, regel(
    'body',
    'margin:0',
    'background:var(--bg)',
    'color:var(--text)',
    'font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
);

push @dokument, regel(
    '.wrap',
    'max-width:1240px',
    'margin:0 auto',
    'padding:34px 22px 60px',
);

push @dokument, regel(
    '.technik',
    'font-size:12px',
    'font-weight:700',
    'letter-spacing:.1em',
    'text-transform:uppercase',
    'color:var(--ac)',
    'margin:0 0 10px',
);

push @dokument, regel(
    'h1',
    'font-size:clamp(30px,5vw,52px)',
    'line-height:1.05',
    'margin:0 0 14px',
    'letter-spacing:-.03em',
);

push @dokument, regel(
    '.lede',
    'font-size:16.5px',
    'color:var(--muted)',
    'max-width:62ch',
    'margin:0 0 26px',
);

push @dokument, regel(
    '.raster',
    'display:grid',
    'grid-template-columns:minmax(0,1fr) 288px',
    'gap:18px',
    'align-items:start',
);

# Einspaltiges Raster auf schmalen Anzeigen
push @dokument, at_regel(
    '@media (max-width:880px)',
    regel('.raster', 'grid-template-columns:1fr'),
);

push @dokument, regel(
    '.buehne',
    'position:relative',
    'background:var(--buehne)',
    'border-radius:14px',
    'overflow:hidden',
    'min-height:520px',
    'aspect-ratio:16/11',
);

push @dokument, regel(
    '.buehne canvas',
    'display:block',
    'width:100%',
    'height:100%',
);

push @dokument, regel(
    '.knoepfe',
    'position:absolute',
    'top:14px',
    'right:14px',
    'display:flex',
    'gap:8px',
    'z-index:2',
);

push @dokument, regel(
    'button',
    'font:inherit',
    'font-size:14px',
    'font-weight:650',
    'padding:9px 14px',
    'border-radius:9px',
    'border:1px solid var(--line)',
    'background:var(--panel)',
    'color:var(--text)',
    'cursor:pointer',
);

push @dokument, regel('button:hover', 'border-color:var(--ac)');

push @dokument, regel(
    'button[aria-pressed="true"]',
    'background:var(--ac)',
    'border-color:var(--ac)',
    'color:#fff',
);

push @dokument, regel(
    '.karte',
    'background:var(--panel)',
    'border:1px solid var(--line)',
    'border-radius:14px',
    'padding:20px',
);

push @dokument, regel(
    '.karte h2',
    'font-size:11px',
    'font-weight:700',
    'letter-spacing:.09em',
    'text-transform:uppercase',
    'color:var(--muted)',
    'margin:0 0 12px',
);

push @dokument, regel(
    '.karte h3',
    'font-size:23px',
    'margin:0 0 4px',
    'letter-spacing:-.02em',
);

push @dokument, regel(
    '.karte .sub',
    'color:var(--muted)',
    'margin:0 0 18px',
    'font-size:14.5px',
);

push @dokument, regel(
    '.feld',
    'border-top:1px solid var(--line)',
    'padding:12px 0 0',
    'margin:0 0 12px',
);

push @dokument, regel(
    '.feld dt',
    'font-size:11px',
    'font-weight:700',
    'letter-spacing:.08em',
    'text-transform:uppercase',
    'color:var(--muted)',
    'margin:0 0 3px',
);

push @dokument, regel('.feld dd', 'margin:0', 'font-weight:650');

push @dokument, regel(
    '.blaettern',
    'display:flex',
    'gap:8px',
    'margin-top:16px',
);

push @dokument, regel(
    '.blaettern button',
    'flex:1',
    'text-align:center',
    'line-height:1.25',
    'padding:11px 8px',
);

push @dokument, regel(
    '.legende',
    'display:flex',
    'gap:22px',
    'flex-wrap:wrap',
    'margin:16px 0 0',
    'font-size:13.5px',
    'color:var(--muted)',
);

push @dokument, regel(
    '.legende span',
    'display:inline-flex',
    'align-items:center',
    'gap:9px',
);

push @dokument, regel(
    '.strich',
    'width:30px',
    'height:0',
    'border-top-width:3px',
    'border-top-style:solid',
    'display:inline-block',
);

push @dokument, regel(
    '.fuss',
    'margin:14px 0 0',
    'font-size:13px',
    'color:var(--muted)',
    'max-width:80ch',
);

push @dokument, regel(
    '.fehler',
    'padding:40px',
    'text-align:center',
    'color:var(--muted)',
);

push @dokument, regel('a', 'color:var(--ac)');

# ---------------------------------------------------------------------
# Rendern und schreiben
# ---------------------------------------------------------------------
my $css = join("\n", map { rendern($_, 0) } @dokument);

open my $fh, '>:encoding(UTF-8)', $ziel
    or die "Kann '$ziel' nicht schreiben: $!\n";
print {$fh} $css;
close $fh
    or die "Kann '$ziel' nicht schliessen: $!\n";

exit 0;
