<?php
// abstraction-provenance: {"artifact_sha256": "15ac1adeb0e7c3ee42d4e12512a9dc0faae2e2761f67a5d999a909007e844565", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "php"}
// test_native_peak_limiter.cjs — portiert nach php
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
require_once __DIR__ . "/../browser-extension/content-core.php";

$executable = $argv[1] ?? null;
if (!$executable) {
    fwrite(STDERR, "Pass compiled mobile/shared/native/limiter_trace.c executable\n");
    exit(1);
}

$cases = 0;
foreach ([44100, 48000, 96000] as $rate) {
    foreach ([1, 2, 6] as $channels) {
        foreach ([[false, 100], [true, 25], [true, 75], [true, 100]] as [$enabled, $strength]) {
            $frames = intval(round($rate * 0.25));
            $input = [];
            for ($c = 0; $c < $channels; $c++) {
                $channel = [];
                for ($i = 0; $i < $frames; $i++) {
                    if ($i === 5 || $i === 129) {
                        $channel[] = $c % 2 ? -0.95 : 0.95;
                    } elseif ($i === 300) {
                        $channel[] = NAN;
                    } elseif ($i === 301) {
                        $channel[] = INF;
                    } else {
                        $freq = $i < 2000 ? 8000 : 220;
                        $amp = $i < 2000 ? 0.9 : 0.01;
                        $channel[] = ($c + 1) / $channels * sin($i * 2 * M_PI * $freq / $rate) * $amp;
                    }
                }
                $input[] = $channel;
            }

            $kernel = createPeakLimiter($rate);
            $count = $frames + $kernel["delaySamples"];
            $wire = str_repeat("\x00", $count * $channels * 4);

            for ($i = 0; $i < $count; $i++) {
                for ($c = 0; $c < $channels; $c++) {
                    $value = $input[$c][$i] ?? 0;
                    $offset = ($i * $channels + $c) * 4;
                    $wire = substr_replace($wire, pack("f", $value), $offset, 4);
                }
            }

            $cmd = [$executable, $rate, $channels, intval($enabled), $strength];
            $descriptorspec = [
                0 => ["pipe", "r"],
                1 => ["pipe", "w"],
                2 => ["pipe", "w"]
            ];
            $process = proc_open(implode(" ", $cmd), $descriptorspec, $pipes);
            if (!is_resource($process)) {
                fwrite(STDERR, "Failed to start process\n");
                exit(1);
            }

            fwrite($pipes[0], $wire);
            fclose($pipes[0]);
            $stdout = stream_get_contents($pipes[1]);
            $stderr = stream_get_contents($pipes[2]);
            fclose($pipes[1]);
            fclose($pipes[2]);
            $return_value = proc_close($process);

            if ($return_value !== 0) {
                fwrite(STDERR, "Process failed with status $return_value: $stderr\n");
                exit(1);
            }

            if (strlen($stdout) !== strlen($wire)) {
                fwrite(STDERR, "Output length mismatch\n");
                exit(1);
            }

            $maxError = 0;
            for ($start = 0; $start < $count; $start += 127) {
                $size = min(127, $count - $start);
                $block = [];
                $output = [];

                for ($c = 0; $c < $channels; $c++) {
                    $channel = [];
                    for ($i = 0; $i < $size; $i++) {
                        $channel[] = $input[$c][$start + $i] ?? 0;
                    }
                    $block[] = $channel;
                    $output[] = array_fill(0, $size, 0);
                }

                $kernel["process"]($block, $output, $enabled, $strength);

                for ($i = 0; $i < $size; $i++) {
                    for ($c = 0; $c < $channels; $c++) {
                        $offset = (($start + $i) * $channels + $c) * 4;
                        $actual = unpack("f", substr($stdout, $offset, 4))[1];
                        if (!is_finite($actual)) {
                            fwrite(STDERR, "Non-finite value encountered\n");
                            exit(1);
                        }
                        $maxError = max($maxError, abs($actual - $output[$c][$i]));
                    }
                }
            }

            if ($maxError > 1e-7) {
                fwrite(STDERR, "$rate/$channels/$enabled/$strength: $maxError\n");
                exit(1);
            }

            $cases++;
        }
    }
}

echo "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n";
