#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "d67d438821d0d9bc39569419eaa363f8fe087d057d9359dec5c7f45fc1aa2dbe", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "perl5"}
# TikTok-Live-Viewer.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-20 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

# Erzeugt TikTok-Live-Viewer.css aus einer strukturellen Beschreibung.
# Aufruf: ./TikTok-Live-Viewer.pl [zieldatei]

my $ziel = shift @ARGV;
$ziel = 'TikTok-Live-Viewer.css' unless defined $ziel && length $ziel;

# --- Bausteine der CSS-Struktur ---------------------------------------

sub kommentar {
    my ($text) = @_;
    return { art => 'kommentar', text => $text };
}

sub regel {
    my ($selektor, @deklarationen) = @_;
    return { art => 'regel', selektor => $selektor, deklarationen => \@deklarationen };
}

sub at_regel {
    my ($kopf, @kinder) = @_;
    return { art => 'at', kopf => $kopf, kinder => \@kinder };
}

# --- Serialisierung ----------------------------------------------------

sub rendere {
    my ($knoten, $einzug) = @_;
    my $art = $knoten->{art};

    if ($art eq 'kommentar') {
        return $einzug . '/* ' . $knoten->{text} . " */\n";
    }

    if ($art eq 'regel') {
        my $s = $einzug . $knoten->{selektor} . " {\n";
        for my $d (@{ $knoten->{deklarationen} }) {
            $s .= $einzug . '  ' . $d->[0] . ': ' . $d->[1] . ";\n";
        }
        return $s . $einzug . "}\n";
    }

    if ($art eq 'at') {
        my $s = $einzug . $knoten->{kopf} . " {\n";
        for my $kind (@{ $knoten->{kinder} }) {
            $s .= rendere($kind, $einzug . '  ');
        }
        return $s . $einzug . "}\n";
    }

    die "Unbekannte Knotenart: $art\n";
}

# --- Dokument ----------------------------------------------------------

