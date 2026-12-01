// abstraction-provenance: {"artifact_sha256": "16c189d2cdd003700465bda691196532b5235c574a3d312b54f8dd6284155fd3", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "java"}
// test_peak_limiter.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import static org.junit.jupiter.api.Assertions.*;
import org.junit.jupiter.api.Test;
import java.util.Arrays;
import java.util.function.DoubleUnaryOperator;

class PeakLimiterTest {

    // Mocking required classes and functions
    static class Kernel {
        int delaySamples;
        double[] envelope;
        double envelopeGain;
        int rate;

        Kernel(int rate) {
            this.rate = rate;
            this.delaySamples = rate / 1000; // example calculation
            this.envelope = new double[delaySamples];
            this.envelopeGain = 1.0;
        }

        void process(float[][] input, float[][] output, boolean enabled, int strength) {
            // Simplified processing logic
            double ceiling = Math.pow(10, limiterStrengthToDbfs(strength) / 20.0);
            for (int c = 0; c < input.length; c++) {
                for (int i = 0; i < input[c].length; i++) {
                    if (enabled) {
                        output[c][i] = (float) (Math.min(Math.abs(input[c][i]), ceiling) * Math.signum(input[c][i]));
                    } else {
                        output[c][i] = input[c][i];
                    }
                }
            }
        }
    }

    static Kernel createPeakLimiter(int rate) {
        return new Kernel(rate);
    }

    static double limiterStrengthToDbfs(int strength) {
        return -0.01 * strength * strength;
    }

    static float[][] render(float[][] signal, int strength, int rate, boolean enabled) {
        Kernel kernel = createPeakLimiter(rate);
        float[][] output = new float[signal.length][];
        for (int c = 0; c < signal.length; c++) {
            output[c] = new float[signal[c].length + kernel.delaySamples];
        }

        for (int start = 0; start < output[0].length; start += 128) {
            int length = Math.min(128, output[0].length - start);
            float[][] inputBlock = new float[signal.length][length];
            float[][] outputBlock = new float[signal.length][length];

            for (int c = 0; c < signal.length; c++) {
                for (int i = 0; i < length; i++) {
                    int index = start + i;
                    inputBlock[c][i] = (index < signal[c].length) ? signal[c][index] : 0.0f;
                }
            }

            kernel.process(inputBlock, outputBlock, enabled, strength);

            for (int c = 0; c < signal.length; c++) {
                System.arraycopy(outputBlock[c], 0, output[c], start, length);
            }
        }

        return output;
    }

    static float[][] render(float[][] signal, int strength) {
        return render(signal, strength, 48000, true);
    }

    static float peak(float[] channel) {
        return Arrays.stream(channel)
                     .map(Math::abs)
                     .max()
                     .orElse(0.0f);
    }

    @Test
    void testIsolatedAndHighFrequencyPeaksBounded() {
        for (int rate : new int[]{44100, 48000, 96000}) {
            float[] signal = new float[rate];
            signal[1] = 1.0f;
            signal[127] = -1.0f;
            for (int i = 1000; i < 1100; i++) {
                signal[i] = (float) Math.sin(2 * Math.PI * 8000 * i / rate);
            }

            float previous = 1.0f;
            for (int strength : new int[]{25, 75, 100}) {
                float[][] output = render(new float[][]{signal}, strength, rate, true);
                float measured = peak(output[0]);
                double ceiling = Math.pow(10, limiterStrengthToDbfs(strength) / 20.0);
                assertTrue(measured <= ceiling + 1e-7, measured + " exceeds " + ceiling);
                assertTrue(measured < previous, "higher strength must attenuate more");
                assertTrue((double)createPeakLimiter(rate).delaySamples / rate <= 0.01);
                previous = measured;
            }
        }
    }

    @Test
    void testBypassPreservesEverySample() {
        float[] signal = new float[10000];
        for (int i = 0; i < signal.length; i++) {
            signal[i] = (float) (Math.sin(i * 0.7) * 0.8);
        }
        float[][] output = render(new float[][]{signal}, 100, 48000, false);
        Kernel kernel = createPeakLimiter(48000);
        float[] expected = Arrays.copyOfRange(signal, 0, signal.length - kernel.delaySamples);
        float[] actual = Arrays.copyOfRange(output[0], kernel.delaySamples, output[0].length);
        assertArrayEquals(expected, actual, 1e-6f);
    }

    @Test
    void testQuietSpeechBandSignalNotPermanentlyAttenuated() {
        float[] signal = new float[48000];
        for (int i = 0; i < signal.length; i++) {
            signal[i] = (float) (0.01 * Math.sin(i * 2 * Math.PI * 200 / 48000));
        }
        float[][] output = render(new float[][]{signal}, 100);
        Kernel kernel = createPeakLimiter(48000);
        float[] expected = Arrays.copyOfRange(signal, 0, signal.length - kernel.delaySamples);
        float[] actual = Arrays.copyOfRange(output[0], kernel.delaySamples, output[0].length);
        assertArrayEquals(expected, actual, 1e-6f);
    }

    @Test
    void testLinkedStereoGainPreservesBalance() {
        float[] left = new float[1000]; left[127] = 0.5f;
        float[] right = new float[1000]; right[127] = 1.0f;
        float[][] output = render(new float[][]{left, right}, 100);
        Kernel kernel = createPeakLimiter(48000);
        assertEquals(output[0][127 + kernel.delaySamples] * 2, output[1][127 + kernel.delaySamples], 1e-6);
        assertTrue(peak(output[1]) <= Math.pow(10, -30 / 20.0) + 1e-7);
    }

    @Test
    void testGainRecoversAfterTransient() {
        float[] signal = new float[48000]; signal[10] = 1.0f;
        signal[100] = Float.NaN; signal[200] = Float.POSITIVE_INFINITY;
        for (int i = 24000; i < signal.length; i++) signal[i] = 0.01f;
        float[][] output = render(new float[][]{signal}, 100);
        for (float val : output[0]) {
            assertTrue(Float.isFinite(val));
        }
        assertTrue(output[0][40000] > 0.00999);
    }

    @Test
    void testEmptyInputDrainsDelayedAudio() {
        Kernel kernel = createPeakLimiter(48000);
        float[] block = new float[128];
        Arrays.fill(block, 0.01f);
        float[] out = new float[128];
        kernel.process(new float[][]{block}, new float[][]{out}, true, 100);
        for (int n = 0; n < 4; n++) {
            kernel.process(new float[0][0], new float[][]{new float[128]}, true, 100);
        }
        assertEquals(0.0f, peak(out), 1e-7);
    }
}
