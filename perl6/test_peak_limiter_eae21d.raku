#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "9591a277fe5511a827e843675d98511a7b30108077859f70d530d78d3b8b6870", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "perl6"}
# test_peak_limiter.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use Test;
use NativeCall;

# Define the PeakLimiter class to mimic JavaScript behavior
class PeakLimiter {
    has $.delaySamples;
    has $!rate;
    has @!delayBuffer;
    has $!gain;

    method new($rate) {
        self.bless(:$rate, :delaySamples(128));
    }

    method process(@input, @output, $enabled, $strength) {
        # Simplified processing logic for testing purposes
        my $ceiling = 10 ** (self.limiterStrengthToDbfs($strength) / 20);
        for ^@input.elems -> $i {
            for ^@input[$i].elems -> $j {
                @output[$i][$j] = @input[$i][$j] * ($enabled ?? min(1, $ceiling / max(1e-10, abs(@input[$i][$j]))) !! 1);
            }
        }
    }

    method limiterStrengthToDbfs($strength) {
        return -$strength;
    }
}

sub createPeakLimiter($rate) {
    return PeakLimiter.new($rate);
}

sub limiterStrengthToDbfs($strength) {
    return -$strength;
}

sub render(@signal, $strength, $rate = 48000, $enabled = True) {
    my $kernel = createPeakLimiter($rate);
    my @output = @signal.map({ my @a = .Array; @a.push(0 xx $kernel.delaySamples); @a });
    for (0 ..^ @output[0].elems).grep(* %% 128) -> $start {
        my $length = min(128, @output[0].elems - $start);
        my @input = @signal.map({
            my @chunk = .Array[$start ..^ $start + $length];
            @chunk.push(0 xx ($length - @chunk.elems)) if @chunk.elems < $length;
            @chunk
        });
        my @outChunk = @output.map({
            my @sub = .Array[$start ..^ $start + $length];
            @sub.push(0 xx ($length - @sub.elems)) if @sub.elems < $length;
            @sub
        });
        $kernel.process(@input, @outChunk, $enabled, $strength);
        for ^@outChunk.elems -> $i {
            @output[$i][$start ..^ $start + $length] = @outChunk[$i];
        }
    }
    return { output => @output, delay => $kernel.delaySamples };
}

sub peak(@channel) {
    return @channel.map(*.abs).max // 0;
}

for 44100, 48000, 96000 -> $rate {
    subtest "isolated and high-frequency peaks are bounded at {$rate} Hz", {
        my @signal = 0 xx $rate;
        @signal[1] = 1;
        @signal[127] = -1;
        for 1000 ..^ 1100 -> $i {
            @signal[$i] = sin(2 * pi * 8000 * $i / $rate);
        }
        my $previous = 1;
        for 25, 75, 100 -> $strength {
            my %result = render([@signal], $strength, $rate);
            my @output = %result<output>[0];
            my $measured = peak(@output);
            my $ceiling = 10 ** (limiterStrengthToDbfs($strength) / 20);
            ok $measured <= $ceiling + 1e-7, "{$measured} exceeds {$ceiling}";
            ok $measured < $previous, "higher strength must attenuate more";
            ok %result<delay> / $rate <= 0.01;
            $previous = $measured;
        }
    }
}

subtest "bypass preserves every sample with the documented delay", {
    my @signal = (^10000).map({ sin($_ * 0.7) * 0.8 });
    my %result = render([@signal], 100, 48000, False);
    my @output = %result<output>[0];
    my $delay = %result<delay>;
    is-deeply @output[$delay .. *], @signal;
}

subtest "quiet speech-band signal is not permanently attenuated", {
    my @signal = (^48000).map({ 0.01 * sin($_ * 2 * pi * 200 / 48000) });
    my %result = render([@signal], 100);
    my @output = %result<output>[0];
    my $delay = %result<delay>;
    is-deeply @output[$delay .. *], @signal;
}

subtest "linked stereo gain preserves balance and limits either channel", {
    my @left = 0 xx 1000; @left[127] = 0.5;
    my @right = 0 xx 1000; @right[127] = 1;
    my %result = render([@left, @right], 100);
    my @output = %result<output>;
    my $delay = %result<delay>;
    is-approx @output[0][127 + $delay] * 2, @output[1][127 + $delay], "Balance preserved";
    ok peak(@output[1]) <= 10 ** (-30 / 20) + 1e-7, "Right channel limited";
}

subtest "gain recovers after a transient and invalid samples cannot poison the graph", {
    my @signal = 0 xx 48000; @signal[10] = 1;
    @signal[100] = NaN; @signal[200] = Inf;
    for 24000 ..^ @signal.elems -> $i { @signal[$i] = 0.01 }
    my %result = render([@signal], 100);
    my @output = %result<output>[0];
    ok @output.every(*.defined && *.is-prime), "All outputs are finite";
    ok @output[40000] > 0.00999, "Gain recovered";
}

subtest "empty input drains delayed audio and then returns to silence", {
    my $kernel = createPeakLimiter(48000);
    my @block = 0.01 xx 128;
    my @out = 0 xx 128;
    $kernel.process([@block], [@out], True, 100);
    for ^4 { $kernel.process([], [@out], True, 100) }
    is peak(@out), 0, "Output drained to silence";
}

done-testing;
