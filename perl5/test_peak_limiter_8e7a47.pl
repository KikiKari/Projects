#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "b94d023ec06f4d3068777a8734146242fec1ff6e1cfa10cab6bc9b680fac8662", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "perl5"}
# test_peak_limiter.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use POSIX qw(isfinite);
use Test::More;

sub float32 {
    return unpack('f', pack('f', $_[0]));
}

sub limiter_strength_to_dbfs {
    my ($strength) = @_;
    $strength = 0 if $strength < 0;
    $strength = 100 if $strength > 100;
    return -30 * $strength / 100;
}

sub create_peak_limiter {
    my ($rate) = @_;
    my $delay = int($rate * 0.005 + 0.5);
    my @ring = map { [(0) x 2] } 1 .. $delay;

    return {
        delay_samples => $delay,
        ring          => \@ring,
        ring_head     => 0,
        sample_index  => 0,
        max_indices   => [],
        max_values    => [],
        max_front     => 0,
        max_back      => -1,
    };
}

sub process_limiter {
    my ($kernel, $inputs, $outputs, $enabled, $strength) = @_;
    my $channels = scalar @{$outputs};
    my $length = $channels ? scalar @{$outputs->[0]} : 0;
    my $delay = $kernel->{delay_samples};
    my $ceiling = 10 ** (limiter_strength_to_dbfs($strength) / 20);

    for my $i (0 .. $length - 1) {
        my @frame;
        my $frame_peak = 0;

        for my $channel (0 .. $channels - 1) {
            my $value = 0;
            if ($channel < @{$inputs} && $i < @{$inputs->[$channel]}) {
                $value = $inputs->[$channel][$i];
                $value = 0 unless isfinite($value);
            }
            $value = float32($value);
            $frame[$channel] = $value;
            my $magnitude = abs($value);
            $frame_peak = $magnitude if $magnitude > $frame_peak;
        }

        my $index = $kernel->{sample_index}++;
        my $front = $kernel->{max_front};
        my $back = $kernel->{max_back};
        my $indices = $kernel->{max_indices};
        my $values = $kernel->{max_values};

        $front++ while $front <= $back && $indices->[$front] < $index - $delay;
        $back-- while $back >= $front && $values->[$back] <= $frame_peak;
        $back++;
        $indices->[$back] = $index;
        $values->[$back] = $frame_peak;
        $kernel->{max_front} = $front;
        $kernel->{max_back} = $back;

        my $delayed;
        if ($delay > 0) {
            $delayed = $kernel->{ring}[$kernel->{ring_head}];
            $kernel->{ring}[$kernel->{ring_head}] = \@frame;
            $kernel->{ring_head}++;
            $kernel->{ring_head} = 0 if $kernel->{ring_head} >= $delay;
        } else {
            $delayed = \@frame;
        }

        my $gain = 1;
        if ($enabled && $back >= $front && $values->[$front] > $ceiling) {
            $gain = $ceiling / $values->[$front];
        }

        for my $channel (0 .. $channels - 1) {
            my $value = $delayed->[$channel] // 0;
            $outputs->[$channel][$i] = float32($enabled ? $value * $gain : $value);
        }
    }
}

sub render {
    my ($signal, $strength, $rate, $enabled) = @_;
    $rate = 48000 unless defined $rate;
    $enabled = 1 unless defined $enabled;

    my $kernel = create_peak_limiter($rate);
    my @output = map { [(0) x (@{$_} + $kernel->{delay_samples})] } @{$signal};

    for (my $start = 0; $start < @{$output[0]}; $start += 128) {
        my $length = 128;
        $length = @{$output[0]} - $start if $start + $length > @{$output[0]};
        my @input;

        for my $channel (@{$signal}) {
            my @block;
            for my $i (0 .. $length - 1) {
                my $value = $start + $i < @{$channel} ? $channel->[$start + $i] : 0;
                $value = 0 unless $value;
                push @block, float32($value);
            }
            push @input, \@block;
        }

        my @output_blocks = map {
            [@{$_}[$start .. $start + $length - 1]]
        } @output;

        process_limiter($kernel, \@input, \@output_blocks, $enabled, $strength);

        for my $channel (0 .. $#output) {
            @{$output[$channel]}[$start .. $start + $length - 1] =
                @{$output_blocks[$channel]};
        }
    }

    return (\@output, $kernel->{delay_samples});
}

