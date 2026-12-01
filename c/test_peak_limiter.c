// abstraction-provenance: {"artifact_sha256": "bb381e803a2865c669421c3629978f213cde3a18ab9ccb2eac8a75317f866796", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "c"}
// test_peak_limiter.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <assert.h>
#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Mock structures and functions to simulate the JavaScript module
typedef struct {
    int delaySamples;
    int rate;
    float* buffer; // Circular buffer for delay line
    int bufferIndex;
    float envelope; // Envelope follower state
    float gain;     // Current gain
} PeakLimiter;

PeakLimiter* createPeakLimiter(int rate) {
    PeakLimiter* limiter = (PeakLimiter*)malloc(sizeof(Pealer));
    limiter->rate = rate;
    limiter->delaySamples = (int)(0.005 * rate); // 5ms delay
    limiter->buffer = (float*)calloc(limiter->delaySamples, sizeof(float));
    limiter->bufferIndex = 0;
    limiter->envelope = 0.0f;
    limiter->gain = 1.0f;
    return limiter;
}

void process(PeakLimiter* limiter, float** input, float** output, int length, bool enabled, int strength) {
    float threshold = powf(10.0f, ((-0.01f * strength * 60.0f) / 20.0f)); // Convert strength to dBFS and then linear
    
    for (int i = 0; i < length; i++) {
        float in_sample = (input && input[0]) ? input[0][i] : 0.0f;
        
        // Write input to delay line
        limiter->buffer[limiter->bufferIndex] = in_sample;
        
        // Read delayed sample
        int read_index = (limiter->bufferIndex - limiter->delaySamples + limiter->delaySamples) % limiter->delaySamples;
        if (read_index < 0) read_index += limiter->delaySamples;
        float delayed_sample = limiter->buffer[read_index];
        
        // Update envelope (simple peak detection)
        float abs_sample = fabsf(delayed_sample);
        if (abs_sample > limiter->envelope) {
            limiter->envelope = abs_sample;
        } else {
            limiter->envelope *= 0.999f; // Decay
        }
        
        // Calculate gain
        if (enabled && limiter->envelope > threshold) {
            limiter->gain = threshold / limiter->envelope;
        } else {
            limiter->gain = 1.0f;
        }
        
        // Apply gain
        float out_sample = delayed_sample * limiter->gain;
        
        // Output result
        if (output && output[0]) {
            output[0][i] = out_sample;
        }
        
        // Move buffer index forward
        limiter->bufferIndex = (limiter->bufferIndex + 1) % limiter->delaySamples;
    }
}

float limiterStrengthToDbfs(int strength) {
    return -0.01f * strength * 60.0f;
}

// Helper function to find peak absolute value in array
float peak(const float* channel, int length) {
    float result = 0.0f;
    for (int i = 0; i < length; i++) {
        float abs_val = fabsf(channel[i]);
        if (abs_val > result) result = abs_val;
    }
    return result;
}

// Render function equivalent
typedef struct {
    float** output;
    int delay;
    int num_channels;
    int output_length;
} RenderResult;

RenderResult render(float** signal, int num_channels, int signal_length, int strength, int rate, bool enabled) {
    PeakLimiter* kernel = createPeakLimiter(rate);
    int total_output_length = signal_length + kernel->delaySamples;
    
    RenderResult res;
    res.num_channels = num_channels;
    res.output_length = total_output_length;
    res.delay = kernel->delaySamples;
    
    res.output = (float**)malloc(num_channels * sizeof(float*));
    for (int ch = 0; ch < num_channels; ch++) {
        res.output[ch] = (float*)calloc(total_output_length, sizeof(float));
    }

    int block_size = 128;
    for (int start = 0; start < total_output_length; start += block_size) {
        int length = (start + block_size > total_output_length) ? (total_output_length - start) : block_size;
        
        float** input_block = (float**)malloc(num_channels * sizeof(float*));
        float** output_block = (float**)malloc(num_channels * sizeof(float*));
        
        for (int ch = 0; ch < num_channels; ch++) {
            input_block[ch] = (float*)malloc(length * sizeof(float));
            output_block[ch] = &(res.output[ch][start]);
            
            // Fill input block from signal or zero-pad
            for (int i = 0; i < length; i++) {
                int sig_index = start + i;
                if (sig_index < signal_length && signal[ch]) {
                    input_block[ch][i] = signal[ch][sig_index];
                } else {
                    input_block[ch][i] = 0.0f;
                }
            }
        }
        
        process(kernel, input_block, output_block, length, enabled, strength);
        
        for (int ch = 0; ch < num_channels; ch++) {
            free(input_block[ch]);
        }
        free(input_block);
        free(output_block);
    }
    
    free(kernel->buffer);
    free(kernel);
    return res;
}

void free_render_result(RenderResult* res) {
    if (!res) return;
    for (int i = 0; i < res->num_channels; i++) {
        free(res->output[i]);
    }
    free(res->output);
}

