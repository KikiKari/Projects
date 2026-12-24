#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "ed8c99cefce062f7a3e5e603d70fb228dd09bf6b79f626546eacd3a76ca63ed7", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "perl5"}
# index.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

sub comment {
    return { type => 'comment', text => $_[0] };
}

sub blank {
    return { type => 'blank' };
}

sub rule {
    return {
        type => 'rule',
        selector => $_[0],
        declarations => $_[1],
    };
}

sub media {
    return {
        type => 'media',
        query => $_[0],
        children => $_[1],
    };
}

my $document = [
    comment('abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}'),
    comment('index.html — portiert nach css'),
    comment('Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html'),
    comment('auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html'),
    comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),
    blank(),

    comment('Allgemeine Stilrichtlinien'),
    rule('body', [
        ['font-family', 'Arial, sans-serif'],
        ['margin', '0'],
        ['padding', '0'],
        ['background-color', '#f8f8f8'],
        ['color', '#333'],
    ]),
    blank(),

    comment('Header-Bereich'),
    rule('.header-wrapper', [
        ['background-color', '#333'],
        ['color', 'white'],
        ['padding', '10px 20px'],
        ['box-shadow', '0 2px 4px rgba(0,0,0,0.1)'],
    ]),
    blank(),
    rule('.header', [
        ['display', 'flex'],
        ['justify-content', 'space-between'],
        ['align-items', 'center'],
        ['max-width', '1200px'],
        ['margin', '0 auto'],
    ]),
    blank(),
    rule('.headertitle a', [
        ['color', 'white'],
        ['text-decoration', 'none'],
        ['font-size', '1.5em'],
        ['font-weight', 'bold'],
    ]),
    blank(),
    rule('.rel a', [
        ['color', 'white'],
        ['text-decoration', 'none'],
        ['padding', '5px 10px'],
        ['border', '1px solid #555'],
        ['border-radius', '3px'],
        ['transition', 'background-color 0.3s'],
    ]),
    blank(),
    rule('.rel a:hover', [
        ['background-color', '#555'],
    ]),
    blank(),

    comment('Hauptinhalt'),
    rule('.content-wrapper', [
        ['max-width', '1200px'],
        ['margin', '20px auto'],
        ['padding', '0 20px'],
        ['display', 'flex'],
        ['gap', '20px'],
    ]),
    blank(),

    comment('Sidebar'),
    rule('.sidebar', [
        ['width', '250px'],
        ['background-color', '#fff'],
        ['padding', '15px'],
        ['border-radius', '5px'],
        ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
        ['height', 'fit-content'],
    ]),
    blank(),
    rule('.sidebar h3', [
        ['margin-top', '0'],
        ['color', '#333'],
        ['border-bottom', '1px solid #eee'],
        ['padding-bottom', '5px'],
    ]),
    blank(),
    rule('.sidebar ul', [
        ['list-style-type', 'none'],
        ['padding-left', '0'],
    ]),
    blank(),
    rule('.sidebar li', [
        ['margin', '5px 0'],
    ]),
    blank(),
    rule('.sidebar a', [
        ['text-decoration', 'none'],
        ['color', '#0066cc'],
    ]),
    blank(),
    rule('.sidebar a:hover', [
        ['text-decoration', 'underline'],
    ]),
    blank(),
    rule('.sidebar .caption', [
        ['font-weight', 'bold'],
        ['margin-top', '20px'],
    ]),
    blank(),

    comment('Dokumentenbereich'),
    rule('.document', [
        ['flex', '1'],
        ['background-color', '#fff'],
        ['padding', '20px'],
        ['border-radius', '5px'],
        ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
    ]),
    blank(),
    rule('.document h1, .document h2, .document h3', [
        ['color', '#333'],
    ]),
    blank(),
    rule('.document p', [
        ['line-height', '1.6'],
    ]),
    blank(),
    rule('.document ul', [
        ['line-height', '1.6'],
    ]),
    blank(),
    rule('.document a', [
        ['color', '#0066cc'],
        ['text-decoration', 'none'],
    ]),
    blank(),
    rule('.document a:hover', [
        ['text-decoration', 'underline'],
    ]),
    blank(),
    rule('.document .headerlink', [
        ['visibility', 'hidden'],
        ['font-size', '0.8em'],
        ['margin-left', '5px'],
    ]),
    blank(),
    rule('.document h1:hover .headerlink, .document h2:hover .headerlink, .document h3:hover .headerlink', [
        ['visibility', 'visible'],
    ]),
    blank(),

    comment('Suchbereich in der Sidebar'),
    rule('.sidebar .search', [
        ['margin-top', '20px'],
    ]),
    blank(),
    rule('.sidebar .search input[type="text"]', [
        ['width', '100%'],
        ['padding', '8px'],
        ['margin-top', '5px'],
        ['box-sizing', 'border-box'],
        ['border', '1px solid #ccc'],
        ['border-radius', '3px'],
    ]),
    blank(),
    rule('.sidebar .search input[type="submit"]', [
        ['width', '100%'],
        ['padding', '8px'],
        ['margin-top', '10px'],
        ['background-color', '#0066cc'],
        ['color', 'white'],
        ['border', 'none'],
        ['border-radius', '3px'],
        ['cursor', 'pointer'],
    ]),
    blank(),
    rule('.sidebar .search input[type="submit"]:hover', [
        ['background-color', '#0052a3'],
    ]),
    blank(),

    comment('Footer-Bereich'),
    rule('.footer-wrapper', [
        ['background-color', '#333'],
        ['color', 'white'],
        ['padding', '20px 0'],
        ['margin-top', '40px'],
    ]),
    blank(),
    rule('.footer', [
        ['max-width', '1200px'],
        ['margin', '0 auto'],
        ['padding', '0 20px'],
        ['display', 'flex'],
        ['justify-content', 'space-between'],
        ['align-items', 'center'],
    ]),
    blank(),
    rule('.footer a', [
        ['color', 'white'],
        ['text-decoration', 'none'],
    ]),
    blank(),
    rule('.footer a:hover', [
        ['text-decoration', 'underline'],
    ]),
    blank(),

    comment('Responsive Design'),
    media('(max-width: 768px)', [
        rule('.content-wrapper', [
            ['flex-direction', 'column'],
        ]),
        blank(),
        rule('.sidebar', [
            ['width', '100%'],
        ]),
        blank(),
        rule('.header', [
            ['flex-direction', 'column'],
            ['text-align', 'center'],
        ]),
        blank(),
        rule('.rel', [
            ['margin-top', '10px'],
        ]),
    ]),
];

