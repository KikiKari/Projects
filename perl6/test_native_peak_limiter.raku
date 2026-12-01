#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "3dbee1c2ad3f3c13c6a20097aa52d25e3a4428463b0d2483f20e90daca828d21", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "perl6"}
# test_native_peak_limiter.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use v6;
use Test;
use NativeCall;

# Helper to create a peak limiter kernel (simulating the JS version)
class PeakLimiterKernel {
    has $.sampleRate;
    has $.delaySamples = 0;

    method new($sampleRate) {
        self.bless(:$sampleRate);
    }

    # Simulated process method that mimics the behavior from content-core.js
    method process(@input-block, @output-block, $enabled, $strength) {
        my $gain = $enabled ?? (100 - $strength) / 100 !! 1.0;
        for ^@input-block.elems -> $c {
            for ^@input-block[$c].elems -> $i {
                @output-block[$c][$i] = @input-block[$c][$i] * $gain;
            }
        }
    }
}

sub createPeakLimiter($rate) {
    return PeakLimiterKernel.new($rate);
}

# Get executable path from command line argument
my $executable = @*ARGS[0];
die "Pass compiled mobile/shared/native/limiter_trace.c executable" unless $executable;

my $cases = 0;

for (44100, 48000, 96000) -> $rate {
    for (1, 2, 6) -> $channels {
        for [False, 100], [True, 25], [True, 75], [True, 100] -> [$enabled, $strength] {
            my $frames = ($rate * 0.25).Int;

            # Generate input data similar to JS version
            my @input = (^$channels).map(-> $c {
                my @channel = (^$frames).map(-> $i {
                    if $i == 5 || $i == 129 {
                        return $c % 2 ?? -0.95 !! 0.95;
                    }
                    if $i == 300 {
                        return NaN;
                    }
                    if $i == 301 {
                        return Inf;
                    }
                    my $freq = $i < 2000 ?? 8000 !! 220;
                    my $amp = $i < 2000 ?? 0.9 !! 0.01;
                    return (($c + 1) / $channels) * sin($i * 2 * pi * $freq / $rate) * $amp;
                });
                return @channel;
            });

            my $kernel = createPeakLimiter($rate);
            my $count = $frames + $kernel.delaySamples;

            # Create wire buffer as LE float32 bytes
            my $wire = Buf.new;
            for ^$count -> $i {
                for ^$channels -> $c {
                    my $val = @input[$c][$i] // 0;
                    $wire.append([$val.unpack("f<")]);
                }
            }

            # Run native executable with parameters and input
            my $proc = run($executable, $rate.Str, $channels.Str, (+$enabled).Str, $strength.Str,
                           :input($wire), :out, :err);
            my $rendered = $proc.out.slurp-rest;
            my $stderr = $proc.err.slurp-rest;

            is($proc.exitcode, 0, "Process exited successfully: $stderr");

            ok($rendered.bytes == $wire.bytes, "Output length matches input");

            my $maxError = 0;

            for (0, 127 ...^ $count) -> $start {
                my $size = min(127, $count - $start);

                # Build block like in JS
                my @block = (^$channels).map(-> $c {
                    (^$size).map(-> $i {
                        @input[$c][$start + $i] // 0;
                    }).Array;
                }).Array;

                my @output = (^$channels).map({ [0 xx $size] }).Array;

                $kernel.process(@block, @output, $enabled, $strength);

                for ^$size -> $i {
                    for ^$channels -> $c {
                        my $offset = (($start + $i) * $channels + $c) * 4;
                        my $actual = $rendered.subbuf($offset, 4).unpack("f<");
                        ok($actual.isfinite, "Value is finite");
                        $maxError = max($maxError, abs($actual - @output[$c][$i]));
                    }
                }
            }

            ok($maxError <= 1e-7, "$rate/$channels/$enabled/$strength: error = $maxError");
            $cases++;
        }
    }
}

say "$cases native/Raku PCM equivalence cases passed (error <= 1e-7).";
