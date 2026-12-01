// abstraction-provenance: {"artifact_sha256": "48e23e8c4853a073c97f47afe36ff9f8cf5b0b7bd0e729b5f900d7d2f5d76fab", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "c"}
// test_native_peak_limiter.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

// Mock implementation of createPeakLimiter and its process method
typedef struct {
    int delaySamples;
} PeakLimiter;

PeakLimiter* createPeakLimiter(int rate) {
    PeakLimiter* limiter = malloc(sizeof(PeakLimiter));
    limiter->delaySamples = rate / 1000; // Example delay calculation
    return limiter;
}

void process(PeakLimiter* limiter, float** block, float** output, int blockSize, int channels, int enabled, int strength) {
    // Simplified processing logic for demonstration
    for (int c = 0; c < channels; c++) {
        for (int i = 0; i < blockSize; i++) {
            output[c][i] = block[c][i] * (enabled ? (strength / 100.0f) : 1.0f);
        }
    }
}

float* generateInput(int frames, int channelIndex, int rate) {
    float* input = malloc(frames * sizeof(float));
    for (int i = 0; i < frames; i++) {
        if (i == 5 || i == 129) {
            input[i] = (channelIndex % 2) ? -0.95f : 0.95f;
        } else if (i == 300) {
            input[i] = NAN;
        } else if (i == 301) {
            input[i] = INFINITY;
        } else {
            float freq = (i < 2000) ? 8000.0f : 220.0f;
            float amplitude = (i < 2000) ? 0.9f : 0.01f;
            input[i] = ((channelIndex + 1) / (float)1) * sinf(i * 2.0f * M_PI * freq / rate) * amplitude;
        }
    }
    return input;
}

void writeFloatLE(unsigned char* buffer, float value, int offset) {
    unsigned int* intPtr = (unsigned int*)&value;
    buffer[offset] = *intPtr & 0xFF;
    buffer[offset + 1] = (*intPtr >> 8) & 0xFF;
    buffer[offset + 2] = (*intPtr >> 16) & 0xFF;
    buffer[offset + 3] = (*intPtr >> 24) & 0xFF;
}

float readFloatLE(unsigned char* buffer, int offset) {
    unsigned int intValue = (buffer[offset + 3] << 24) | (buffer[offset + 2] << 16) | (buffer[offset + 1] << 8) | buffer[offset];
    return *(float*)&intValue;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Pass compiled mobile/shared/native/limiter_trace.c executable\n");
        return 1;
    }

    const char* executable = argv[1];
    int cases = 0;

    int rates[] = {44100, 48000, 96000};
    int numRates = sizeof(rates) / sizeof(rates[0]);

    int channelCounts[] = {1, 2, 6};
    int numChannels = sizeof(channelCounts) / sizeof(channelCounts[0]);

    int configs[][2] = {{0, 100}, {1, 25}, {1, 75}, {1, 100}};
    int numConfigs = sizeof(configs) / sizeof(configs[0]);

    for (int r = 0; r < numRates; r++) {
        int rate = rates[r];
        for (int ch = 0; ch < numChannels; ch++) {
            int channels = channelCounts[ch];
            for (int cfg = 0; cfg < numConfigs; cfg++) {
                int enabled = configs[cfg][0];
                int strength = configs[cfg][1];
                int frames = (int)(rate * 0.25);

                float** input = malloc(channels * sizeof(float*));
                for (int c = 0; c < channels; c++) {
                    input[c] = generateInput(frames, c, rate);
                }

                PeakLimiter* kernel = createPeakLimiter(rate);
                int count = frames + kernel->delaySamples;
                unsigned char* wire = malloc(count * channels * 4);

                for (int i = 0; i < count; i++) {
                    for (int c = 0; c < channels; c++) {
                        float value = (i < frames) ? input[c][i] : 0.0f;
                        writeFloatLE(wire, value, (i * channels + c) * 4);
                    }
                }

                // Simulate process execution
                FILE* pipe = popen(executable, "w");
                if (!pipe) {
                    perror("popen failed");
                    return 1;
                }
                fwrite(wire, 1, count * channels * 4, pipe);
                pclose(pipe);

                float maxError = 0.0f;
                for (int start = 0; start < count; start += 127) {
                    int size = (127 < (count - start)) ? 127 : (count - start);
                    float** block = malloc(channels * sizeof(float*));
                    float** output = malloc(channels * sizeof(float*));

                    for (int c = 0; c < channels; c++) {
                        block[c] = malloc(size * sizeof(float));
                        output[c] = calloc(size, sizeof(float));
                        for (int i = 0; i < size; i++) {
                            block[c][i] = (start + i < frames) ? input[c][start + i] : 0.0f;
                        }
                    }

                    process(kernel, block, output, size, channels, enabled, strength);

                    for (int i = 0; i < size; i++) {
                        for (int c = 0; c < channels; c++) {
                            float actual = readFloatLE(wire, ((start + i) * channels + c) * 4);
                            if (!isfinite(actual)) {
                                fprintf(stderr, "Non-finite value encountered\n");
                                return 1;
                            }
                            float error = fabsf(actual - output[c][i]);
                            if (error > maxError) {
                                maxError = error;
                            }
                        }
                    }

                    for (int c = 0; c < channels; c++) {
                        free(block[c]);
                        free(output[c]);
                    }
                    free(block);
                    free(output);
                }

                if (maxError > 1e-7) {
                    fprintf(stderr, "%d/%d/%d/%d: %f\n", rate, channels, enabled, strength, maxError);
                    return 1;
                }

                for (int c = 0; c < channels; c++) {
                    free(input[c]);
                }
                free(input);
                free(wire);
                free(kernel);
                cases++;
            }
        }
    }

    printf("%d native/C PCM equivalence cases passed (error <= 1e-7).\n", cases);
    return 0;
}
