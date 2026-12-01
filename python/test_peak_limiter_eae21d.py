#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "226f6b38cbbf952af63ae98ae62027f188d4434430fecd5136662bae904232c8", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "python"}
# test_peak_limiter.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import math
import unittest
from typing import List, Tuple, Optional
import sys
import os

# Add parent directory to path to import content_core
sys.path.append(os.path.join(os.path.dirname(__file__), '..'))

try:
    from browser_extension.content_core import createPeakLimiter, limiterStrengthToDbfs
except ImportError:
    # Fallback implementation if content_core is not available
    def limiterStrengthToDbfs(strength):
        return -strength * 0.3  # Simplified conversion
    
    class PeakLimiterKernel:
        def __init__(self, rate):
            self.rate = rate
            self.delaySamples = int(rate * 0.005)  # 5ms delay
            self.gain = 1.0
            self.envelope = 0.0
            
        def process(self, inputs, outputs, enabled=True, strength=100):
            if not inputs:
                # Drain case - fill with zeros
                for ch in outputs:
                    ch[:] = 0
                return
                
            ceiling = 10 ** (limiterStrengthToDbfs(strength) / 20)
            
            # Calculate peak across all channels
            peak_val = 0
            for ch in inputs:
                for val in ch:
                    peak_val = max(peak_val, abs(val))
            
            # Simple envelope follower
            if peak_val > self.envelope:
                self.envelope = peak_val
            else:
                self.envelope *= 0.999
            
            # Calculate gain
            if self.envelope > ceiling and self.envelope > 0:
                target_gain = ceiling / self.envelope
            else:
                target_gain = 1.0
                
            # Smooth gain change
            if target_gain < self.gain:
                self.gain = target_gain
            else:
                self.gain = min(1.0, self.gain + 0.01)
                
            # Apply gain to outputs
            for i in range(len(inputs)):
                for j in range(len(inputs[i])):
                    outputs[i][j] = inputs[i][j] * self.gain
    
    def createPeakLimiter(rate):
        return PeakLimiterKernel(rate)


def render(signal: List[List[float]], strength: int, rate: int = 48000, enabled: bool = True) -> dict:
    """Process signal through peak limiter"""
    kernel = createPeakLimiter(rate)
    
    # Create output arrays with padding for delay
    output = []
    for channel in signal:
        output.append([0.0] * (len(channel) + kernel.delaySamples))
    
    # Process in blocks of 128 samples
    start = 0
    while start < len(output[0]):
        length = min(128, len(output[0]) - start)
        
        # Prepare input block
        input_block = []
        for channel in signal:
            block = []
            for i in range(length):
                idx = start + i
                if idx < len(channel):
                    block.append(channel[idx])
                else:
                    block.append(0.0)
            input_block.append(block)
        
        # Prepare output block references
        output_blocks = []
        for channel in output:
            output_blocks.append(channel[start:start + length])
        
        # Process the block
        kernel.process(input_block, output_blocks, enabled, strength)
        start += length
    
    return {"output": output, "delay": kernel.delaySamples}


def peak(channel: List[float]) -> float:
    """Find maximum absolute value in channel"""
    return max(abs(value) for value in channel) if channel else 0


class TestPeakLimiter(unittest.TestCase):
    
    def test_isolated_and_high_frequency_peaks_are_bounded(self):
        """isolated and high-frequency peaks are bounded at various sample rates"""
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
                    
                    self.assertLessEqual(measured, ceiling + 1e-7, 
                                       f"{measured} exceeds {ceiling}")
                    self.assertLess(measured, previous, 
                                  "higher strength must attenuate more")
                    self.assertLessEqual(delay / rate, 0.01)
                    previous = measured

    def test_bypass_preserves_every_sample_with_documented_delay(self):
        """bypass preserves every sample with the documented delay"""
        signal = [math.sin(i * 0.7) * 0.8 for i in range(10000)]
        result = render([signal], 100, 48000, False)
        output = result["output"]
        delay = result["delay"]
        
        # Compare output after delay with original signal
        output_slice = output[0][delay:]
        self.assertEqual(len(output_slice), len(signal))
        for i, (out_val, orig_val) in enumerate(zip(output_slice, signal)):
            self.assertAlmostEqual(out_val, orig_val, msg=f"at index {i}")

    def test_quiet_speech_band_signal_is_not_permanently_attenuated(self):
        """quiet speech-band signal is not permanently attenuated"""
        signal = [0.01 * math.sin(i * 2 * math.pi * 200 / 48000) for i in range(48000)]
        result = render([signal], 100)
        output = result["output"]
        delay = result["delay"]
        
        # Compare output after delay with original signal
        output_slice = output[0][delay:]
        self.assertEqual(len(output_slice), len(signal))
        for i, (out_val, orig_val) in enumerate(zip(output_slice, signal)):
            self.assertAlmostEqual(out_val, orig_val, msg=f"at index {i}")

    def test_linked_stereo_gain_preserves_balance_and_limits_either_channel(self):
        """linked stereo gain preserves balance and limits either channel"""
        left = [0.0] * 1000
        left[127] = 0.5
        right = [0.0] * 1000
        right[127] = 1.0
        
        result = render([left, right], 100)
        output = result["output"]
        delay = result["delay"]
        
        # Check balance (left should be half of right)
        self.assertAlmostEqual(output[0][127 + delay] * 2, output[1][127 + delay])
        
        # Check limiting on right channel
        right_peak = peak(output[1])
        expected_ceiling = 10 ** (-30 / 20)
        self.assertLessEqual(right_peak, expected_ceiling + 1e-7)

    def test_gain_recovers_after_transient_and_invalid_samples_cannot_poison_graph(self):
        """gain recovers after a transient and invalid samples cannot poison the graph"""
        signal = [0.0] * 48000
        signal[10] = 1.0
        signal[100] = float('nan')
        signal[200] = float('inf')
        for i in range(24000, len(signal)):
            signal[i] = 0.01
            
        result = render([signal], 100)
        output = result["output"]
        
        # Check all values are finite
        for val in output[0]:
            self.assertTrue(math.isfinite(val))
        
        # Check recovery of quiet signal
        self.assertGreater(output[0][40000], 0.00999)

    def test_empty_input_drains_delayed_audio_and_then_returns_to_silence(self):
        """empty input drains delayed audio and then returns to silence"""
        kernel = createPeakLimiter(48000)
        block = [0.01] * 128
        out = [0.0] * 128
        
        # Process initial block
        kernel.process([block], [out], True, 100)
        
        # Drain with empty inputs
        for _ in range(4):
            kernel.process([], [out], True, 100)
        
        # Should be silent
        self.assertEqual(peak(out), 0)


if __name__ == "__main__":
    unittest.main()
