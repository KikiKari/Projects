#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "37fc98c422b9d81d924f3e190a7b1b700cd3821648dfcd7689b95c5d1006a715", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "perl5"}
# test_native_peak_limiter.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Spec;
use FindBin;
use IO::Select;
use IPC::Open3;
use Symbol qw(gensym);
use Fcntl qw(F_GETFL F_SETFL O_NONBLOCK);
use Errno qw(EAGAIN EINTR);

my $executable = shift @ARGV;
die "Pass compiled mobile/shared/native/limiter_trace.c executable\n"
    unless defined($executable) && length($executable);

my $module_path = abs_path(
    File::Spec->catfile($FindBin::Bin, '..', 'browser-extension', 'content-core.js')
);
die "Could not locate ../browser-extension/content-core.js\n"
    unless defined $module_path;

my $bridge = <<'NODE';
"use strict";
const { createPeakLimiter } = require(process.argv[1]);
const rate = Number(process.argv[2]);
const channels = Number(process.argv[3]);
const enabled = process.argv[4] === "1";
const strength = Number(process.argv[5]);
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

const expected = Buffer.alloc(wire.length);
for (let start = 0; start < count; start += 127) {
  const size = Math.min(127, count - start);
  const block = input.map(channel =>
    Float32Array.from({ length: size }, (_, i) => channel[start + i] ?? 0)
  );
  const output = input.map(() => new Float32Array(size));
  kernel.process(block, output, enabled, strength);
  for (let i = 0; i < size; i++) {
    for (let c = 0; c < channels; c++) {
      expected.writeFloatLE(
        output[c][i],
        ((start + i) * channels + c) * 4
      );
    }
  }
}

process.stdout.write(Buffer.concat([wire, expected]));
NODE

sub run_command {
    my ($command, $args, $input) = @_;

    my $stderr = gensym;
    my ($stdin, $stdout);
    my $pid = eval { open3($stdin, $stdout, $stderr, $command, @$args) };
    die "Could not run $command: $@\n" unless defined $pid;

    binmode $stdin;
    binmode $stdout;
    binmode $stderr;

    for my $fh ($stdin, $stdout, $stderr) {
        my $flags = fcntl($fh, F_GETFL, 0);
        die "fcntl failed: $!\n" unless defined $flags;
        fcntl($fh, F_SETFL, $flags | O_NONBLOCK)
            or die "fcntl failed: $!\n";
    }

    my $reader = IO::Select->new($stdout, $stderr);
    my $writer = IO::Select->new($stdin);
    my $offset = 0;
    my $output = '';
    my $error_output = '';

    if (!length $input) {
        close $stdin;
        $writer->remove($stdin);
    }

    while ($reader->count) {
        my @readable = $reader->can_read;
        my @writable = $writer->can_write;

        for my $fh (@writable) {
            my $remaining = length($input) - $offset;
            if ($remaining <= 0) {
                close $stdin;
                $writer->remove($stdin);
                next;
            }

            my $written = syswrite(
                $stdin,
                $input,
                $remaining > 65536 ? 65536 : $remaining,
                $offset
            );
            if (defined $written) {
                $offset += $written;
                if ($offset >= length($input)) {
                    close $stdin;
                    $writer->remove($stdin);
                }
            } elsif ($! != EAGAIN && $! != EINTR) {
                die "Could not write to $command: $!\n";
            }
        }

        for my $fh (@readable) {
            my $buffer = '';
            my $read = sysread($fh, $buffer, 65536);
            if (defined $read) {
                if ($read == 0) {
                    $reader->remove($fh);
                    close $fh;
                } elsif (fileno($fh) == fileno($stdout)) {
                    $output .= $buffer;
                } else {
                    $error_output .= $buffer;
                }
            } elsif ($! != EAGAIN && $! != EINTR) {
                die "Could not read from $command: $!\n";
            }
        }
    }

    if ($writer->count) {
        close $stdin;
        $writer->remove($stdin);
    }

    waitpid($pid, 0);
    my $status = $? == -1 ? undef : ($? & 127) ? 128 + ($? & 127) : ($? >> 8);

    return ($status, $output, $error_output);
}

my $cases = 0;

for my $rate (44100, 48000, 96000) {
    for my $channels (1, 2, 6) {
        for my $configuration ([0, 100], [1, 25], [1, 75], [1, 100]) {
            my ($enabled, $strength) = @$configuration;

            my ($bridge_status, $payload, $bridge_stderr) = run_command(
                'node',
                ['-e', $bridge, $module_path, $rate, $channels, $enabled, $strength],
                ''
            );
            die "JavaScript reference process failed: $bridge_stderr\n"
                unless defined($bridge_status) && $bridge_status == 0;

            my $frames = int($rate * 0.25 + 0.5);
            my $count = length($payload) / 8;
            die "Invalid JavaScript reference output length\n"
                unless length($payload) % 8 == 0;

            my $wire_length = $count * 4;
            my $wire = substr($payload, 0, $wire_length);
            my $expected = substr($payload, $wire_length);
            die "Invalid JavaScript reference output length\n"
                unless length($wire) == length($expected)
                    && $count * 2 == $frames * $channels + ($count * 2 - $frames * $channels);

            my ($status, $rendered, $stderr) = run_command(
                $executable,
                [$rate, $channels, $enabled, $strength],
                $wire
            );
            die(($stderr || "native limiter exited unsuccessfully\n"))
                unless defined($status) && $status == 0;
            die "Native output length mismatch\n"
                unless length($rendered) == length($wire);

            my $max_error = 0;
            for (my $offset = 0; $offset < length($wire); $offset += 4) {
                my $actual = unpack('f<', substr($rendered, $offset, 4));
                my $reference = unpack('f<', substr($expected, $offset, 4));

                die "Native output contains a non-finite value\n"
                    if $actual != $actual || abs($actual) > 3.402823466e+38;

                my $error = abs($actual - $reference);
                $max_error = $error if $error > $max_error;
            }

            die "$rate/$channels/$enabled/$strength: $max_error\n"
                if $max_error > 1e-7;

            $cases++;
        }
    }
}

print "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n";
