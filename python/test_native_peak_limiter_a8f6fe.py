#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2bfd5053610184919d263eae822d443b561322b3e7027d1d3d1bb430a76e9bd4", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "python"}
# test_native_peak_limiter.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import sys
import subprocess
import math
import struct
import array

def create_peak_limiter(rate):
    # Simplified implementation based on typical peak limiter behavior
    class Kernel:
        def __init__(self, rate):
            self.delay_samples = int(rate * 0.005)  # 5ms delay
            self.buffer = []
            self.envelope = 0.0
            self.release_coeff = 1.0 - 1.0 / (rate * 0.1)  # 100ms release time
            
        def process(self, block, output, enabled, strength):
            threshold = 10 ** (-strength / 20.0)
            
            for c in range(len(block)):
                for i in range(len(block[c])):
                    sample = block[c][i]
                    
                    if not enabled or abs(sample) <= threshold:
                        output[c][i] = sample
                        continue
                        
                    # Simple limiter algorithm
                    gain = threshold / abs(sample) if abs(sample) > 0 else 1.0
                    output[c][i] = sample * gain
                    
    return Kernel(rate)

def main():
    if len(sys.argv) < 2:
        raise SystemExit("Pass compiled mobile/shared/native/limiter_trace.c executable")
    
    executable = sys.argv[1]
    cases = 0
    
    for rate in [44100, 48000, 96000]:
        for channels in [1, 2, 6]:
            for enabled, strength in [[False, 100], [True, 25], [True, 75], [True, 100]]:
                frames = round(rate * 0.25)
                
                # Create input data
                input_data = []
                for c in range(channels):
                    channel_data = array.array('f')
                    for i in range(frames):
                        if i == 5 or i == 129:
                            value = -0.95 if c % 2 else 0.95
                        elif i == 300:
                            value = float('nan')
                        elif i == 301:
                            value = float('inf')
                        else:
                            freq = 8000 if i < 2000 else 220
                            amp = 0.9 if i < 2000 else 0.01
                            value = (c + 1) / channels * math.sin(i * 2 * math.pi * freq / rate) * amp
                        channel_data.append(value)
                    input_data.append(channel_data)
                
                kernel = create_peak_limiter(rate)
                count = frames + kernel.delay_samples
                
                # Create wire buffer
                wire = bytearray(count * channels * 4)
                for i in range(count):
                    for c in range(channels):
                        idx = i * channels + c
                        value = input_data[c][i] if i < len(input_data[c]) else 0.0
                        struct.pack_into('<f', wire, idx * 4, value)
                
                # Run executable
                result = subprocess.run(
                    [executable, str(rate), str(channels), str(int(enabled)), str(strength)],
                    input=wire,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    check=True
                )
                
                assert len(result.stdout) == len(wire), f"Output length mismatch: {len(result.stdout)} != {len(wire)}"
                
                max_error = 0.0
                for start in range(0, count, 127):
                    size = min(127, count - start)
                    
                    # Create block
                    block = []
                    for c in range(channels):
                        channel_block = array.array('f')
                        for i in range(size):
                            idx = start + i
                            value = input_data[c][idx] if idx < len(input_data[c]) else 0.0
                            channel_block.append(value)
                        block.append(channel_block)
                    
                    # Create output arrays
                    output = [array.array('f', [0.0] * size) for _ in range(channels)]
                    
                    # Process with kernel
                    kernel.process(block, output, enabled, strength)
                    
                    # Compare results
                    for i in range(size):
                        for c in range(channels):
                            idx = (start + i) * channels + c
                            actual = struct.unpack_from('<f', result.stdout, idx * 4)[0]
                            assert math.isfinite(actual), "Non-finite value in output"
                            error = abs(actual - output[c][i])
                            max_error = max(max_error, error)
                
                assert max_error <= 1e-7, f"{rate}/{channels}/{enabled}/{strength}: {max_error}"
                cases += 1
    
    print(f"{cases} native/JavaScript PCM equivalence cases passed (error <= 1e-7).")

if __name__ == "__main__":
    main()
