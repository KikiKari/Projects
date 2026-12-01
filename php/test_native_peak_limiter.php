<?php
// abstraction-provenance: {"artifact_sha256": "112421e9d50b36b41b837f56cade5fed8ad7de606c9295d067b54e069d2cd795", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "php"}
// test_native_peak_limiter.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

require_once __DIR__ . "/../browser-extension/content-core.php";

function assertOk($condition, string $message = ""): void {
    if (!$condition) {
        throw new Exception($message ?: "Assertion failed");
    }
}

function assertEqual($actual, $expected, string $message = ""): void {
    if ($actual !== $expected) {
        throw new Exception($message ?: "Expected $expected, got $actual");
    }
}

function spawnProcess(string $executable, array $args, string $input): array {
    $descriptorspec = [
        0 => ["pipe", "r"],
        1 => ["pipe", "w"],
        2 => ["pipe", "w"]
    ];
    
    $proc = proc_open(
        escapeshellcmd($executable) . ' ' . implode(' ', array_map('escapeshellarg', $args)),
        $descriptorspec,
        $pipes
    );
    
    if (!is_resource($proc)) {
        throw new Exception("Failed to start process");
    }
    
    fwrite($pipes[0], $input);
    fclose($pipes[0]);
    
    $stdout = stream_get_contents($pipes[1]);
    $stderr = stream_get_contents($pipes[2]);
    
    fclose($pipes[1]);
    fclose($pipes[2]);
    
    $status = proc_close($proc);
    
    return [
        'status' => $status,
        'stdout' => $stdout,
        'stderr' => $stderr
    ];
}

$executable = $argv[1] ?? null;
assertOk($executable, "Pass compiled mobile/shared/native/limiter_trace.c executable");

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
                        $channel[] = ($c % 2) ? -0.95 : 0.95;
                    } elseif ($i === 300) {
                        $channel[] = NAN;
                    } elseif ($i === 301) {
                        $channel[] = INF;
                    } else {
                        $freq = ($i < 2000) ? 8000 : 220;
                        $amp = ($i < 2000) ? 0.9 : 0.01;
                        $channel[] = (($c + 1) / $channels) * sin($i * 2 * M_PI * $freq / $rate) * $amp;
                    }
                }
                $input[] = $channel;
            }
            
            $kernel = createPeakLimiter($rate);
            $count = $frames + $kernel['delaySamples'];
            
            // Create wire buffer
            $wire = '';
            for ($i = 0; $i < $count; $i++) {
                for ($c = 0; $c < $channels; $c++) {
                    $value = $input[$c][$i] ?? 0;
                    $wire .= pack('f', $value);
                }
            }
            
            $rendered = spawnProcess($executable, [(string)$rate, (string)$channels, (string)(int)$enabled, (string)$strength], $wire);
            
            assertEqual($rendered['status'], 0, $rendered['stderr'] ?? '');
            assertEqual(strlen($rendered['stdout']), strlen($wire));
            
            $maxError = 0;
            for ($start = 0; $start < $count; $start += 127) {
                $size = min(127, $count - $start);
                
                $block = [];
                $output = [];
                for ($c = 0; $c < $channels; $c++) {
                    $channelBlock = [];
                    for ($i = 0; $i < $size; $i++) {
                        $channelBlock[] = $input[$c][$start + $i] ?? 0;
                    }
                    $block[] = $channelBlock;
                    $output[] = array_fill(0, $size, 0.0);
                }
                
                $result = $kernel['process']($block, $output, $enabled, $strength);
                if ($result !== null) {
                    $output = $result;
                }
                
                for ($i = 0; $i < $size; $i++) {
                    for ($c = 0; $c < $channels; $c++) {
                        $offset = (($start + $i) * $channels + $c) * 4;
                        if (strlen($rendered['stdout']) >= $offset + 4) {
                            $actual = unpack('f', substr($rendered['stdout'], $offset, 4))[1];
                            assertOk(is_finite($actual));
                            $maxError = max($maxError, abs($actual - $output[$c][$i]));
                        }
                    }
                }
            }
            
            assertOk($maxError <= 1e-7, "$rate/$channels/$enabled/$strength: $maxError");
            $cases++;
        }
    }
}

echo "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n";
?>
