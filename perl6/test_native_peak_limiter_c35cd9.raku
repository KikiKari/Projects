#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6f41bb4fbc3d9a7f0ccce08628f3c0ecf535e673fe3662430c67332833520d8b", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "perl6"}
# test_native_peak_limiter.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

sub f32-bits(Num:D $value --> Int) {
    return 0x7fc00000 if $value != $value;

    my $sign = $value < 0 ?? 0x80000000 !! 0;
    my $x = abs($value);
    return $sign if $x == 0;

    my $exponent = floor(log($x) / log(2)).Int;
    my $scaled = $x / (2 ** $exponent);

    while $scaled < 1 {
        $exponent--;
        $scaled *= 2;
    }
    while $scaled >= 2 {
        $exponent++;
        $scaled /= 2;
    }

    my $raw-mantissa = ($scaled - 1) * 8388608;
    my $mantissa = floor($raw-mantissa).Int;
    my $fraction = $raw-mantissa - $mantissa;

    if $fraction > 0.5 || ($fraction == 0.5 && $mantissa % 2 == 1) {
        $mantissa++;
    }
    if $mantissa >= 8388608 {
        $mantissa = 0;
        $exponent++;
    }

    return $sign + (($exponent + 127) * 8388608) + $mantissa;
}

sub read-u32(Buf:D $buffer, Int:D $offset --> Int) {
    return $buffer[$offset]
        + ($buffer[$offset + 1] +< 8)
        + ($buffer[$offset + 2] +< 16)
        + ($buffer[$offset + 3] +< 24);
}

sub f32-from-buf(Buf:D $buffer, Int:D $offset --> Num) {
    my $bits = read-u32($buffer, $offset);
    my $sign = ($bits +& 0x80000000) ?? -1 !! 1;
    my $exponent = ($bits +> 23) +& 0xff;
    my $mantissa = $bits +& 0x7fffff;

    return NaN if $exponent == 255 && $mantissa != 0;
    return ($sign < 0 ?? -Inf !! Inf) if $exponent == 255;
    return $sign * ($mantissa / 8388608) * (2 ** -126) if $exponent == 0;

    return $sign * (1 + $mantissa / 8388608) * (2 ** ($exponent - 127));
}

sub run-binary(Str:D $command, @arguments, Buf:D $input --> List) {
    my $proc = Proc::Async.new($command, |@arguments);
    my Buf $stdout = Buf.new;
    my Buf $stderr = Buf.new;

    $proc.stdout(:bin).tap(-> $chunk { $stdout.append($chunk.list) });
    $proc.stderr(:bin).tap(-> $chunk { $stderr.append($chunk.list) });

    my $promise = $proc.start;
    $proc.write($input);
    $proc.close-stdin;
    my $status = await $promise;

    return ($status.exitcode, $stdout, $stderr);
}

die "Pass compiled mobile/shared/native/limiter_trace.c executable"
    unless @*ARGS.elems && @*ARGS[0].chars;

my $executable = @*ARGS[0];

my $reference-script = q:to/JS/;
"use strict";
const { createPeakLimiter } = require("../browser-extension/content-core.js");
const [rateArg, channelsArg, enabledArg, strengthArg] = process.argv.slice(1);
const rate = Number(rateArg);
const channels = Number(channelsArg);
const enabled = enabledArg === "1";
const strength = Number(strengthArg);
const wire = require("node:fs").readFileSync(0);
const kernel = createPeakLimiter(rate);
const count = wire.length / (channels * 4);
const frames = count - kernel.delaySamples;
const input = Array.from({ length: channels }, () => new Float32Array(frames));

for (let i = 0; i < frames; i++) {
  for (let c = 0; c < channels; c++) {
    input[c][i] = wire.readFloatLE((i * channels + c) * 4);
  }
}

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

my $cases = 0;

for 44100, 48000, 96000 -> $rate {
    for 1, 2, 6 -> $channels {
        for ( [False, 100], [True, 25], [True, 75], [True, 100] ) -> $case {
            my ($enabled, $strength) = $case.list;
            my $frames = floor($rate * 0.25 + 0.5).Int;

            my @input;
            for 0 ..^ $channels -> $c {
                my @channel;
                for 0 ..^ $frames -> $i {
                    my $sample;
                    if $i == 5 || $i == 129 {
                        $sample = $c % 2 ?? -0.95 !! 0.95;
                    } elsif $i == 300 {
                        $sample = NaN;
                    } elsif $i == 301 {
                        $sample = Inf;
                    } else {
                        $sample = (($c + 1) / $channels)
                            * sin($i * 2 * pi * ($i < 2000 ?? 8000 !! 220) / $rate)
                            * ($i < 2000 ?? 0.9 !! 0.01);
                    }
                    @channel.push(f32-bits($sample.Num));
                }
                @input.push(@channel);
            }

            my $node-input = Buf.new;
            for 0 ..^ $frames -> $i {
                for 0 ..^ $channels -> $c {
                    my $bits = @input[$c][$i];
                    for 0 ..^ 4 -> $byte {
                        $node-input.push(($bits +> (8 * $byte)) +& 0xff);
                    }
                }
            }

            my ($reference-status, $reference, $reference-error) =
                run-binary("node",
                    ["-e", $reference-script, $rate.Str, $channels.Str,
                     ($enabled ?? "1" !! "0"), $strength.Str],
                    $node-input);

            die "JavaScript reference exited with status $reference-status: "
                ~ $reference-error.decode("utf8")
                if $reference-status != 0;

            my $count = $reference.elems div ($channels * 4);
            my $native-input = Buf.new;
            $native-input.append($node-input.list);
            for $frames ..^ $count -> $i {
                for 0 ..^ $channels {
                    $native-input.append(0, 0, 0, 0);
                }
            }

            my ($native-status, $native-output, $native-error) =
                run-binary($executable,
                    [$rate.Str, $channels.Str, ($enabled ?? "1" !! "0"),
                     $strength.Str],
                    $native-input);

            die "Native limiter exited with status $native-status: "
                ~ $native-error.decode("utf8")
                if $native-status != 0;

            die "Native output length did not match input length"
                unless $native-output.elems == $native-input.elems;

            my $max-error = 0e0;
            for 0 ..^ $count -> $i {
                for 0 ..^ $channels -> $c {
                    my $offset = ($i * $channels + $c) * 4;
                    my $actual-bits = read-u32($native-output, $offset);
                    my $actual-exponent = ($actual-bits +> 23) +& 0xff;
                    die "Native output contained a non-finite sample"
                        if $actual-exponent == 255;

                    my $actual = f32-from-buf($native-output, $offset);
                    my $expected = f32-from-buf($reference, $offset);
                    my $error = abs($actual - $expected);
                    $max-error = $error if $error > $max-error;
                }
            }

            die "$rate/$channels/$enabled/$strength: $max-error"
                if $max-error > 1e-7;

            $cases++;
        }
    }
}

say "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7).";
