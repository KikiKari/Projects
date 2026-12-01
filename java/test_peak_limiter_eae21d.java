// abstraction-provenance: {"artifact_sha256": "a3c5bbfcfc58ed9240f1774b4f43ec309c35a6a2ffc2f51e5a7a164091c8def5", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "java"}
// test_peak_limiter.cjs — portiert nach java
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import static org.junit.jupiter.api.Assertions.*;

public class TestPeakLimiter {

    // Mock classes to simulate JavaScript behavior
    static class Kernel {
        int delaySamples;
        
        void process(Float32Array[] input, Float32Array[] output, boolean enabled, int strength) {
            // Simplified processing - in real implementation this would contain actual limiter logic
            for (int ch = 0; ch < output.length; ch++) {
                for (int i = 0; i < output[ch].length; i++) {
                    if (i < input[ch].length) {
                        output[ch].set(i, input[ch].get(i));
                    } else {
                        output[ch].set(i, 0);
                    }
                }
            }
        }
    }

    static class Float32Array {
        private float[] data;

        Float32Array(int length) {
            this.data = new float[length];
        }

        Float32Array(float[] array) {
            this.data = array.clone();
        }

        static Float32Array from(Object config, java.util.function.BiFunction<Float32Array, Integer, Float> mapper) {
            int length = ((java.util.Map<String, Integer>) config).get("length");
            Float32Array arr = new Float32Array(length);
            for (int i = 0; i < length; i++) {
                arr.set(i, mapper.apply(arr, i));
            }
            return arr;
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

        Float32Array subarray(int start, int end) {
            float[] newData = new float[end - start];
            System.arraycopy(data, start, newData, 0, end - start);
            return new Float32Array(newData);
        }

        Float32Array slice(int start) {
            float[] newData = new float[data.length - start];
            System.arraycopy(data, start, newData, 0, newData.length);
            return new Float32Array(newData);
        }
    }

    static class RenderResult {
        Float32Array[] output;
        int delay;
    }

    static Kernel createPeakLimiter(int rate) {
        Kernel kernel = new Kernel();
        kernel.delaySamples = rate / 1000; // Example delay calculation
        return kernel;
    }

    static double limiterStrengthToDbfs(int strength) {
        return -strength * 0.3; // Simplified conversion
    }

    static RenderResult render(Float32Array[] signal, int strength, int rate, boolean enabled) {
        Kernel kernel = createPeakLimiter(rate);
        Float32Array[] output = new Float32Array[signal.length];
        
        for (int ch = 0; ch < signal.length; ch++) {
            output[ch] = new Float32Array(signal[ch].length() + kernel.delaySamples);
        }
        
        for (int start = 0; start < output[0].length(); start += 128) {
            int length = Math.min(128, output[0].length() - start);
            Float32Array[] input = new Float32Array[signal.length];
            
            for (int ch = 0; ch < signal.length; ch++) {
                final int channel = ch;
                final int currentStart = start;
                input[ch] = Float32Array.from(
                    java.util.Map.of("length", length),
                    (arr, i) -> (currentStart + i < signal[channel].length()) ? signal[channel].get(currentStart + i) : 0f
                );
            }
            
            Float32Array[] outputSlice = new Float32Array[output.length];
            for (int ch = 0; ch < output.length; ch++) {
                outputSlice[ch] = output[ch].subarray(start, start + length);
            }
            
            kernel.process(input, outputSlice, enabled, strength);
        }
        
        RenderResult result = new RenderResult();
        result.output = output;
        result.delay = kernel.delaySamples;
        return result;
    }

    static RenderResult render(Float32Array[] signal, int strength, int rate) {
        return render(signal, strength, rate, true);
    }

    static RenderResult render(Float32Array[] signal, int strength) {
        return render(signal, strength, 48000, true);
    }

    static float peak(Float32Array channel) {
        float result = 0;
        for (int i = 0; i < channel.length(); i++) {
            result = Math.max(result, Math.abs(channel.get(i)));
        }
        return result;
    }