sub peak {
    my ($channel) = @_;
    my $result = 0;
    for my $value (@{$channel}) {
        my $magnitude = abs($value);
        $result = $magnitude if $magnitude > $result;
    }
    return $result;
}

for my $rate (44100, 48000, 96000) {
    subtest "isolated and high-frequency peaks are bounded at ${rate} Hz" => sub {
        my @signal = (0) x $rate;
        $signal[1] = float32(1);
        $signal[127] = float32(-1);
        for my $i (1000 .. 1099) {
            $signal[$i] = float32(sin(2 * 3.141592653589793 * 8000 * $i / $rate));
        }

        my $previous = 1;
        for my $strength (25, 75, 100) {
            my ($output, $delay) = render([\@signal], $strength, $rate);
            my $measured = peak($output->[0]);
            my $ceiling = 10 ** (limiter_strength_to_dbfs($strength) / 20);

            cmp_ok($measured, '<=', $ceiling + 1e-7, "$measured does not exceed $ceiling");
            cmp_ok($measured, '<', $previous, 'higher strength attenuates more');
            cmp_ok($delay / $rate, '<=', 0.01, 'delay is no more than 10 ms');
            $previous = $measured;
        }

        done_testing();
    };
}

subtest 'bypass preserves every sample with the documented delay' => sub {
    my @signal = map { float32(sin($_ * 0.7) * 0.8) } 0 .. 9999;
    my ($output, $delay) = render([\@signal], 100, 48000, 0);
    is_deeply([@{$output->[0]}[$delay .. $#{$output->[0]}]], \@signal);
    done_testing();
};

subtest 'quiet speech-band signal is not permanently attenuated' => sub {
    my @signal = map {
        float32(0.01 * sin($_ * 2 * 3.141592653589793 * 200 / 48000))
    } 0 .. 47999;
    my ($output, $delay) = render([\@signal], 100);
    is_deeply([@{$output->[0]}[$delay .. $#{$output->[0]}]], \@signal);
    done_testing();
};

subtest 'linked stereo gain preserves balance and limits either channel' => sub {
    my @left = (0) x 1000;
    my @right = (0) x 1000;
    $left[127] = float32(0.5);
    $right[127] = float32(1);

    my ($output, $delay) = render([\@left, \@right], 100);
    is($output->[0][127 + $delay] * 2, $output->[1][127 + $delay]);
    cmp_ok(peak($output->[1]), '<=', 10 ** (-30 / 20) + 1e-7);
    done_testing();
};

subtest 'gain recovers after a transient and invalid samples cannot poison the graph' => sub {
    my @signal = (0) x 48000;
    $signal[10] = float32(1);
    $signal[100] = float32('NaN');
    $signal[200] = float32('Inf');
    $signal[$_] = float32(0.01) for 24000 .. 47999;

    my ($output) = render([\@signal], 100);
    ok(!grep { !isfinite($_) } @{$output->[0]}, 'output contains only finite samples');
    cmp_ok($output->[0][40000], '>', 0.00999, 'gain recovers after the transient');
    done_testing();
};

subtest 'empty input drains delayed audio and then returns to silence' => sub {
    my $kernel = create_peak_limiter(48000);
    my @block = (float32(0.01)) x 128;
    my @out = (0) x 128;

    process_limiter($kernel, [\@block], [\@out], 1, 100);
    for (1 .. 4) {
        @out = (0) x 128;
        process_limiter($kernel, [], [\@out], 1, 100);
    }

    is(peak(\@out), 0);
    done_testing();
};

done_testing();
