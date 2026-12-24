#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "5d8c4d30d8451459b23ee2022ee8ac27c23b3119e38a5e1033788afe422dad38", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "perl6"}
# index.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

sub comment(Str:D $text) {
    %(kind => 'comment', text => $text)
}

sub css-rule(Str:D $selector, Array:D $declarations) {
    %(kind => 'rule', selector => $selector, declarations => $declarations)
}

sub media-rule(Str:D $condition, Array:D $children) {
    %(kind => 'media', condition => $condition, children => $children)
}

sub render-node($node, Int:D $level = 0) {
    my $indent = '  ' x $level;

    given $node<kind> {
        when 'comment' {
            "{$indent}/* {$node<text>} */"
        }
        when 'rule' {
            my @lines = $node<declarations>.map({
                "{$indent}  {.[0]}: {.[1]};"
            });
            "{$indent}{$node<selector>} \{\n" ~ @lines.join("\n") ~ "\n{$indent}}"
        }
        when 'media' {
            my @children = $node<children>.map({ render-node($_, $level + 1) });
            "{$indent}\@media {$node<condition>} \{\n" ~ @children.join("\n\n") ~ "\n{$indent}}"
        }
        default {
            die "Unbekannter CSS-Knotentyp: {$node<kind>}";
        }
    }
}

my @nodes;

