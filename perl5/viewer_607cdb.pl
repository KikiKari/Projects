#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "c04e221e24bccedbc95f9f5cf53cf66ffbe1531f33d29a5950422497fbeca20d", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "perl5"}
# viewer.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

# Erzeugt das CSS-Dokument viewer.css.
# Aufruf: perl viewer.pl [ausgabedatei]

my $out_path = shift(@ARGV) // 'viewer.css';

# --- Bausteine fuer den CSS-Baum ----------------------------------------

sub comments {
    my (@texts) = @_;
    return { kind => 'comments', texts => \@texts };
}

sub rule {
    my ($selector, @decls) = @_;
    return { kind => 'rule', selector => $selector, decls => \@decls };
}

sub at_rule {
    my ($head, @children) = @_;
    return { kind => 'at', head => $head, children => \@children };
}

sub render_node {
    my ($node, $depth) = @_;
    my $pad = '  ' x $depth;
    my $out = '';

    if ($node->{kind} eq 'comments') {
        $out .= $pad . '/* ' . $_ . " */\n" for @{ $node->{texts} };
    }
    elsif ($node->{kind} eq 'rule') {
        $out .= $pad . $node->{selector} . " {\n";
        for my $d (@{ $node->{decls} }) {
            $out .= $pad . '  ' . $d->[0] . ': ' . $d->[1] . ";\n";
        }
        $out .= $pad . "}\n";
    }
    elsif ($node->{kind} eq 'at') {
        $out .= $pad . $node->{head} . " {\n";
        $out .= render_node($_, $depth + 1) for @{ $node->{children} };
        $out .= $pad . "}\n";
    }

    return $out;
}

sub render_document {
    my (@nodes) = @_;
    return join("\n", map { render_node($_, 0) } @nodes);
}

# --- Dokumentaufbau ------------------------------------------------------

my @doc;

push @doc, comments(
    'abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}',
    'viewer.html — portiert nach css',
    'Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html',
    'Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py',
);

push @doc, rule(':root',
    ['--bg',         '#0f1115'],
    ['--card',       '#171a21'],
    ['--line',       '#262b36'],
    ['--text',       '#f2f4f8'],
    ['--muted',      '#9aa3b2'],
    ['--tt',         '#fe2c55'],
    ['--ok',         '#22c55e'],
    ['--warn',       '#f59e0b'],
    ['color-scheme', 'dark'],
);

push @doc, at_rule('@media (prefers-color-scheme: light)',
    rule(':root',
        ['--bg',    '#f6f7f9'],
        ['--card',  '#fff'],
        ['--line',  '#e3e6ea'],
        ['--text',  '#16191d'],
        ['--muted', '#6b7280'],
    ),
);

push @doc, rule('*',
    ['box-sizing', 'border-box'],
);

push @doc, rule('body',
    ['margin',     '0'],
    ['background', 'var(--bg)'],
    ['color',      'var(--text)'],
    ['font',       '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'],
);

push @doc, rule('.wrap',
    ['max-width', '1180px'],
    ['margin',    '0 auto'],
    ['padding',   '16px'],
);

push @doc, rule('header',
    ['display',       'flex'],
    ['gap',           '12px'],
    ['align-items',   'center'],
    ['flex-wrap',     'wrap'],
    ['margin-bottom', '12px'],
);

push @doc, rule('h1',
    ['font-size',   '17px'],
    ['margin',      '0'],
    ['font-weight', '650'],
);

push @doc, rule('.badge',
    ['display',       'inline-flex'],
    ['align-items',   'center'],
    ['gap',           '6px'],
    ['font-size',     '11.5px'],
    ['font-weight',   '700'],
    ['padding',       '3px 10px'],
    ['border-radius', '99px'],
    ['background',    '#2a2f3a'],
    ['color',         'var(--muted)'],
);

push @doc, rule('.badge.live',
    ['background', 'var(--tt)'],
    ['color',      '#fff'],
);

push @doc, rule('.badge .dot',
    ['width',         '6px'],
    ['height',        '6px'],
    ['border-radius', '50%'],
    ['background',    'currentColor'],
);

push @doc, rule('.badge.live .dot',
    ['animation', 'pulse 1.6s infinite'],
);

