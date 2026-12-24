#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "2a46c435bf36ae6989dd74a517c7721a96a34212eabfa300b67840ac3611757f", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "perl5"}
# test_native_peak_limiter.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use File::Spec;
use File::Temp qw(tempdir);
use FindBin qw($Bin);
use POSIX qw(isfinite);

my $executable = shift @ARGV;
die "Pass compiled mobile/shared/native/limiter_trace.c executable\n"
  unless defined $executable && length $executable;

my $core_path = File::Spec->rel2abs(
    File::Spec->catfile($Bin, '..', 'browser-extension', 'content-core.js')
);

my $node_reference = <<'JS';
"use strict";
const fs = require("node:fs");
const { createPeakLimiter } = require(process.argv[1]);
const [rateArg, channelsArg, enabledArg, strengthArg, inputPath] = process.argv.slice(2);
const rate = Number(rateArg);
const channels = Number(channelsArg);
const enabled = enabledArg === "1";
const strength = Number(strengthArg);
const frames = Math.round(rate * 0.25);
const input = Array.from({ length: channels }, (_, c) =>
  Float32Array.from({ length: frames }, (_, i) => {
    if (i === 5 || i === 129) return c % 2 ? -0.95 : 0.95;
    if (i === 300) return NaN;
    if (i === 301) return Infinity;
    return (c + 1) / channels *
      Math.sin(i * 2 * Math.PI * (i < 2000 ? 8000 : 220) / rate) *
      (i < 2000 ? 0.9 : 0.01);
  })
);
const kernel = createPeakLimiter(rate);
const count = frames + kernel.delaySamples;
const wire = Buffer.alloc(count * channels * 4);
for (let i = 0; i < count; i++) {
  for (let c = 0; c < channels; c++) {
    wire.writeFloatLE(input[c][i] ?? 0, (i * channels + c) * 4);
  }
}
fs.writeFileSync(inputPath, wire);

const rendered = Buffer.alloc(wire.length);
for (let start = 0; start < count; start += 127) {
  const size = Math.min(127, count - start);
  const block = input.map(channel =>
    Float32Array.from({ length: size }, (_, i) => channel[start + i] ?? 0)
  );
  const output = input.map(() => new Float32Array(size));
  kernel.process(block, output, enabled, strength);
  for (let i = 0; i < size; i++) {
    for (let c = 0; c < channels; c++) {
      rendered.writeFloatLE(output[c][i], ((start + i) * channels + c) * 4);
    }
  }
}
process.stdout.write(rendered);
JS

sub run_to_file {
    my ($stdin_path, $stdout_path, $stderr_path, @command) = @_;

    my $pid = fork();
    die "fork failed: $!\n" unless defined $pid;

    if ($pid == 0) {
        open STDIN,  '<', $stdin_path  or die "Cannot open input: $!\n";
        open STDOUT, '>', $stdout_path or die "Cannot open output: $!\n";
        open STDERR, '>', $stderr_path or die "Cannot open stderr: $!\n";
        exec { $command[0] } @command;
        die "Cannot execute $command[0]: $!\n";
    }

    waitpid($pid, 0);
    return $?;
}

sub slurp_file {
    my ($path) = @_;
    open my $fh, '<', $path or die "Cannot read $path: $!\n";
    binmode $fh;
    local $/;
    my $contents = <$fh>;
    close $fh;
    return defined $contents ? $contents : '';
}

my $temp_dir = tempdir(CLEANUP => 1);
my $devnull = File::Spec->devnull;
my $cases = 0;

for my $rate (44100, 48000, 96000) {
    for my $channels (1, 2, 6) {
        for my $config ([0, 100], [1, 25], [1, 75], [1, 100]) {
            my ($enabled, $strength) = @$config;
            my $suffix = join '_', $rate, $channels, $enabled, $strength;
            my $input_path = File::Spec->catfile($temp_dir, "input_$suffix.bin");
            my $reference_path = File::Spec->catfile($temp_dir, "reference_$suffix.bin");
            my $native_path = File::Spec->catfile($temp_dir, "native_$suffix.bin");
            my $reference_stderr = File::Spec->catfile($temp_dir, "reference_$suffix.err");
            my $native_stderr = File::Spec->catfile($temp_dir, "native_$suffix.err");

            my $reference_status = run_to_file(
                $devnull,
                $reference_path,
                $reference_stderr,
                'node',
                '-e',
                $node_reference,
                $core_path,
                $rate,
                $channels,
                $enabled,
                $strength,
                $input_path,
            );
            if ($reference_status != 0) {
                my $stderr = slurp_file($reference_stderr);
                die "JavaScript reference failed: $stderr";
            }

            my $native_status = run_to_file(
                $input_path,
                $native_path,
                $native_stderr,
                $executable,
                $rate,
                $channels,
                $enabled,
                $strength,
            );
            if ($native_status != 0) {
                my $stderr = slurp_file($native_stderr);
                my $exit = $native_status >> 8;
                die "Native limiter exited with status $exit: $stderr";
            }

            my $reference = slurp_file($reference_path);
            my $native = slurp_file($native_path);
            die "Native output length mismatch for $rate/$channels/$enabled/$strength\n"
              unless length($native) == length($reference);

            my $max_error = 0;
            for (my $offset = 0; $offset < length($reference); $offset += 4) {
                my $actual = unpack('f<', substr($native, $offset, 4));
                my $expected = unpack('f<', substr($reference, $offset, 4));

                die "Non-finite native output for $rate/$channels/$enabled/$strength\n"
                  unless isfinite($actual);

                my $error = abs($actual - $expected);
                $max_error = $error if $error > $max_error;
            }

            die "$rate/$channels/$enabled/$strength: $max_error\n"
              if $max_error > 1e-7;

            $cases++;
        }
    }
}

print "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n";
