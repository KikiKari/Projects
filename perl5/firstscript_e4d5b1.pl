#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "a5a41e61e7460e78ff85dc198fef9d70cd83f9b795b8885ed07535dac7a1f121", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "perl5"}
# firstscript.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

my $outfile = shift @ARGV;
if (!defined $outfile) {
    die "Usage: $0 <ausgabedatei>\n";
}

# Kommentare des Originaldokuments
my @header_comments = (
    'abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"}',
    'firstscript.html — portiert nach css',
    'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html',
    'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html',
    'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py',
);

# Regeln als Liste von [Selektor, [ [Eigenschaft, Wert], ... ] ]
my @rules = (
    [ 'body', [
        ['margin', '0'],
        ['padding', '0'],
        ['font-family', 'sans-serif'],
    ] ],
    [ '.header-wrapper', [
        ['role', 'banner'],
    ] ],
    [ '.header', [
        ['display', 'flex'],
        ['justify-content', 'space-between'],
        ['align-items', 'center'],
        ['padding', '10px'],
    ] ],
    [ '.headertitle a', [
        ['text-decoration', 'none'],
        ['color', 'inherit'],
    ] ],
    [ '.rel', [
        ['role', 'navigation'],
        ['aria-label', 'related navigation'],
    ] ],
    [ '.content-wrapper', [
        ['display', 'flex'],
    ] ],
    [ '.content', [
        ['display', 'flex'],
    ] ],
    [ '.sidebar', [
        ['width', '250px'],
        ['padding', '20px'],
    ] ],
    [ '.sidebar h3', [
        ['margin-top', '1.5em'],
    ] ],
    [ '.sidebar ul', [
        ['list-style-type', 'none'],
        ['padding-left', '0'],
    ] ],
    [ '.sidebar li', [
        ['margin-bottom', '5px'],
    ] ],
    [ '.sidebar .toctree-l1 a', [
        ['text-decoration', 'none'],
    ] ],
    [ '.sidebar .toctree-l1.current a', [
        ['font-weight', 'bold'],
    ] ],
    [ '.sidebar .caption', [
        ['role', 'heading'],
        ['font-weight', 'bold'],
        ['margin-top', '20px'],
    ] ],
    [ '.search', [
        ['margin-top', '10px'],
    ] ],
    [ '.search input[type="text"]', [
        ['width', '100%'],
        ['box-sizing', 'border-box'],
    ] ],
    [ '.document', [
        ['flex-grow', '1'],
        ['padding', '20px'],
    ] ],
    [ '.documentwrapper', [
        ['display', 'flex'],
    ] ],
    [ '.bodywrapper', [
        ['flex-grow', '1'],
    ] ],
    [ '.body', [
        ['role', 'main'],
    ] ],
    [ '.section', [
        ['margin-bottom', '30px'],
    ] ],
    [ '.section h1', [
        ['border-bottom', '1px solid #ccc'],
        ['padding-bottom', '10px'],
    ] ],
    [ '.highlight-default', [
        ['background-color', '#f5f5f5'],
        ['padding', '10px'],
        ['overflow-x', 'auto'],
    ] ],
    [ '.highlight pre', [
        ['margin', '0'],
        ['white-space', 'pre'],
    ] ],
    [ '.footer-wrapper', [
        ['clear', 'both'],
    ] ],
    [ '.footer', [
        ['display', 'flex'],
        ['justify-content', 'space-between'],
        ['align-items', 'center'],
        ['padding', '10px'],
        ['border-top', '1px solid #ccc'],
    ] ],
    [ '.footer .left', [
        ['flex', '1'],
    ] ],
    [ '.footer .right', [
        ['flex', '1'],
        ['text-align', 'right'],
    ] ],
    [ '.clearer', [
        ['clear', 'both'],
    ] ],
);

# CSS-Text erzeugen
my $css = '';

for my $comment (@header_comments) {
    $css .= "/* $comment */\n";
}
$css .= "\n";

for my $rule (@rules) {
    my ($selector, $declarations) = @$rule;
    $css .= "$selector {\n";
    for my $decl (@$declarations) {
        my ($prop, $value) = @$decl;
        $css .= "  $prop: $value;\n";
    }
    $css .= "}\n\n";
}

# In Datei schreiben
open my $fh, '>:encoding(UTF-8)', $outfile
    or die "Kann $outfile nicht schreiben: $!\n";
print $fh $css;
close $fh
    or die "Kann $outfile nicht schließen: $!\n";