push @doc, at_rule('@keyframes pulse',
    rule('0%, 100%', ['opacity', '1']),
    rule('50%',      ['opacity', '.25']),
);

push @doc, rule('input, select, button',
    ['font',          'inherit'],
    ['border-radius', '8px'],
    ['border',        '1px solid var(--line)'],
    ['background',    'var(--card)'],
    ['color',         'var(--text)'],
    ['padding',       '9px 12px'],
);

push @doc, rule('input',
    ['min-width', '220px'],
);

push @doc, rule('button',
    ['cursor',      'pointer'],
    ['font-weight', '600'],
);

push @doc, rule('button.primary',
    ['background',   'var(--tt)'],
    ['border-color', 'var(--tt)'],
    ['color',        '#fff'],
);

push @doc, rule('.row',
    ['display',       'flex'],
    ['gap',           '8px'],
    ['flex-wrap',     'wrap'],
    ['align-items',   'center'],
    ['margin-bottom', '10px'],
);

push @doc, rule('.grid',
    ['display',               'grid'],
    ['grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'],
    ['gap',                   '14px'],
);

push @doc, at_rule('@media (max-width: 900px)',
    rule('.grid',
        ['grid-template-columns', '1fr'],
    ),
);

push @doc, rule('.card',
    ['background',    'var(--card)'],
    ['border',        '1px solid var(--line)'],
    ['border-radius', '12px'],
    ['padding',       '14px'],
);

push @doc, rule('.player',
    ['position',      'relative'],
    ['width',         '100%'],
    ['aspect-ratio',  '9/16'],
    ['max-height',    '80vh'],
    ['background',    '#000'],
    ['border-radius', '12px'],
    ['overflow',      'hidden'],
    ['border',        '1px solid var(--line)'],
);

push @doc, rule('.player iframe',
    ['position', 'absolute'],
    ['inset',    '0'],
    ['width',    '100%'],
    ['height',   '100%'],
    ['border',   '0'],
);

push @doc, rule('.ph',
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
);

push @doc, rule('h2',
    ['font-size',      '11.5px'],
    ['text-transform', 'uppercase'],
    ['letter-spacing', '.05em'],
    ['color',          'var(--muted)'],
    ['margin',         '0 0 8px'],
    ['font-weight',    '650'],
);

push @doc, rule('.meta',
    ['color',     'var(--muted)'],
    ['font-size', '13px'],
);

push @doc, rule('.strong',
    ['color',       'var(--text)'],
    ['font-weight', '600'],
);

push @doc, rule('.stream',
    ['display',       'flex'],
    ['gap',           '10px'],
    ['padding',       '6px 0'],
    ['border-bottom', '1px solid var(--line)'],
    ['font-size',     '13px'],
);

push @doc, rule('.stream:last-child',
    ['border-bottom', '0'],
);

push @doc, rule('.stream .when',
    ['color',                'var(--muted)'],
    ['white-space',          'nowrap'],
    ['font-variant-numeric', 'tabular-nums'],
);

push @doc, rule('.stream .t',
    ['flex',           '1'],
    ['min-width',      '0'],
    ['overflow',       'hidden'],
    ['text-overflow',  'ellipsis'],
    ['white-space',    'nowrap'],
);

push @doc, rule('.stream.now',
    ['color',       'var(--tt)'],
    ['font-weight', '650'],
);

push @doc, rule('.hint',
    ['font-size',   '12.5px'],
    ['color',       'var(--muted)'],
    ['line-height', '1.45'],
    ['margin-top',  '10px'],
);

push @doc, rule('a',
    ['color', 'var(--tt)'],
);

push @doc, rule('a:hover',
    ['text-decoration', 'underline'],
);

push @doc, rule('code',
    ['background',    'rgba(127, 127, 127, .15)'],
    ['padding',       '1px 5px'],
    ['border-radius', '4px'],
    ['font-size',     '12.5px'],
    ['font-family',   'ui-monospace, SFMono-Regular, Menlo, monospace'],
);

# --- Ausgabe -------------------------------------------------------------

my $css = render_document(@doc);

open my $fh, '>:encoding(UTF-8)', $out_path
    or die "Kann '$out_path' nicht zum Schreiben oeffnen: $!\n";
print {$fh} $css;
close $fh
    or die "Fehler beim Schliessen von '$out_path': $!\n";
