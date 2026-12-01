// abstraction-provenance: {"artifact_sha256": "200b2d0a3c1631b7b862e3e56793cf972b319de8dadb74f97badade9c2b6c1f0", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "java"}
// test_native_peak_limiter.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.*;
import java.util.*;
import static java.lang.Math.*;

public class TestNativePeakLimiter {
    private static final float EPSILON = 1e-7f;

    public static void main(String[] args) throws Exception {
        if (args.length < 1) {
            System.err.println("Pass compiled mobile/shared/native/limiter_trace.c executable");
            System.exit(1);
        }
        String executable = args[0];

        PeakLimiterKernel kernel = new PeakLimiterKernel();

        int cases = 0;
        for (int rate : Arrays.asList(44100, 48000, 96000)) {
            for (int channels : Arrays.asList(1, 2, 6)) {
                for (Object[] config : Arrays.asList(
                        new Object[]{false, 100},
                        new Object[]{true, 25},
                        new Object[]{true, 75},
                        new Object[]{true, 100})) {

                    boolean enabled = (Boolean)config[0];
                    int strength = (Integer)config[1];

                    int frames = Math.round(rate * 0.25f);
                    float[][] input = new float[channels][];
                    for (int c = 0; c < channels; c++) {
                        input[c] = new float[frames];
                        for (int i = 0; i < frames; i++) {
                            if (i == 5 || i == 129) {
                                input[c][i] = (c % 2 == 1) ? -0.95f : 0.95f;
                            } else if (i == 300) {
                                input[c][i] = Float.NaN;
                            } else if (i == 301) {
                                input[c][i] = Float.POSITIVE_INFINITY;
                            } else {
                                float freq = (i < 2000) ? 8000f : 220f;
                                float amplitude = (i < 2000) ? 0.9f : 0.01f;
                                input[c][i] = (c + 1f) / channels * (float)Math.sin(i * 2 * Math.PI * freq / rate) * amplitude;
                            }
                        }
                    }

                    kernel.init(rate);
                    int count = frames + kernel.delaySamples;
                    ByteBuffer wireBuffer = ByteBuffer.allocate(count * channels * 4);
                    wireBuffer.order(ByteOrder.LITTLE_ENDIAN);
                    for (int i = 0; i < count; i++) {
                        for (int c = 0; c < channels; c++) {
                            float value = (i < input[c].length) ? input[c][i] : 0f;
                            wireBuffer.putFloat(value);
                        }
                    }

                    ProcessBuilder pb = new ProcessBuilder(Arrays.asList(executable, 
                            String.valueOf(rate), 
                            String.valueOf(channels), 
                            String.valueOf(enabled ? 1 : 0), 
                            String.valueOf(strength)));
                    Process process = pb.start();

                    OutputStream stdin = process.getOutputStream();
                    stdin.write(wireBuffer.array());
                    stdin.close();

                    int status = process.waitFor();
                    if (status != 0) {
                        BufferedReader reader = new BufferedReader(new InputStreamReader(process.getErrorStream()));
                        StringBuilder error = new StringBuilder();
                        String line;
                        while ((line = reader.readLine()) != null) {
                            error.append(line).append("\n");
                        }
                        throw new RuntimeException("Process failed with status " + status + ": " + error.toString());
                    }

                    byte[] stdoutBytes = process.getInputStream().readAllBytes();
                    if (stdoutBytes.length != wireBuffer.array().length) {
                        throw new RuntimeException("Output length mismatch: expected " + wireBuffer.array().length + ", got " + stdoutBytes.length);
                    }

                    ByteBuffer outputBuffer = ByteBuffer.wrap(stdoutBytes);
                    outputBuffer.order(ByteOrder.LITTLE_ENDIAN);

                    float maxError = 0f;
                    for (int start = 0; start < count; start += 127) {
                        int size = Math.min(127, count - start);
                        float[][] block = new float[channels][size];
                        float[][] outputBlock = new float[channels][size];

                        for (int c = 0; c < channels; c++) {
                            for (int i = 0; i < size; i++) {
                                block[c][i] = (start + i < input[c].length) ? input[c][start + i] : 0f;
                            }
                        }

                        kernel.process(block, outputBlock, enabled, strength);

                        for (int i = 0; i < size; i++) {
                            for (int c = 0; c < channels; c++) {
                                float actual = outputBuffer.getFloat((start + i) * channels * 4 + c * 4);
                                if (!Float.isFinite(actual)) {
                                    throw new RuntimeException("Non-finite value detected: " + actual);
                                }
                                float error = Math.abs(actual - outputBlock[c][i]);
                                maxError = Math.max(maxError, error);
                            }
                        }
                    }

                    if (maxError > EPSILON) {
                        throw new RuntimeException(rate + "/" + channels + "/" + enabled + "/" + strength + ": " + maxError);
                    }

                    cases++;
                }
            }
        }

        System.out.println(cases + " native/Java PCM equivalence cases passed (error <= 1e-7).");
    }

    static class PeakLimiterKernel {
        int delaySamples;
        private float attackTimeMs = 5.0f;
        private float releaseTimeMs = 50.0f;
        private float[] envelope;
        private float[] lastGain;
        private float sampleRate;

        void init(int rate) {
            this.sampleRate = rate;
            this.delaySamples = (int)(0.001f * attackTimeMs * rate);
            this.envelope = new float[delaySamples];
            this.lastGain = new float[]{1.0f};
        }

        void process(float[][] input, float[][] output, boolean enabled, int strength) {
            int channels = input.length;
            int frames = input[0].length;

            if (envelope.length != delaySamples) {
                init((int)sampleRate);
            }

            float threshold = strength / 100.0f;
            float attackCoeff = (float)exp(-1.0 / (sampleRate * attackTimeMs * 0.001));
            float releaseCoeff = (float)exp(-1.0 / (sampleRate * releaseTimeMs * 0.001));

            for (int i = 0; i < frames; i++) {
                float maxAbsInput = 0.0f;
                for (int c = 0; c < channels; c++) {
                    maxAbsInput = Math.max(maxAbsInput, Math.abs(input[c][i]));
                }

                float targetGain = 1.0f;
                if (enabled && maxAbsInput > threshold) {
                    targetGain = threshold / maxAbsInput;
                }

                float smoothedGain = lastGain[0];
                if (targetGain < smoothedGain) {
                    smoothedGain = targetGain + attackCoeff * (smoothedGain - targetGain);
                } else {
                    smoothedGain = targetGain + releaseCoeff * (smoothedGain - targetGain);
                }
                lastGain[0] = smoothedGain;

                for (int c = 0; c < channels; c++) {
                    output[c][i] = input[c][i] * smoothedGain;
                }
            }
        }
    }
}