@nodes.push(comment('abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}'));
@nodes.push(comment('index.html — portiert nach css'));
@nodes.push(comment('Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html'));
@nodes.push(comment('auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html'));
@nodes.push(comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'));
@nodes.push(comment('Allgemeine Stilrichtlinien'));

@nodes.push(css-rule('body', [
    ['font-family', 'Arial, sans-serif'],
    ['margin', '0'],
    ['padding', '0'],
    ['background-color', '#f8f8f8'],
    ['color', '#333'],
]));

@nodes.push(comment('Header-Bereich'));
@nodes.push(css-rule('.header-wrapper', [
    ['background-color', '#333'],
    ['color', 'white'],
    ['padding', '10px 20px'],
    ['box-shadow', '0 2px 4px rgba(0,0,0,0.1)'],
]));
@nodes.push(css-rule('.header', [
    ['display', 'flex'],
    ['justify-content', 'space-between'],
    ['align-items', 'center'],
    ['max-width', '1200px'],
    ['margin', '0 auto'],
]));
@nodes.push(css-rule('.headertitle a', [
    ['color', 'white'],
    ['text-decoration', 'none'],
    ['font-size', '1.5em'],
    ['font-weight', 'bold'],
]));
@nodes.push(css-rule('.rel a', [
    ['color', 'white'],
    ['text-decoration', 'none'],
    ['padding', '5px 10px'],
    ['border', '1px solid #555'],
    ['border-radius', '3px'],
    ['transition', 'background-color 0.3s'],
]));
@nodes.push(css-rule('.rel a:hover', [
    ['background-color', '#555'],
]));

@nodes.push(comment('Hauptinhalt'));
@nodes.push(css-rule('.content-wrapper', [
    ['max-width', '1200px'],
    ['margin', '20px auto'],
    ['padding', '0 20px'],
    ['display', 'flex'],
    ['gap', '20px'],
]));

@nodes.push(comment('Sidebar'));
@nodes.push(css-rule('.sidebar', [
    ['width', '250px'],
    ['background-color', '#fff'],
    ['padding', '15px'],
    ['border-radius', '5px'],
    ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
    ['height', 'fit-content'],
]));
@nodes.push(css-rule('.sidebar h3', [
    ['margin-top', '0'],
    ['color', '#333'],
    ['border-bottom', '1px solid #eee'],
    ['padding-bottom', '5px'],
]));
@nodes.push(css-rule('.sidebar ul', [
    ['list-style-type', 'none'],
    ['padding-left', '0'],
]));
@nodes.push(css-rule('.sidebar li', [
    ['margin', '5px 0'],
]));
@nodes.push(css-rule('.sidebar a', [
    ['text-decoration', 'none'],
    ['color', '#0066cc'],
]));
@nodes.push(css-rule('.sidebar a:hover', [
    ['text-decoration', 'underline'],
]));
@nodes.push(css-rule('.sidebar .caption', [
    ['font-weight', 'bold'],
    ['margin-top', '20px'],
]));

@nodes.push(comment('Dokumentenbereich'));
@nodes.push(css-rule('.document', [
    ['flex', '1'],
    ['background-color', '#fff'],
    ['padding', '20px'],
    ['border-radius', '5px'],
    ['box-shadow', '0 1px 3px rgba(0,0,0,0.1)'],
]));
@nodes.push(css-rule('.document h1, .document h2, .document h3', [
    ['color', '#333'],
]));
@nodes.push(css-rule('.document p', [
    ['line-height', '1.6'],
]));
@nodes.push(css-rule('.document ul', [
    ['line-height', '1.6'],
]));
@nodes.push(css-rule('.document a', [
    ['color', '#0066cc'],
    ['text-decoration', 'none'],
]));
@nodes.push(css-rule('.document a:hover', [
    ['text-decoration', 'underline'],
]));
@nodes.push(css-rule('.document .headerlink', [
    ['visibility', 'hidden'],
    ['font-size', '0.8em'],
    ['margin-left', '5px'],
]));
@nodes.push(css-rule('.document h1:hover .headerlink, .document h2:hover .headerlink, .document h3:hover .headerlink', [
    ['visibility', 'visible'],
]));

@nodes.push(comment('Suchbereich in der Sidebar'));
@nodes.push(css-rule('.sidebar .search', [
    ['margin-top', '20px'],
]));
@nodes.push(css-rule('.sidebar .search input[type="text"]', [
    ['width', '100%'],
    ['padding', '8px'],
    ['margin-top', '5px'],
    ['box-sizing', 'border-box'],
    ['border', '1px solid #ccc'],
    ['border-radius', '3px'],
]));
@nodes.push(css-rule('.sidebar .search input[type="submit"]', [
    ['width', '100%'],
    ['padding', '8px'],
    ['margin-top', '10px'],
    ['background-color', '#0066cc'],
    ['color', 'white'],
    ['border', 'none'],
    ['border-radius', '3px'],
    ['cursor', 'pointer'],
]));
@nodes.push(css-rule('.sidebar .search input[type="submit"]:hover', [
    ['background-color', '#0052a3'],
]));

@nodes.push(comment('Footer-Bereich'));
@nodes.push(css-rule('.footer-wrapper', [
    ['background-color', '#333'],
    ['color', 'white'],
    ['padding', '20px 0'],
    ['margin-top', '40px'],
]));
@nodes.push(css-rule('.footer', [
    ['max-width', '1200px'],
    ['margin', '0 auto'],
    ['padding', '0 20px'],
    ['display', 'flex'],
    ['justify-content', 'space-between'],
    ['align-items', 'center'],
]));
@nodes.push(css-rule('.footer a', [
    ['color', 'white'],
    ['text-decoration', 'none'],
]));
@nodes.push(css-rule('.footer a:hover', [
    ['text-decoration', 'underline'],
]));

@nodes.push(comment('Responsive Design'));
@nodes.push(media-rule('(max-width: 768px)', [
    css-rule('.content-wrapper', [
        ['flex-direction', 'column'],
    ]),
    css-rule('.sidebar', [
        ['width', '100%'],
    ]),
    css-rule('.header', [
        ['flex-direction', 'column'],
        ['text-align', 'center'],
    ]),
    css-rule('.rel', [
        ['margin-top', '10px'],
    ]),
]));

die "Verwendung: {$*PROGRAM-NAME} AUSGABEDATEI\n" unless @*ARGS.elems == 1;

my $css = @nodes.map({ render-node($_) }).join("\n\n") ~ "\n";
@*ARGS[0].IO.spurt($css);