my @dokument = (

    kommentar('abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}'),
    kommentar('TikTok-Live-Viewer.html — portiert nach css'),
    kommentar('Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html'),
    kommentar('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),

    regel(
        ':root',
        ['--bg',    '#0f1115'],
        ['--card',  '#171a21'],
        ['--line',  '#262b36'],
        ['--text',  '#f2f4f8'],
        ['--muted', '#9aa3b2'],
        ['--tt',    '#fe2c55'],
        ['--ok',    '#22c55e'],
        ['--warn',  '#f59e0b'],
        ['color-scheme', 'dark'],
    ),

    at_regel(
        '@media (prefers-color-scheme: light)',
        regel(
            ':root',
            ['--bg',    '#f6f7f9'],
            ['--card',  '#fff'],
            ['--line',  '#e3e6ea'],
            ['--text',  '#16191d'],
            ['--muted', '#6b7280'],
        ),
    ),

    regel(
        '*',
        ['box-sizing', 'border-box'],
    ),

    regel(
        'body',
        ['margin',     '0'],
        ['background', 'var(--bg)'],
        ['color',      'var(--text)'],
        ['font',       '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'],
    ),

    regel(
        '.wrap',
        ['max-width', '1180px'],
        ['margin',    '0 auto'],
        ['padding',   '16px'],
    ),

    regel(
        'header',
        ['display',       'flex'],
        ['gap',           '12px'],
        ['align-items',   'center'],
        ['flex-wrap',     'wrap'],
        ['margin-bottom', '12px'],
    ),

    regel(
        'h1',
        ['font-size',   '17px'],
        ['margin',      '0'],
        ['font-weight', '650'],
    ),

    regel(
        '.badge',
        ['display',      'inline-flex'],
        ['align-items',  'center'],
        ['gap',          '6px'],
        ['font-size',    '11.5px'],
        ['font-weight',  '700'],
        ['padding',      '3px 10px'],
        ['border-radius', '99px'],
        ['background',   '#2a2f3a'],
        ['color',        'var(--muted)'],
    ),

    regel(
        '.badge.live',
        ['background', 'var(--tt)'],
        ['color',      '#fff'],
    ),

    regel(
        '.badge .dot',
        ['width',         '6px'],
        ['height',        '6px'],
        ['border-radius', '50%'],
        ['background',    'currentColor'],
    ),

    regel(
        '.badge.live .dot',
        ['animation', 'pulse 1.6s infinite'],
    ),

    at_regel(
        '@keyframes pulse',
        regel(
            '0%, 100%',
            ['opacity', '1'],
        ),
        regel(
            '50%',
            ['opacity', '.25'],
        ),
    ),

    regel(
        'input, select, button',
        ['font',          'inherit'],
        ['border-radius', '8px'],
        ['border',        '1px solid var(--line)'],
        ['background',    'var(--card)'],
        ['color',         'var(--text)'],
        ['padding',       '9px 12px'],
    ),

    regel(
        'input',
        ['min-width', '220px'],
    ),

    regel(
        'button',
        ['cursor',      'pointer'],
        ['font-weight', '600'],
    ),

    regel(
        'button.primary',
        ['background',   'var(--tt)'],
        ['border-color', 'var(--tt)'],
        ['color',        '#fff'],
    ),

    regel(
        '.row',
        ['display',       'flex'],
        ['gap',           '8px'],
        ['flex-wrap',     'wrap'],
        ['align-items',   'center'],
        ['margin-bottom', '10px'],
    ),

    regel(
        '.grid',
        ['display',               'grid'],
        ['grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'],
        ['gap',                   '14px'],
    ),

    at_regel(
        '@media (max-width: 900px)',
        regel(
            '.grid',
            ['grid-template-columns', '1fr'],
        ),
    ),

    regel(
        '.card',
        ['background',    'var(--card)'],
        ['border',        '1px solid var(--line)'],
        ['border-radius', '12px'],
        ['padding',       '14px'],
    ),

    regel(
        '.player',
        ['position',      'relative'],
        ['width',         '100%'],
        ['aspect-ratio',  '9/16'],
        ['max-height',    '80vh'],
        ['background',    '#000'],
        ['border-radius', '12px'],
        ['overflow',      'hidden'],
        ['border',        '1px solid var(--line)'],
    ),

    regel(
        '.player iframe',
        ['position', 'absolute'],
        ['inset',    '0'],
        ['width',    '100%'],
        ['height',   '100%'],
        ['border',   '0'],
    ),

    regel(
        '.ph',
        ['position',        'absolute'],
        ['inset',           '0'],
        ['display',         'flex'],
        ['flex-direction',  'column'],
        ['gap',             '10px'],
        ['align-items',     'center'],
        ['justify-content', 'center'],
        ['color',           'var(--muted)'],
        ['text-align',      'center'],
        ['padding',         '26px'],
    ),

    regel(
        'h2',
        ['font-size',      '11.5px'],
        ['text-transform', 'uppercase'],
        ['letter-spacing', '.05em'],
        ['color',          'var(--muted)'],
        ['margin',         '0 0 8px'],
        ['font-weight',    '650'],
    ),

    regel(
        '.meta',
        ['color',     'var(--muted)'],
        ['font-size', '13px'],
    ),

    regel(
        '.strong',
        ['color',       'var(--text)'],
        ['font-weight', '600'],
    ),

    regel(
        '.stream',
        ['display',       'flex'],
        ['gap',           '10px'],
        ['padding',       '6px 0'],
        ['border-bottom', '1px solid var(--line)'],
        ['font-size',     '13px'],
    ),

    regel(
        '.stream:last-child',
        ['border-bottom', '0'],
    ),

    regel(
        '.stream .when',
        ['color',                'var(--muted)'],
        ['white-space',          'nowrap'],
        ['font-variant-numeric', 'tabular-nums'],
    ),

    regel(
        '.stream .t',
        ['flex',           '1'],
        ['min-width',      '0'],
        ['overflow',       'hidden'],
        ['text-overflow',  'ellipsis'],
        ['white-space',    'nowrap'],
    ),

    regel(
        '.stream.now',
        ['color',       'var(--tt)'],
        ['font-weight', '650'],
    ),

    regel(
        '.hint',
        ['font-size',   '12.5px'],
        ['color',       'var(--muted)'],
        ['line-height', '1.45'],
        ['margin-top',  '10px'],
    ),

    regel(
        'a',
        ['color', 'var(--tt)'],
    ),

    regel(
        'a:hover',
        ['text-decoration', 'underline'],
    ),

    regel(
        'code',
        ['background',    'rgba(127, 127, 127, .15)'],
        ['padding',       '1px 5px'],
        ['border-radius', '4px'],
        ['font-size',     '12.5px'],
        ['font-family',   'ui-monospace, SFMono-Regular, Menlo, monospace'],
    ),

);

# --- Zusammensetzen und schreiben --------------------------------------

my $css = '';
for my $i (0 .. $#dokument) {
    $css .= rendere($dokument[$i], '');
    my $naechster = $dokument[$i + 1];
    next unless $naechster;
    # Aufeinanderfolgende Kommentare bleiben ohne Leerzeile zusammen.
    next if $dokument[$i]{art} eq 'kommentar' && $naechster->{art} eq 'kommentar';
    $css .= "\n";
}

open my $fh, '>:encoding(UTF-8)', $ziel
    or die "Kann '$ziel' nicht zum Schreiben oeffnen: $!\n";
print {$fh} $css;
close $fh
    or die "Fehler beim Schliessen von '$ziel': $!\n";

print "CSS geschrieben nach $ziel\n";
