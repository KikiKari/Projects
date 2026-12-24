#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "fb8cd6e92d3925fe6d74929f5fcf8aa7bc9f1b58b17d660440dc36d3915d7b60", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "perl6"}
# tree_fallback.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Fallback tree generator for when the `tree` binary is unavailable.
#
# Produces output similar to `tree -a -L <depth>` and writes it to
# important/openclaw-tree.txt with a timestamp header.

my constant WORKSPACE = IO::Path.new("/workspace");
my constant DEPTH = 6;
my constant SKIP = set(<.git node_modules __pycache__ venv .cache .npm .local>);
my constant OUT = IO::Path.new("/workspace/important/openclaw-tree.txt");

sub walk(IO::Path $path, Str $prefix = "", Int $depth = 0) {
    my @lines;

    return @lines if $depth >= DEPTH;

    my @entries;
    try {
        @entries = $path.dir;
    }

    @entries = @entries.grep({ !SKIP{$_.basename} }).sort(-> $a, $b {
        my $directory-order = ($b.d.Int <=> $a.d.Int);
        $directory-order || ($a.basename cmp $b.basename)
    });

    for @entries.kv -> $i, $entry {
        my $last = $i == @entries.elems - 1;
        my $connector = $last ?? "└── " !! "├── ";
        my $is-directory = $entry.d;
        my $suffix = $is-directory ?? "/" !! "";

        @lines.push($prefix ~ $connector ~ $entry.basename ~ $suffix);

        if $is-directory && !$entry.l {
            my $extension = $last ?? "    " !! "│   ";
            @lines.append(walk($entry, $prefix ~ $extension, $depth + 1));
        }
    }

    return @lines;
}

sub main() {
    my @lines = WORKSPACE.Str;
    @lines.append(walk(WORKSPACE));

    my $body = @lines.join("\n") ~ "\n";

    my $now = DateTime.now;
    my $microseconds = (($now.posix - $now.posix.floor) * 1_000_000).Int;
    my $timestamp = sprintf(
        "%04d-%02d-%02dT%02d:%02d:%02d",
        $now.year, $now.month, $now.day,
        $now.hour, $now.minute, $now.second
    );
    $timestamp ~= sprintf(".%06d", $microseconds) if $microseconds;

    my $header =
        "# OpenClaw Workspace Tree\n" ~
        "# Generiert: $timestamp\n" ~
        "# Fallback (tree binary nicht verfuegbar), Tiefe {DEPTH}\n" ~
        "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";

    OUT.parent.mkdir(:parents);
    OUT.spurt($header ~ $body);

    say "openclaw-tree.txt aktualisiert (Fallback): {OUT} ({@lines.elems} Eintraege)";
}

main();
