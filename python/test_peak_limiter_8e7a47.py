#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "c52e3e959be6b393ab5fa784fdf160e5b8dac1e3d75d063799869b4c63737a30", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "python"}
# test_peak_limiter.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import math
import unittest
from typing import List, Tuple, Optional
import sys
import os

# Add the parent directory to path to import content_core
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from browser_extension.content_core import createPeakLimiter, limiterStrengthToDbfs


def render(signal: List[List[float]], strength: int, rate: int = 48000, enabled: bool = True) -> dict:
    kernel = createPeakLimiter(rate)
    # Create output arrays with extra space for delay
    output = []
    for channel in signal:
        output.append([0.0] * (len(channel) + kernel.delaySamples))
    
    # Process in chunks of 128 samples
    start = 0
    while start < len(output[0]):
        length = min(128, len(output[0]) - start)
        
        # Prepare input chunk
        input_chunk = []
        for channel in signal:
            chunk = []
            for i in range(length):
                if start + i < len(channel):
                    chunk.append(channel[start + i])
                else:
                    chunk.append(0.0)
            input_chunk.append(chunk)
        
        # Prepare output subarrays
        output_subarrays = []
        for channel in output:
            output_subarrays.append(channel[start:start + length])
            
        # Process the chunk
        kernel.process(input_chunk, output_subarrays, enabled, strength)
        start += length
    
    return {"output": output, "delay": kernel.delaySamples}


def peak(channel: List[float]) -> float:
    result = 0.0
    for value in channel:
        result = max(result, abs(value))
    return result


class TestPeakLimiter(unittest.TestCase):
    
    def test_isolated_and_high_frequency_peaks_are_bounded(self):
        for rate in [44100, 48000, 96000]:
            with self.subTest(rate=rate):
                signal = [0.0] * rate
                signal[1] = 1
                signal[127] = -1
                for i in range(1000, 1100):
                    signal[i] = math.sin(2 * math.pi * 8000 * i / rate)
                
                previous = 1
                for strength in [25, 75, 100]:
                    result = render([signal], strength, rate)
                    output = result["output"]
                    delay = result["delay"]
                    measured = peak(output[0])
                    ceiling = 10 ** (limiterStrengthToDbfs(strength) / 20)
                    
                    self.assertTrue(measured <= ceiling + 1e-7, f"{measured} exceeds {ceiling}")
                    self.assertTrue(measured < previous, "higher strength must attenuate more")
                    self.assertTrue(delay / rate <= 0.01)
                    previous = measured

    def test_bypass_preserves_every_sample_with_the_documented_delay(self):
        signal = [math.sin(i * 0.7) * 0.8 for i in range(10000)]
        result = render([signal], 100, 48000, False)
        output = result["output"]
        delay = result["delay"]
        
        # Compare output[delay:] with signal
        output_delayed = output[0][delay:]
        self.assertEqual(len(output_delayed), len(signal))
        for i in range(len(signal)):
            self.assertAlmostEqual(output_delayed[i], signal[i], places=10)

    def test_quiet_speech_band_signal_is_not_permanently_attenuated(self):
        signal = [0.01 * math.sin(i * 2 * math.pi * 200 / 48000) for i in range(48000)]
        result = render([signal], 100)
        output = result["output"]
        delay = result["delay"]
        
        output_delayed = output[0][delay:]
        self.assertEqual(len(output_delayed), len(signal))
        for i in range(len(signal)):
            self.assertAlmostEqual(output_delayed[i], signal[i], places=10)

    def test_linked_stereo_gain_preserves_balance_and_limits_either_channel(self):
        left = [0.0] * 1000
        left[127] = 0.5
        right = [0.0] * 1000
        right[127] = 1.0
        
        result = render([left, right], 100)
        output = result["output"]
        delay = result["delay"]
        
        # Check balance preservation
        self.assertAlmostEqual(output[0][127 + delay] * 2, output[1][127 + delay], places=10)
        
        # Check limiting
        self.assertTrue(peak(output[1]) <= 10 ** (-30 / 20) + 1e-7)

    def test_gain_recovers_after_a_transient_and_invalid_samples_cannot_poison_the_graph(self):
        signal = [0.0] * 48000
        signal[10] = 1
        signal[100] = float('nan')
        signal[200] = float('inf')
        for i in range(24000, len(signal)):
            signal[i] = 0.01
            
        result = render([signal], 100)
        output = result["output"][0]
        
        # Check all values are finite
        for val in output:
            self.assertTrue(math.isfinite(val))
        
        # Check recovery
        self.assertTrue(output[40000] > 0.00999)

    def test_empty_input_drains_delayed_audio_and_then_returns_to_silence(self):
        kernel = createPeakLimiter(48000)
        block = [0.01] * 128
        out = [0.0] * 128
        
        kernel.process([block], [out], True, 100)
        for n in range(4):
            kernel.process([], [out], True, 100)
            
        self.assertEqual(peak(out), 0)


if __name__ == "__main__":
    unittest.main()