sub render_nodes {
    my ($nodes, $level) = @_;
    my $output = '';
    my $indent = '  ' x $level;

    for my $node (@{$nodes}) {
        if ($node->{type} eq 'blank') {
            $output .= "\n";
        }
        elsif ($node->{type} eq 'comment') {
            $output .= $indent . '/* ' . $node->{text} . " */\n";
        }
        elsif ($node->{type} eq 'rule') {
            $output .= $indent . $node->{selector} . " {\n";
            for my $declaration (@{$node->{declarations}}) {
                $output .= ('  ' x ($level + 1))
                    . $declaration->[0] . ': '
                    . $declaration->[1] . ";\n";
            }
            $output .= $indent . "}\n";
        }
        elsif ($node->{type} eq 'media') {
            $output .= $indent . '@media ' . $node->{query} . " {\n";
            $output .= render_nodes($node->{children}, $level + 1);
            $output .= $indent . "}\n";
        }
    }

    return $output;
}

@ARGV == 1 or die "Verwendung: $0 AUSGABEDATEI\n";
my $output_path = $ARGV[0];

open my $output_file, '>:encoding(UTF-8)', $output_path
    or die "Kann '$output_path' nicht zum Schreiben öffnen: $!\n";
print {$output_file} render_nodes($document, 0)
    or die "Fehler beim Schreiben nach '$output_path': $!\n";
close $output_file
    or die "Fehler beim Schließen von '$output_path': $!\n";
