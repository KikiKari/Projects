#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "e5dc690c79c1dad028b19843cfbf7bb9706076001b50de75ad8c68b528cb188c", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "python"}
# test_native_peak_limiter.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import sys
import struct
import math
import subprocess
import os

# Prüfe, ob das executable Argument übergeben wurde
if len(sys.argv) < 2:
    print("Pass compiled mobile/shared/native/limiter_trace.c executable", file=sys.stderr)
    sys.exit(1)

executable = sys.argv[1]

# Prüfen, ob die Datei existiert
if not os.path.exists(executable):
    print(f"Executable not found: {executable}", file=sys.stderr)
    sys.exit(1)

# Importiere createPeakLimiter aus content_core.py (muss vorher konvertiert werden)
from content_core import createPeakLimiter

def float_to_le_bytes(f):
    """Konvertiere einen Float-Wert in Little Endian Bytes"""
    return struct.pack('<f', f)

def bytes_to_float_le(b, offset):
    """Lese einen Float-Wert aus Little Endian Bytes"""
    return struct.unpack_from('<f', b, offset)[0]

cases = 0

# Gleiche Testschleife wie im JavaScript-Code
for rate in [44100, 48000, 96000]:
    for channels in [1, 2, 6]:
        for enabled, strength in [[False, 100], [True, 25], [True, 75], [True, 100]]:
            frames = int(round(rate * 0.25))
            
            # Erzeuge Input-Daten wie im JS-Code
            input_data = []
            for c in range(channels):
                channel_data = []
                for i in range(frames):
                    if i == 5 or i == 129:
                        val = -0.95 if c % 2 else 0.95
                    elif i == 300:
                        val = float('nan')
                    elif i == 301:
                        val = float('inf')
                    else:
                        freq = 8000 if i < 2000 else 220
                        amp = 0.9 if i < 2000 else 0.01
                        val = (c + 1) / channels * math.sin(i * 2 * math.pi * freq / rate) * amp
                    channel_data.append(val)
                input_data.append(channel_data)
            
            # Erzeuge Kernel
            kernel = createPeakLimiter(rate)
            count = frames + kernel.delaySamples
            
            # Erzeuge Wire-Daten (wie Buffer.alloc in JS)
            wire = bytearray(count * channels * 4)
            
            # Fülle Wire mit Daten
            for i in range(count):
                for c in range(channels):
                    val = input_data[c][i] if i < len(input_data[c]) else 0.0
                    # Schreibe Float als Little Endian in die entsprechende Position
                    offset = (i * channels + c) * 4
                    struct.pack_into('<f', wire, offset, val)
            
            # Rufe externes Programm auf
            result = subprocess.run(
                [str(x) for x in [executable, rate, channels, int(enabled), strength]],
                input=wire,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False
            )
            
            # Assertions
            if result.returncode != 0:
                print(f"Process failed with exit code {result.returncode}")
                print(result.stderr.decode('utf-8'))
                sys.exit(1)
                
            if len(result.stdout) != len(wire):
                print(f"Output length mismatch: expected {len(wire)}, got {len(result.stdout)}")
                sys.exit(1)
            
            max_error = 0.0
            
            # Verarbeite in Blöcken wie im Original
            for start in range(0, count, 127):
                size = min(127, count - start)
                
                # Erzeuge Block-Daten
                block = []
                for ch_idx in range(channels):
                    channel_block = []
                    for i in range(size):
                        idx = start + i
                        if idx < len(input_data[ch_idx]):
                            channel_block.append(input_data[ch_idx][idx])
                        else:
                            channel_block.append(0.0)
                    block.append(channel_block)
                
                # Output-Array initialisieren
                output = [[0.0 for _ in range(size)] for _ in range(channels)]
                
                # Verarbeite mit Kernel
                kernel.process(block, output, enabled, strength)
                
                # Vergleiche Ergebnisse
                for i in range(size):
                    for c in range(channels):
                        # Lies tatsächlichen Wert aus stdout
                        offset = ((start + i) * channels + c) * 4
                        actual = struct.unpack_from('<f', result.stdout, offset)[0]
                        
                        # Prüfe, ob endlich
                        if not math.isfinite(actual):
                            print(f"Non-finite value at position {offset}: {actual}")
                            sys.exit(1)
                            
                        # Berechne Fehler
                        error = abs(actual - output[c][i])
                        max_error = max(max_error, error)
            
            # Prüfe maximale Abweichung
            if max_error > 1e-7:
                print(f"{rate}/{channels}/{enabled}/{strength}: {max_error}")
                sys.exit(1)
                
            cases += 1

print(f"{cases} native/JavaScript PCM equivalence cases passed (error <= 1e-7).")
