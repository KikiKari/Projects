#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "3a6c3be376cd89d56650612577f677cf9948ee08ae56255dd14b7babb9458037", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "perl5"}
# OnboardingandProjects_canvablock.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Erzeugt das Stylesheet OnboardingandProjects_canvablock.css
# (Portierung von OnboardingandProjects_canvablock.html nach CSS).
# Aufruf: perl OnboardingandProjects_canvablock.pl [zieldatei]

# ----------------------------------------------------------------------
# Bausteine der Struktur
# ----------------------------------------------------------------------

# Eine Regel: Selektor (String oder Arrayref fuer mehrzeilige Selektoren)
# plus Deklarationen (Arrayrefs [eigenschaft, wert] oder Kommentarstrings).
sub rule {
    my ($selector, @decls) = @_;
    return { kind => 'rule', selector => $selector, decls => \@decls };
}

# Ein @keyframes-Block mit seinen Schritten (jeweils eine Regel).
sub keyframes {
    my ($name, @steps) = @_;
    return { kind => 'keyframes', name => $name, steps => \@steps };
}

# Ein freistehender Kommentar.
sub comment {
    my ($text) = @_;
    return { kind => 'comment', text => $text };
}

# Eine Deklaration als Paar.
sub decl {
    my ($prop, $value) = @_;
    return [ $prop, $value ];
}

# ----------------------------------------------------------------------
# Ausgabe der Struktur
# ----------------------------------------------------------------------

sub render_selector {
    my ($sel, $pad) = @_;
    my @parts = ref $sel eq 'ARRAY' ? @$sel : ($sel);
    return join(",\n$pad", @parts);
}

sub render_decls {
    my ($decls, $pad) = @_;
    my $out = '';
    for my $d (@$decls) {
        if (ref $d eq 'ARRAY') {
            $out .= $pad . $d->[0] . ': ' . $d->[1] . ";\n";
        }
        else {
            $out .= $pad . $d . "\n";
        }
    }
    return $out;
}

sub render_block {
    my ($block, $indent) = @_;
    my $pad = '  ' x $indent;
    my $out = '';

    if ($block->{kind} eq 'comment') {
        $out .= $pad . $block->{text} . "\n";
    }
    elsif ($block->{kind} eq 'rule') {
        $out .= $pad . render_selector($block->{selector}, $pad) . " {\n";
        $out .= render_decls($block->{decls}, $pad . '  ');
        $out .= $pad . "}\n";
    }
    elsif ($block->{kind} eq 'keyframes') {
        $out .= $pad . '@keyframes ' . $block->{name} . " {\n";
        for my $step (@{ $block->{steps} }) {
            $out .= render_block($step, $indent + 1);
        }
        $out .= $pad . "}\n";
    }

    return $out;
}

# ----------------------------------------------------------------------
# Aufbau des Dokuments
# ----------------------------------------------------------------------

my @sheet;

push @sheet, comment('/* abstraction-provenance: {"artifact_sha256": "780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "css"} */');
push @sheet, comment('/* OnboardingandProjects_canvablock.html — portiert nach css */');
push @sheet, comment('/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */');
push @sheet, comment('/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */');

