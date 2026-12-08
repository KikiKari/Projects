#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "a0bf43bea0a8451b3054c41ccec93003dcab91112cab78a5545b4e525550d6ed", "source_sha256": "08fdd65a33a6ec90261b4ce48be82ca8338400da1b321dfc70a57bedabfa45aa", "target_language": "perl6"}
# App.css — portiert nach perl6
# Quelle: css, OpenClaw@main:src/App.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

use v6;

# Jede Regel besteht aus einer Liste von Selektoren und einer Liste von
# Deklarationen. Ein Deklarationswert ist eine Liste von Zeilen, damit
# mehrzeilige Werte (z. B. mehrere Hintergrund-Gradienten) erhalten bleiben.

my @rules = (
    {
        selectors    => [':root'],
        declarations => [
            { property => 'color-scheme', value => ['dark'] },
            { property => 'font-family',  value => ['Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'] },
            { property => 'background',   value => ['#0b1020'] },
            { property => 'color',        value => ['#eef2ff'] },
        ],
    },
    {
        selectors    => ['*'],
        declarations => [
            { property => 'box-sizing', value => ['border-box'] },
        ],
    },
    {
        selectors    => ['body'],
        declarations => [
            { property => 'margin',     value => ['0'] },
            { property => 'min-width',  value => ['320px'] },
            { property => 'min-height', value => ['100vh'] },
            {
                property => 'background',
                value    => [
                    'radial-gradient(circle at 20% 20%, rgba(56, 189, 248, 0.22), transparent 30rem)',
                    'radial-gradient(circle at 80% 10%, rgba(168, 85, 247, 0.2), transparent 28rem)',
                    'linear-gradient(135deg, #050816 0%, #111827 55%, #172033 100%)',
                ],
            },
        ],
    },
    {
        selectors    => ['.page-shell'],
        declarations => [
            { property => 'min-height', value => ['100vh'] },
            { property => 'display',    value => ['grid'] },
            { property => 'place-items', value => ['center'] },
            { property => 'padding',    value => ['2rem'] },
        ],
    },
    {
        selectors    => ['.hero-card'],
        declarations => [
            { property => 'width',           value => ['min(100%, 56rem)'] },
            { property => 'padding',         value => ['clamp(2rem, 6vw, 4.5rem)'] },
            { property => 'border',          value => ['1px solid rgba(148, 163, 184, 0.28)'] },
            { property => 'border-radius',   value => ['2rem'] },
            { property => 'background',      value => ['rgba(15, 23, 42, 0.72)'] },
            { property => 'box-shadow',      value => ['0 2rem 6rem rgba(0, 0, 0, 0.35)'] },
            { property => 'backdrop-filter', value => ['blur(18px)'] },
        ],
    },
    {
        selectors    => ['.eyebrow'],
        declarations => [
            { property => 'margin',           value => ['0 0 1rem'] },
            { property => 'color',            value => ['#67e8f9'] },
            { property => 'font-size',        value => ['0.8rem'] },
            { property => 'font-weight',      value => ['700'] },
            { property => 'letter-spacing',   value => ['0.18em'] },
            { property => 'text-transform',   value => ['uppercase'] },
        ],
    },
    {
        selectors    => ['h1'],
        declarations => [
            { property => 'margin',         value => ['0'] },
            { property => 'max-width',      value => ['12ch'] },
            { property => 'font-size',      value => ['clamp(2.75rem, 8vw, 6rem)'] },
            { property => 'line-height',    value => ['0.95'] },
            { property => 'letter-spacing', value => ['-0.06em'] },
        ],
    },
    {
        selectors    => ['.lead'],
        declarations => [
            { property => 'margin',      value => ['1.5rem 0 0'] },
            { property => 'max-width',   value => ['42rem'] },
            { property => 'color',       value => ['#cbd5e1'] },
            { property => 'font-size',   value => ['clamp(1.05rem, 2vw, 1.35rem)'] },
            { property => 'line-height', value => ['1.65'] },
        ],
    },
    {
        selectors    => ['.link-grid'],
        declarations => [
            { property => 'display',    value => ['grid'] },
            { property => 'gap',        value => ['0.85rem'] },
            { property => 'margin-top', value => ['2rem'] },
        ],
    },
    {
        selectors    => ['.link-grid a'],
        declarations => [
            { property => 'display',         value => ['flex'] },
            { property => 'align-items',     value => ['center'] },
            { property => 'justify-content', value => ['space-between'] },
            { property => 'gap',             value => ['1rem'] },
            { property => 'padding',         value => ['1rem 1.15rem'] },
            { property => 'border',          value => ['1px solid rgba(148, 163, 184, 0.25)'] },
            { property => 'border-radius',   value => ['1rem'] },
            { property => 'color',           value => ['#f8fafc'] },
            { property => 'text-decoration', value => ['none'] },
            { property => 'background',      value => ['rgba(255, 255, 255, 0.06)'] },
        ],
    },
    {
        selectors    => ['.link-grid a:hover', '.link-grid a:focus-visible'],
        declarations => [
            { property => 'border-color', value => ['rgba(103, 232, 249, 0.75)'] },
            { property => 'outline',      value => ['none'] },
            { property => 'background',   value => ['rgba(103, 232, 249, 0.12)'] },
        ],
    },
);

# Erzeugt aus der Struktur den CSS-Text.
sub render-css(@rules --> Str) {
    my @blocks;

    for @rules -> %rule {
        my @lines;
        @lines.push(%rule<selectors>.join(",\n") ~ ' {');

        for %rule<declarations>.list -> %decl {
            my @value = %decl<value>.list;

            if @value.elems == 1 {
                @lines.push("  {%decl<property>}: {@value[0]};");
            }
            else {
                @lines.push("  {%decl<property>}:");
                for @value.kv -> $index, $line {
                    my $terminator = $index == @value.end ?? ';' !! ',';
                    @lines.push("    $line$terminator");
                }
            }
        }

        @lines.push('}');
        @blocks.push(@lines.join("\n"));
    }

    return @blocks.join("\n\n") ~ "\n";
}

my $target = @*ARGS[0] // 'App.css';
spurt $target, render-css(@rules);
