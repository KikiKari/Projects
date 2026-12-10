#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c5fe5fc960a9235c6aa3148b6ebfa1e386776ab3d6adc27431274120e75bd191", "source_sha256": "daf22c296c801d3d533083361cc59fbdc22e5bfe528aa4bad1973b54cc5448a4", "target_language": "perl6"}
# index.css — portiert nach perl6
# Quelle: css, OpenClaw@main:src/index.css
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

my @rules = (
    %(
        selector => 'body',
        declarations => [
            %( property => 'margin', value => ['0'] ),
            %(
                property => 'font-family',
                value => [
                    "-apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen',",
                    "'Ubuntu', 'Cantarell', 'Fira Sans', 'Droid Sans', 'Helvetica Neue',",
                    'sans-serif',
                ],
            ),
            %( property => '-webkit-font-smoothing', value => ['antialiased'] ),
            %( property => '-moz-osx-font-smoothing', value => ['grayscale'] ),
        ],
    ),
    %(
        selector => 'code',
        declarations => [
            %(
                property => 'font-family',
                value => [
                    "source-code-pro, Menlo, Monaco, Consolas, 'Courier New',",
                    'monospace',
                ],
            ),
        ],
    ),
);

sub render-css(@rules --> Str) {
    my @blocks;

    for @rules -> %rule {
        my @lines;
        @lines.push: %rule<selector> ~ ' {';

        for %rule<declarations>.list -> %decl {
            my @value-lines = %decl<value>.list;
            my $first = @value-lines.shift;

            @lines.push: '  ' ~ %decl<property> ~ ': ' ~ $first;

            for @value-lines -> $line {
                @lines.push: '    ' ~ $line;
            }

            @lines[*-1] = @lines[*-1] ~ ';';
        }

        @lines.push: '}';
        @blocks.push: @lines.join("\n");
    }

    return @blocks.join("\n\n") ~ "\n";
}

die "Usage: $*PROGRAM <output-file>\n" unless @*ARGS;
my $file = @*ARGS[0];

spurt $file, render-css(@rules);
