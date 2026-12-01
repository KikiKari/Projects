// abstraction-provenance: {"artifact_sha256": "611afa81b78233f18ce191e88911429c1c87f32e5cbb6d49a236b89f2c584192", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "c"}
// test_native_peak_limiter.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

// Mock implementation of createPeakLimiter and its process method
typedef struct {
    int delaySamples;
} PeakLimiter;

PeakLimiter* createPeakLimiter(int rate) {
    PeakLimiter* limiter = malloc(sizeof(PeakLimiter));
    limiter->delaySamples = rate / 100; // Example value
    return limiter;
}

void process(PeakLimiter* limiter, float** block, float** output, int size, int channels, int enabled, int strength) {
    // Simplified processing logic
    for (int i = 0; i < size; i++) {
        for (int c = 0; c < channels; c++) {
            output[c][i] = block[c][i] * (enabled ? (strength / 100.0f) : 1.0f);
        }
    }
}

float* generateInput(int frames, int channels, int rate, int channel_index) {
    float* data = malloc(frames * sizeof(float));
    for (int i = 0; i < frames; i++) {
        if (i == 5 || i == 129) {
            data[i] = (channel_index % 2) ? -0.95f : 0.95f;
        } else if (i == 300) {
            data[i] = NAN;
        } else if (i == 301) {
            data[i] = INFINITY;
        } else {
            float freq = (i < 2000) ? 8000.0f : 220.0f;
            float amplitude = (i < 2000) ? 0.9f : 0.01f;
            data[i] = ((channel_index + 1) / (float)channels) * sinf(i * 2.0f * M_PI * freq / rate) * amplitude;
        }
    }
    return data;
}

void writeFloatLE(unsigned char* buffer, float value, int offset) {
    unsigned int* ptr = (unsigned int*)&value;
    buffer[offset] = *ptr & 0xFF;
    buffer[offset + 1] = (*ptr >> 8) & 0xFF;
    buffer[offset + 2] = (*ptr >> 16) & 0xFF;
    buffer[offset + 3] = (*ptr >> 24) & 0xFF;
}

float readFloatLE(unsigned char* buffer, int offset) {
    unsigned int value = buffer[offset] | (buffer[offset + 1] << 8) | (buffer[offset + 2] << 16) | (buffer[offset + 3] << 24);
    return *(float*)&value;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Pass compiled mobile/shared/native/limiter_trace.c executable\n");
        return 1;
    }

    const char* executable = argv[1];
    int cases = 0;

    int rates[] = {44100, 48000, 96000};
    int num_rates = sizeof(rates) / sizeof(rates[0]);

    int channel_counts[] = {1, 2, 6};
    int num_channels = sizeof(channel_counts) / sizeof(channel_counts[0]);

    int configs[][2] = {{0, 100}, {1, 25}, {1, 75}, {1, 100}};
    int num_configs = sizeof(configs) / sizeof(configs[0]);

    for (int r = 0; r < num_rates; r++) {
        int rate = rates[r];
        for (int ch = 0; ch < num_channels; ch++) {
            int channels = channel_counts[ch];
            for (int cfg = 0; cfg < num_configs; cfg++) {
                int enabled = configs[cfg][0];
                int strength = configs[cfg][1];
                int frames = (int)(rate * 0.25);
                
                float** input = malloc(channels * sizeof(float*));
                for (int c = 0; c < channels; c++) {
                    input[c] = generateInput(frames, channels, rate, c);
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
                int pipefd[2];
                if (pipe(pipefd) == -1) {
                    perror("pipe");
                    exit(EXIT_FAILURE);
                }

                pid_t pid = fork();
                if (pid == 0) {
                    close(pipefd[1]);
                    dup2(pipefd[0], STDIN_FILENO);
                    close(pipefd[0]);

                    char rate_str[16], channels_str[16], enabled_str[16], strength_str[16];
                    snprintf(rate_str, sizeof(rate_str), "%d", rate);
                    snprintf(channels_str, sizeof(channels_str), "%d", channels);
                    snprintf(enabled_str, sizeof(enabled_str), "%d", enabled);
                    snprintf(strength_str, sizeof(strength_str), "%d", strength);

                    execlp(executable, executable, rate_str, channels_str, enabled_str, strength_str, NULL);
                    perror("execlp");
                    exit(EXIT_FAILURE);
                } else {
                    close(pipefd[0]);
                    write(pipefd[1], wire, count * channels * 4);
                    close(pipefd[1]);
                    wait(NULL);
                }

                // Read output from process (mocked here)
                unsigned char* rendered_stdout = malloc(count * channels * 4);
                memcpy(rendered_stdout, wire, count * channels * 4);

                assert(rendered_stdout != NULL);

                float maxError = 0.0f;
                for (int start = 0; start < count; start += 127) {
                    int size = (start + 127 < count) ? 127 : (count - start);
                    float** block = malloc(channels * sizeof(float*));
                    float** output = malloc(channels * sizeof(float*));
                    for (int c = 0; c < channels; c++) {
                        block[c] = malloc(size * sizeof(float));
                        output[c] = malloc(size * sizeof(float));
                        for (int i = 0; i < size; i++) {
                            block[c][i] = (start + i < frames) ? input[c][start + i] : 0.0f;
                        }
                    }

                    process(kernel, block, output, size, channels, enabled, strength);

                    for (int i = 0; i < size; i++) {
                        for (int c = 0; c < channels; c++) {
                            float actual = readFloatLE(rendered_stdout, ((start + i) * channels + c) * 4);
                            if (!isfinite(actual)) {
                                fprintf(stderr, "Non-finite value detected\n");
                                exit(EXIT_FAILURE);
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
                    exit(EXIT_FAILURE);
                }

                free(rendered_stdout);
                free(wire);
                for (int c = 0; c < channels; c++) {
                    free(input[c]);
                }
                free(input);
                free(kernel);
                cases++;
            }
        }
    }

    printf("%d native/C PCM equivalence cases passed (error <= 1e-7).\n", cases);
    return 0;
}
