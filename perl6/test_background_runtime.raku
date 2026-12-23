#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "a767bafd701277d47f9bbec0ad049a71f2cfe11b6fad2bb117d72b0e4bf6ac87", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "perl6"}
# test_background_runtime.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

my $directory = $*PROGRAM-NAME.IO.absolute.parent;
my $source = $directory.child('test_background_runtime.cjs');

unless $source.f {
    note "Cannot find the companion test_background_runtime.cjs: {$source}";
    exit 1;
}

my $node = %*ENV<NODE> // 'node';
my $process = run $node, '--test', $source.Str;
exit $process.exitcode // 1;
