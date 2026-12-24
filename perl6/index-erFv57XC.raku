#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c2cb75c1bd02ca1951c37a9bca371da3d2eb774820f6b95193621bb0d803e156", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "perl6"}
# index-erFv57XC.css — portiert nach perl6
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

class CSSNode {
    has Str $.kind;
    has Str $.head;
    has @.declarations;
    has @.children;
}

sub scan-header(Str:D $css, Int:D $start --> List) {
    my $i = $start;
    my $buffer = '';
    my $round = 0;
    my $square = 0;
    my $quote = '';
    my $escaped = False;

    while $i < $css.chars {
        my $char = $css.substr($i, 1);

        if $quote ne '' {
            $buffer ~= $char;
            if $escaped {
                $escaped = False;
            } elsif $char eq '\\' {
                $escaped = True;
            } elsif $char eq $quote {
                $quote = '';
            }
            $i++;
            next;
        }

        if $char eq '"' || $char eq "'" {
            $quote = $char;
            $buffer ~= $char;
            $i++;
            next;
        }

        if $char eq '(' {
            $round++;
        } elsif $char eq ')' {
            $round-- if $round > 0;
        } elsif $char eq '[' {
            $square++;
        } elsif $char eq ']' {
            $square-- if $square > 0;
        } elsif $round == 0 && $square == 0
            && ($char eq '{' || $char eq '}' || $char eq ';') {
            return ($buffer, $char, $i + 1);
        }

        $buffer ~= $char;
        $i++;
    }

    return ($buffer, '', $i);
}

sub extract-block(Str:D $css, Int:D $start --> List) {
    my $i = $start;
    my $depth = 1;
    my $buffer = '';
    my $quote = '';
    my $escaped = False;

    while $i < $css.chars {
        my $char = $css.substr($i, 1);

        if $quote ne '' {
            $buffer ~= $char;
            if $escaped {
                $escaped = False;
            } elsif $char eq '\\' {
                $escaped = True;
            } elsif $char eq $quote {
                $quote = '';
            }
            $i++;
            next;
        }

        if $char eq '"' || $char eq "'" {
            $quote = $char;
            $buffer ~= $char;
            $i++;
            next;
        }

        if $char eq '{' {
            $depth++;
            $buffer ~= $char;
        } elsif $char eq '}' {
            $depth--;
            if $depth == 0 {
                return ($buffer, $i + 1);
            }
            $buffer ~= $char;
        } else {
            $buffer ~= $char;
        }

        $i++;
    }

    die "Unclosed CSS block";
}

sub split-declarations(Str:D $body --> Array) {
    my @declarations;
    my $buffer = '';
    my $round = 0;
    my $square = 0;
    my $quote = '';
    my $escaped = False;

    for $body.comb -> $char {
        if $quote ne '' {
            $buffer ~= $char;
            if $escaped {
                $escaped = False;
            } elsif $char eq '\\' {
                $escaped = True;
            } elsif $char eq $quote {
                $quote = '';
            }
            next;
        }

        if $char eq '"' || $char eq "'" {
            $quote = $char;
            $buffer ~= $char;
            next;
        }

        if $char eq '(' {
            $round++;
        } elsif $char eq ')' {
            $round-- if $round > 0;
        } elsif $char eq '[' {
            $square++;
        } elsif $char eq ']' {
            $square-- if $square > 0;
        }

        if $char eq ';' && $round == 0 && $square == 0 {
            my $declaration = $buffer.trim;
            @declarations.push($declaration) if $declaration ne '';
            $buffer = '';
        } else {
            $buffer ~= $char;
        }
    }

    my $last = $buffer.trim;
    @declarations.push($last) if $last ne '';
    return @declarations.Array;
}

sub parse-rules(Str:D $css, Int:D $position is rw, Bool :$nested = False --> Array) {
    my @nodes;

    while $position < $css.chars {
        while $position < $css.chars
            && $css.substr($position, 1) ~~ /\s/ {
            $position++;
        }

        last if $position >= $css.chars;

        if $css.substr($position, 1) eq '}' {
            $position++;
            last if $nested;
            next;
        }

        my ($head, $delimiter, $next-position) =
            scan-header($css, $position);
        $position = $next-position;
        $head = $head.trim;

        if $delimiter eq ';' {
            @nodes.push(CSSNode.new(
                :kind<statement>,
                :$head
            ));
        } elsif $delimiter eq '{' {
            if $head.starts-with('@') {
                my @children = parse-rules($css, $position, :nested);
                @nodes.push(CSSNode.new(
                    :kind<container>,
                    :$head,
                    :@children
                ));
            } else {
                my ($body, $after-block) = extract-block($css, $position);
                $position = $after-block;
                my @declarations = split-declarations($body);
                @nodes.push(CSSNode.new(
                    :kind<rule>,
                    :$head,
                    :@declarations
                ));
            }
        } else {
            my $trailing = $head.trim;
            @nodes.push(CSSNode.new(
                :kind<statement>,
                :head($trailing)
            )) if $trailing ne '';
            last;
        }
    }

    return @nodes.Array;
}

sub render-node(CSSNode:D $node --> Str) {
    given $node.kind {
        when 'statement' {
            $node.head ~ ';'
        }
        when 'rule' {
            $node.head ~ '{' ~ $node.declarations.join(';') ~ '}'
        }
        when 'container' {
            $node.head ~ '{' ~ render-all($node.children) ~ '}'
        }
        default {
            die "Unknown CSS node type: {$node.kind}";
        }
    }
}

sub render-all(@nodes --> Str) {
    @nodes.map({ render-node($_) }).join("\n")
}

die "Usage: raku stylesheet.raku OUTPUT.css [SOURCE.css]"
    unless @*ARGS.elems >= 1;

my $output-path = @*ARGS[0];
my $source-path = @*ARGS[1] // 'index-erFv57XC.css';

my $source = $source-path.IO.slurp;
my $position = 0;
my @stylesheet = parse-rules($source, $position);
my $generated-css = render-all(@stylesheet) ~ "\n";

spurt $output-path, $generated-css;
