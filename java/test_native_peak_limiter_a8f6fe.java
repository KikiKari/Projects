// abstraction-provenance: {"artifact_sha256": "ee7fe3d5b46e75cffc051f004e52da8c5489e503eb58474116e1528f61e4661e", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "java"}
// test_native_peak_limiter.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.*;
import java.util.*;
import java.lang.ProcessBuilder;

public class TestNativePeakLimiter {
    
    // Simple assertion methods since Java doesn't have built-in assert like JavaScript
    private static void assertOk(boolean condition, String message) {
        if (!condition) {
            throw new RuntimeException(message);
        }
    }
    
    private static void assertEquals(Object actual, Object expected, String message) {
        if (!actual.equals(expected)) {
            throw new RuntimeException("Assertion failed: " + message + " - Expected: " + expected + ", Actual: " + actual);
        }
    }
    
    private static void assertOk(Number actual, String message) {
        if (!Double.isFinite(actual.doubleValue())) {
            throw new RuntimeException("Assertion failed: " + message);
        }
    }
    
    // Mock implementation of createPeakLimiter - you'll need to replace this with actual Java implementation
    static class PeakLimiterKernel {
        final int delaySamples;
        
        PeakLimiterKernel(int delaySamples) {
            this.delaySamples = delaySamples;
        }
        
        void process(Float32Array[] block, Float32Array[] output, boolean enabled, int strength) {
            // This is a placeholder - implement the actual peak limiter logic here
            for (int c = 0; c < block.length; c++) {
                for (int i = 0; i < block[c].length(); i++) {
                    output[c].set(i, block[c].get(i)); // Just copying input to output for now
                }
            }
        }
    }
    
    // Mock implementation - replace with real peak limiter creation
    private static PeakLimiterKernel createPeakLimiter(int rate) {
        // In reality, this would initialize with proper delay samples based on rate
        return new PeakLimiterKernel(rate / 100); 
    }
    
    // Helper class to mimic JavaScript's Float32Array behavior
    static class Float32Array {
        private final float[] data;
        
        Float32Array(int length) {
            this.data = new float[length];
        }
        
        static Float32Array fromMap(int length, java.util.function.IntFunction<Float> mapper) {
            Float32Array array = new Float32Array(length);
            for (int i = 0; i < length; i++) {
                array.data[i] = mapper.apply(i);
            }
            return array;
        }
        
        float get(int index) {
            return data[index];
        }
        
        void set(int index, float value) {
            data[index] = value;
        }
        
        int length() {
            return data.length;
        }
    }
    
    public static void main(String[] args) throws Exception {
        assertOk(args.length > 0, "Pass compiled mobile/shared/native/limiter_trace.c executable");
        String executable = args[0];
        
        int cases = 0;
        
        int[] rates = {44100, 48000, 96000};
        int[] channelsList = {1, 2, 6};
        Object[][] enabledStrengthPairs = {{false, 100}, {true, 25}, {true, 75}, {true, 100}};
        
        for (int rate : rates) {
            for (int channels : channelsList) {
                for (Object[] pair : enabledStrengthPairs) {
                    boolean enabled = (Boolean)pair[0];
                    int strength = (Integer)pair[1];
                    
                    int frames = (int)Math.round(rate * 0.25);
                    
                    // Create input arrays
                    Float32Array[] input = new Float32Array[channels];
                    for (int c = 0; c < channels; c++) {
                        final int channel = c;
                        input[c] = Float32Array.fromMap(frames, i -> {
                            if (i == 5 || i == 129) return channel % 2 == 1 ? -0.95f : 0.95f;
                            if (i == 300) return Float.NaN;
                            if (i == 301) return Float.POSITIVE_INFINITY;
                            return (channel + 1) / (float)channels * 
                                   (float)Math.sin(i * 2 * Math.PI * (i < 2000 ? 8000 : 220) / rate) * 
                                   (i < 2000 ? 0.9f : 0.01f);
                        });
                    }
                    
                    PeakLimiterKernel kernel = createPeakLimiter(rate);
                    int count = frames + kernel.delaySamples;
                    
                    // Create wire buffer
                    ByteBuffer wireBuffer = ByteBuffer.allocate(count * channels * 4);
                    wireBuffer.order(ByteOrder.LITTLE_ENDIAN);
                    
                    for (int i = 0; i < count; i++) {
                        for (int c = 0; c < channels; c++) {
                            float value = (i < input[c].length()) ? input[c].get(i) : 0f;
                            wireBuffer.putFloat(value);
                        }
                    }
                    
                    // Execute the native program
                    ProcessBuilder pb = new ProcessBuilder(
                        executable,
                        String.valueOf(rate),
                        String.valueOf(channels),
                        String.valueOf(enabled ? 1 : 0),
                        String.valueOf(strength)
                    );
                    
                    Process process = pb.start();
                    
                    // Write input to process
                    OutputStream os = process.getOutputStream();
                    os.write(wireBuffer.array());
                    os.close();
                    
                    // Read output from process
                    byte[] outputBytes = process.getInputStream().readAllBytes();
                    int exitCode = process.waitFor();
                    
                    assertEquals(exitCode, 0, "Process exited with code " + exitCode);
                    assertEquals(outputBytes.length, wireBuffer.array().length, "Output length mismatch");
                    
                    // Convert output bytes back to float array for comparison
                    ByteBuffer outputBuffer = ByteBuffer.wrap(outputBytes);
                    outputBuffer.order(ByteOrder.LITTLE_ENDIAN);
                    
                    float maxError = 0;
                    
                    for (int start = 0; start < count; start += 127) {
                        int size = Math.min(127, count - start);
                        
                        // Create block and output arrays
                        Float32Array[] block = new Float32Array[channels];
                        Float32Array[] output = new Float32Array[channels];
                        
                        for (int c = 0; c < channels; c++) {
                            final int chan = c;
                            final int st = start;
                            final int sz = size;
                            block[c] = Float32Array.fromMap(size, i -> {
                                int idx = st + i;
                                return (idx < input[chan].length()) ? input[chan].get(idx) : 0f;
                            });
                            output[c] = new Float32Array(size);
                        }
                        
                        kernel.process(block, output, enabled, strength);
                        
                        for (int i = 0; i < size; i++) {
                            for (int c = 0; c < channels; c++) {
                                float actual = outputBuffer.getFloat(((start + i) * channels + c) * 4);
                                assertOk(actual, rate + "/" + channels + "/" + enabled + "/" + strength + ": Non-finite value detected");
                                maxError = Math.max(maxError, Math.abs(actual - output[c].get(i)));
                            }
                        }
                    }
                    
                    assertOk(maxError <= 1e-7, rate + "/" + channels + "/" + enabled + "/" + strength + ": " + maxError);
                    cases++;
                }
            }
        }
        
        System.out.println(cases + " native/Java PCM equivalence cases passed (error <= 1e-7).");
    }
}
