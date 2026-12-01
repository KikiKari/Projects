#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "65100ebabc8397399eba76fddca933e3b305ee2ad6d96e530594dda8eb3ca800", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "perl6"}
# test_peak_limiter.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use Test;
use NativeCall;

# Helper functions to mimic JavaScript behavior
sub float32array(@data) {
    my @arr;
    for @data -> $val {
        @arr.push($val.Num);
    }
    return @arr;
}

sub linspace($start, $stop, $num) {
    my @result;
    my $step = ($stop - $start) / ($num - 1);
    for 0 ..^ $num -> $i {
        @result.push($start + $i * $step);
    }
    return @result;
}

sub sin-wave($freq, $rate, $duration) {
    my @time = linspace(0, $duration, $duration * $rate);
    return @time.map({ sin(2 * π * $freq * $_) });
}

class PeakLimiter {
    has $.rate;
    has $.delay-samples;

    method process(@input, @output, $enabled, $strength) {
        # Mock processing logic
        for @input.kv -> $i, $channel {
            for $channel.kv -> $j, $sample {
                @output[$i][$j] = $sample * 0.5; # Simplified attenuation
            }
        }
    }
}

sub create-peak-limiter($rate) {
    return PeakLimiter.new(:$rate, :delay-samples(128));
}

sub limiter-strength-to-dbfs($strength) {
    return -($strength / 100) * 60; # Example conversion
}

sub render(@signal, $strength, $rate = 48000, $enabled = 1) {
    my $kernel = create-peak-limiter($rate);
    my @output = @signal.map({ 
        my @channel = float32array([0 xx ($_.elems + $kernel.delay-samples)]);
        @channel
    });

    for 0, 128 ...^ @output[0].elems -> $start {
        my $length = min(128, @output[0].elems - $start);
        my @input = @signal.map({
            float32array([0 xx $length]).map(-> $i { $_[$start + $i] // 0 })
        });
        
        my @sub-output = @output.map({
            .[$start ..^ $start + $length]
        });
        
        $kernel.process(@input, @sub-output, $enabled, $strength);
    }

    return { :output(@output), :delay($kernel.delay-samples) };
}

sub peak(@channel) {
    return @channel.map({ abs($_) }).max // 0;
}

# Tests
for 44100, 48000, 96000 -> $rate {
    my @signal = float32array([0 xx $rate]);
    @signal[1] = 1;
    @signal[127] = -1;
    
    for 1000 ..^ 1100 -> $i {
        @signal[$i] = sin(2 * π * 8000 * $i / $rate);
    }
    
    my $previous = 1;
    for 25, 75, 100 -> $strength {
        my %result = render([@signal], $strength, $rate);
        my $measured = peak(%result<output>[0]);
        my $ceiling = 10 ** (limiter-strength-to-dbfs($strength) / 20);
        
        ok($measured <= $ceiling + 1e-7, "$measured exceeds $ceiling");
        ok($measured < $previous, "higher strength must attenuate more");
        ok(%result<delay> / $rate <= 0.01);
        $previous = $measured;
    }
}

# bypass preserves every sample with the documented delay
my @signal = sin-wave(0.7, 48000, 10000).map(* * 0.8);
my %result = render([@signal], 100, 48000, 0);
is-deeply(%result<output>[0].skip(%result<delay>), @signal);

# quiet speech-band signal is not permanently attenuated
@signal = sin-wave(200, 48000, 1).map(* * 0.01);
%result = render([@signal], 100);
is-deeply(%result<output>[0].skip(%result<delay>), @signal);

# linked stereo gain preserves balance and limits either channel
my @left = float32array([0 xx 1000]); @left[127] = 0.5;
my @right = float32array([0 xx 1000]); @right[127] = 1;
%result = render([@left, @right], 100);
is(%result<output>[0][127 + %result<delay>] * 2, %result<output>[1][127 + %result<delay>]);
ok(peak(%result<output>[1]) <= 10 ** (-30 / 20) + 1e-7);

# gain recovers after a transient and invalid samples cannot poison the graph
@signal = float32array([0 xx 48000]); 
@signal[10] = 1;
@signal[100] = NaN; 
@signal[200] = Inf;
for 24000 ..^ @signal.elems -> $i { @signal[$i] = 0.01 }
%result = render([@signal], 100);
ok(%result<output>[0].all ~~ * < Inf);
ok(%result<output>[0][40000] > 0.00999);

# empty input drains delayed audio and then returns to silence
my $kernel = create-peak-limiter(48000);
my @block = float32array([0.01 xx 128]);
my @out = float32array([0 xx 128]);
$kernel.process([@block], [@out], 1, 100);
for 0 ..^ 4 -> $n { 
    $kernel.process([], [@out], 1, 100) 
}
is(peak(@out), 0);

done-testing;