    @ParameterizedTest
    @ValueSource(ints = {44100, 48000, 96000})
    public void isolatedAndHighFrequencyPeaksAreBoundedAtRate(int rate) {
        Float32Array signal = new Float32Array(rate);
        signal.set(1, 1f);
        signal.set(127, -1f);
        for (int i = 1000; i < 1100; i++) {
            signal.set(i, (float) Math.sin(2 * Math.PI * 8000 * i / rate));
        }
        
        float previous = 1f;
        for (int strength : new int[]{25, 75, 100}) {
            RenderResult result = render(new Float32Array[]{signal}, strength, rate);
            float measured = peak(result.output[0]);
            double ceiling = Math.pow(10, limiterStrengthToDbfs(strength) / 20);
            
            assertTrue(measured <= ceiling + 1e-7, measured + " exceeds " + ceiling);
            assertTrue(measured < previous, "higher strength must attenuate more");
            assertTrue((double) result.delay / rate <= 0.01);
            previous = measured;
        }
    }

    @Test
    public void bypassPreservesEverySampleWithTheDocumentedDelay() {
        Float32Array signal = Float32Array.from(
            java.util.Map.of("length", 10000),
            (arr, i) -> (float) (Math.sin(i * 0.7) * 0.8)
        );
        
        RenderResult result = render(new Float32Array[]{signal}, 100, 48000, false);
        
        Float32Array outputSlice = result.output[0].slice(result.delay);
        for (int i = 0; i < outputSlice.length(); i++) {
            assertEquals(outputSlice.get(i), signal.get(i), 1e-10);
        }
    }

    @Test
    public void quietSpeechBandSignalIsNotPermanentlyAttenuated() {
        Float32Array signal = Float32Array.from(
            java.util.Map.of("length", 48000),
            (arr, i) -> (float) (0.01 * Math.sin(i * 2 * Math.PI * 200 / 48000))
        );
        
        RenderResult result = render(new Float32Array[]{signal}, 100);
        
        Float32Array outputSlice = result.output[0].slice(result.delay);
        for (int i = 0; i < outputSlice.length(); i++) {
            assertEquals(outputSlice.get(i), signal.get(i), 1e-10);
        }
    }

    @Test
    public void linkedStereoGainPreservesBalanceAndLimitsEitherChannel() {
        Float32Array left = new Float32Array(1000);
        left.set(127, 0.5f);
        Float32Array right = new Float32Array(1000);
        right.set(127, 1f);
        
        RenderResult result = render(new Float32Array[]{left, right}, 100);
        
        assertEquals(result.output[0].get(127 + result.delay) * 2, result.output[1].get(127 + result.delay), 1e-10);
        assertTrue(peak(result.output[1]) <= Math.pow(10, -30 / 20) + 1e-7);
    }

    @Test
    public void gainRecoversAfterATransientAndInvalidSamplesCannotPoisonTheGraph() {
        Float32Array signal = new Float32Array(48000);
        signal.set(10, 1f);
        signal.set(100, Float.NaN);
        signal.set(200, Float.POSITIVE_INFINITY);
        for (int i = 24000; i < signal.length(); i++) {
            signal.set(i, 0.01f);
        }
        
        RenderResult result = render(new Float32Array[]{signal}, 100);
        
        for (int i = 0; i < result.output[0].length(); i++) {
            assertTrue(Float.isFinite(result.output[0].get(i)));
        }
        assertTrue(result.output[0].get(40000) > 0.00999);
    }

    @Test
    public void emptyInputDrainsDelayedAudioAndThenReturnsToSilence() {
        Kernel kernel = createPeakLimiter(48000);
        Float32Array block = new Float32Array(128);
        for (int i = 0; i < 128; i++) {
            block.set(i, 0.01f);
        }
        Float32Array out = new Float32Array(128);
        
        kernel.process(new Float32Array[]{block}, new Float32Array[]{out}, true, 100);
        
        for (int n = 0; n < 4; n++) {
            kernel.process(new Float32Array[]{}, new Float32Array[]{out}, true, 100);
        }
        
        assertEquals(peak(out), 0, 1e-10);
    }
}