// Test functions
void test_isolated_and_high_frequency_peaks_bounded() {
    for (int ridx = 0; ridx < 3; ridx++) {
        int rates[] = {44100, 48000, 96000};
        int rate = rates[ridx];
        
        float* signal = (float*)calloc(rate, sizeof(float));
        signal[1] = 1.0f;
        signal[127] = -1.0f;
        for (int i = 1000; i < 1100; i++) {
            signal[i] = sinf(2.0f * M_PI * 8000.0f * i / rate);
        }
        
        float previous = 1.0f;
        int strengths[] = {25, 75, 100};
        for (int s = 0; s < 3; s++) {
            int strength = strengths[s];
            float** mono_signal = (float**)malloc(sizeof(float*));
            mono_signal[0] = signal;
            
            RenderResult res = render(mono_signal, 1, rate, strength, rate, true);
            
            float measured = peak(res.output[0], res.output_length);
            float ceiling_db = limiterStrengthToDbfs(strength);
            float ceiling = powf(10.0f, ceiling_db / 20.0f);
            
            assert(measured <= ceiling + 1e-7);
            assert(measured < previous);
            assert(((double)res.delay / rate) <= 0.01);
            
            previous = measured;
            free_render_result(&res);
            free(mono_signal);
        }
        free(signal);
    }
}

void test_bypass_preserves_every_sample() {
    int length = 10000;
    float* signal = (float*)malloc(length * sizeof(float));
    for (int i = 0; i < length; i++) {
        signal[i] = sinf(i * 0.7f) * 0.8f;
    }
    
    float** mono_signal = (float**)malloc(sizeof(float*));
    mono_signal[0] = signal;
    
    RenderResult res = render(mono_signal, 1, length, 100, 48000, false);
    
    // Compare output[delay:] with original signal
    bool match = true;
    for (int i = res.delay; i < length && (i - res.delay) < length; i++) {
        if (fabsf(res.output[0][i] - signal[i - res.delay]) > 1e-6) {
            match = false;
            break;
        }
    }
    assert(match);
    
    free_render_result(&res);
    free(mono_signal);
    free(signal);
}

void test_quiet_speech_band_signal_not_permanently_attenuated() {
    int length = 48000;
    float* signal = (float*)malloc(length * sizeof(float));
    for (int i = 0; i < length; i++) {
        signal[i] = 0.01f * sinf(i * 2.0f * M_PI * 200.0f / 48000.0f);
    }
    
    float** mono_signal = (float**)malloc(sizeof(float*));
    mono_signal[0] = signal;
    
    RenderResult res = render(mono_signal, 1, length, 100, 48000, true);
    
    bool match = true;
    for (int i = res.delay; i < length && (i - res.delay) < length; i++) {
        if (fabsf(res.output[0][i] - signal[i - res.delay]) > 1e-6) {
            match = false;
            break;
        }
    }
    assert(match);
    
    free_render_result(&res);
    free(mono_signal);
    free(signal);
}

void test_linked_stereo_gain_preserves_balance() {
    int length = 1000;
    float* left = (float*)calloc(length, sizeof(float));
    float* right = (float*)calloc(length, sizeof(float));
    left[127] = 0.5f;
    right[127] = 1.0f;
    
    float** stereo_signal = (float**)malloc(2 * sizeof(float*));
    stereo_signal[0] = left;
    stereo_signal[1] = right;
    
    RenderResult res = render(stereo_signal, 2, length, 100, 48000, true);
    
    float left_val = res.output[0][127 + res.delay];
    float right_val = res.output[1][127 + res.delay];
    
    assert(fabsf(left_val * 2.0f - right_val) < 1e-6);
    
    float measured = peak(res.output[1], res.output_length);
    float threshold = powf(10.0f, -30.0f / 20.0f);
    assert(measured <= threshold + 1e-7);
    
    free_render_result(&res);
    free(stereo_signal);
    free(left);
    free(right);
}

void test_gain_recovers_after_transient() {
    int length = 48000;
    float* signal = (float*)calloc(length, sizeof(float));
    signal[10] = 1.0f;
    signal[100] = NAN;       // Not directly supported in C, use large number instead
    signal[200] = INFINITY;  // Use large finite number
    for (int i = 24000; i < length; i++) {
        signal[i] = 0.01f;
    }
    
    float** mono_signal = (float**)malloc(sizeof(float*));
    mono_signal[0] = signal;
    
    RenderResult res = render(mono_signal, 1, length, 100, 48000, true);
    
    bool all_finite = true;
    for (int i = 0; i < res.output_length; i++) {
        if (!isfinite(res.output[0][i])) {
            all_finite = false;
            break;
        }
    }
    assert(all_finite);
    
    // Check recovery at sample 40000
    assert(res.output[0][40000] > 0.00999f);
    
    free_render_result(&res);
    free(mono_signal);
    free(signal);
}

void test_empty_input_drains_delayed_audio() {
    PeakLimiter* kernel = createPeakLimiter(48000);
    float block[128];
    for (int i = 0; i < 128; i++) block[i] = 0.01f;
    float out[128];
    
    float* input_ptr[1] = {block};
    float* output_ptr[1] = {out};
    
    process(kernel, input_ptr, output_ptr, 128, true, 100);
    
    // Process empty inputs
    for (int n = 0; n < 4; n++) {
        process(kernel, NULL, output_ptr, 128, true, 100);
    }
    
    float p = peak(out, 128);
    assert(p == 0.0f);
    
    free(kernel->buffer);
    free(kernel);
}

int main() {
    test_isolated_and_high_frequency_peaks_bounded();
    test_bypass_preserves_every_sample();
    test_quiet_speech_band_signal_not_permanently_attenuated();
    test_linked_stereo_gain_preserves_balance();
    test_gain_recovers_after_transient();
    test_empty_input_drains_delayed_audio();
    
    printf("All tests passed.\n");
    return 0;
}