push @sheet, rule(
    ':root',
    '/* ===== Color tokens ===== */',
    decl('--bg',            '#FAF8F4'),
    decl('--surface',       '#FFFFFF'),
    decl('--surface-2',     '#F1EEE7'),
    decl('--ink',           '#1B1A17'),
    decl('--ink-2',         '#3C3A34'),
    decl('--muted',         '#6E6A61'),
    decl('--line',          '#E5E1D8'),
    decl('--line-strong',   '#D4CFC3'),
    decl('--accent',        '#A8542F'),
    decl('--accent-press',  '#8E4526'),
    decl('--accent-tint',   '#F1E5DD'),
    decl('--on-accent',     '#FFFFFF'),
    decl('--accent-2',      '#2E7D7B'),
    decl('--accent-2-press','#225E5B'),
    decl('--accent-3',      '#C77D2E'),
    decl('--footer-bg',     '#191815'),
    decl('--footer-fg',     '#EFEAE0'),
    decl('--footer-muted',  '#9A958A'),
    '/* ===== Type tokens ===== */',
    decl('--font-display', q{'Newsreader', Georgia, 'Times New Roman', serif}),
    decl('--font-sans',    q{'Hanken Grotesk', system-ui, -apple-system, sans-serif}),
    decl('--font-mono',    q{'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace}),
    '/* ===== Radius tokens ===== */',
    decl('--radius-sm',   '6px'),
    decl('--radius-md',   '10px'),
    decl('--radius-lg',   '18px'),
    decl('--radius-pill', '999px'),
    '/* ===== Shadow tokens ===== */',
    decl('--shadow-sm', '0 1px 2px rgba(27, 26, 23, .06)'),
    decl('--shadow-md', '0 10px 30px -16px rgba(27, 26, 23, .22)'),
    decl('--shadow-lg', '0 34px 70px -34px rgba(27, 26, 23, .32)'),
);

push @sheet, rule('*', decl('box-sizing', 'border-box'));

push @sheet, rule(
    [ 'html', 'body' ],
    decl('margin',  '0'),
    decl('padding', '0'),
);

push @sheet, rule('body', decl('background', 'var(--bg)'));

push @sheet, rule('a', decl('color', 'inherit'));

push @sheet, keyframes(
    'verbIn',
    rule('from', decl('opacity', '0'), decl('transform', 'translateY(.55em)')),
    rule('to',   decl('opacity', '1'), decl('transform', 'none')),
);

push @sheet, keyframes(
    'orbFloat',
    rule([ '0%', '100%' ], decl('transform', 'translateY(0)')),
    rule('50%',            decl('transform', 'translateY(-9px)')),
);

push @sheet, keyframes(
    'orbShimmer',
    rule('from', decl('transform', 'rotate(0deg)')),
    rule('to',   decl('transform', 'rotate(360deg)')),
);

push @sheet, keyframes(
    'stripeMove',
    rule('from', decl('background-position', '0 0')),
    rule('to',   decl('background-position', '12px 0')),
);

push @sheet, keyframes(
    'softGlow',
    rule([ '0%', '100%' ], decl('opacity', '.55')),
    rule('50%',            decl('opacity', '.9')),
);

push @sheet, keyframes(
    'auroraFlicker',
    rule('0%',   decl('opacity', '.32')),
    rule('12%',  decl('opacity', '.72')),
    rule('24%',  decl('opacity', '.4')),
    rule('38%',  decl('opacity', '.85')),
    rule('52%',  decl('opacity', '.46')),
    rule('66%',  decl('opacity', '.78')),
    rule('80%',  decl('opacity', '.5')),
    rule('100%', decl('opacity', '.34')),
);

push @sheet, keyframes(
    'auroraDrift',
    rule([ '0%', '100%' ], decl('transform', 'translateY(0) rotate(0deg) scale(1)')),
    rule('50%',            decl('transform', 'translateY(-6%) rotate(9deg) scale(1.09)')),
);

push @sheet, keyframes(
    'auroraHue',
    rule('from', decl('filter', 'blur(7px) hue-rotate(-22deg)')),
    rule('to',   decl('filter', 'blur(10px) hue-rotate(46deg)')),
);

push @sheet, keyframes(
    'heroKenburns',
    rule('0%',   decl('transform', 'scale(1.06) translate(0, 0)')),
    rule('50%',  decl('transform', 'scale(1.14) translate(-2.5%, -2%)')),
    rule('100%', decl('transform', 'scale(1.06) translate(0, 0)')),
);

push @sheet, keyframes(
    'cloudDrift1',
    rule([ '0%', '100%' ], decl('transform', 'translate(0, 0)')),
    rule('50%',            decl('transform', 'translate(10%, -6%)')),
);

push @sheet, keyframes(
    'cloudDrift2',
    rule([ '0%', '100%' ], decl('transform', 'translate(0, 0)')),
    rule('50%',            decl('transform', 'translate(-9%, 5%)')),
);

push @sheet, keyframes(
    'cloudDrift3',
    rule([ '0%', '100%' ], decl('transform', 'translate(0, 0)')),
    rule('50%',            decl('transform', 'translate(6%, 8%)')),
);

push @sheet, keyframes(
    'auroraSpin',
    rule('from', decl('transform', 'rotate(0deg)')),
    rule('to',   decl('transform', 'rotate(360deg)')),
);

push @sheet, keyframes(
    'cloudOrbit',
    rule('from', decl('transform', 'rotate(0deg)')),
    rule('to',   decl('transform', 'rotate(360deg)')),
);

push @sheet, rule(
    '::selection',
    decl('background', 'var(--accent-tint)'),
    decl('color',      'var(--ink)'),
);

# ----------------------------------------------------------------------
# Zusammensetzen und schreiben
# ----------------------------------------------------------------------

my $css = join("\n", map { render_block($_, 0) } @sheet);

my $outfile = shift @ARGV;
$outfile = 'OnboardingandProjects_canvablock.css'
    unless defined $outfile && length $outfile;

if ($outfile eq '-') {
    binmode(STDOUT);
    print STDOUT $css;
}
else {
    open(my $fh, '>:raw', $outfile)
        or die "Kann '$outfile' nicht schreiben: $!\n";
    print {$fh} $css;
    close($fh)
        or die "Fehler beim Schliessen von '$outfile': $!\n";
}

exit 0;
