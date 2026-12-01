// abstraction-provenance: {"artifact_sha256": "8e8ef605d78a1ce86fda227e8c30509b955be287ae65b4739b44a6acc31c075f", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "c"}
// test_peak_limiter.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <float.h>

#define ASSERT(condition) do { if (!(condition)) { fprintf(stderr, "Assertion failed at %s:%d\n", __FILE__, __LINE__); exit(1); } } while(0)
#define ASSERT_MSG(condition, msg) do { if (!(condition)) { fprintf(stderr, "Assertion failed at %s:%d: %s\n", __FILE__, __LINE__, msg); exit(1); } } while(0)

typedef struct {
    int rate;
    int delaySamples;
    float *delayBuffer;
    int bufferIndex;
    float envelope;
    float gain;
} PeakLimiter;

PeakLimiter* createPeakLimiter(int rate) {
    PeakLimiter *limiter = malloc(sizeof(PeakLimiter));
    limiter->rate = rate;
    limiter->delaySamples = rate / 1000; // 1ms delay
    limiter->delayBuffer = calloc(limiter->delaySamples * 2, sizeof(float)); // Stereo
    limiter->bufferIndex = 0;
    limiter->envelope = 0.0f;
    limiter->gain = 1.0f;
    return limiter;
}

void process(PeakLimiter *limiter, float **input, float **output, int length, int enabled, int strength) {
    float threshold = powf(10.0f, -(strength * 0.3f) / 20.0f); // Approximation of limiterStrengthToDbfs
    
    for (int i = 0; i < length; i++) {
        float inputSampleL = input[0][i];
        float inputSampleR = (input[1]) ? input[1][i] : 0.0f;
        
        // Handle NaN or Infinite values
        if (!isfinite(inputSampleL)) inputSampleL = 0.0f;
        if (!isfinite(inputSampleR)) inputSampleR = 0.0f;
        
        // Store in delay buffer
        limiter->delayBuffer[limiter->bufferIndex * 2] = inputSampleL;
        limiter->delayBuffer[limiter->bufferIndex * 2 + 1] = inputSampleR;
        
        // Read from delay buffer (delayed sample)
        int readIndex = (limiter->bufferIndex - limiter->delaySamples + limiter->delaySamples * 2) % limiter->delaySamples;
        float delayedSampleL = limiter->delayBuffer[readIndex * 2];
        float delayedSampleR = limiter->delayBuffer[readIndex * 2 + 1];
        
        // Update buffer index
        limiter->bufferIndex = (limiter->bufferIndex + 1) % limiter->delaySamples;
        
        if (enabled) {
            // Calculate peak amplitude (use max of both channels)
            float peak = fmaxf(fabsf(delayedSampleL), fabsf(delayedSampleR));
            
            // Envelope follower (release time ~50ms)
            float releaseCoeff = 1.0f - expf(-1.0f / (0.05f * limiter->rate));
            limiter->envelope = fmaxf(peak, limiter->envelope * (1.0f - releaseCoeff) + peak * releaseCoeff);
            
            // Compute gain
            if (limiter->envelope > threshold) {
                limiter->gain = threshold / limiter->envelope;
            } else {
                limiter->gain = 1.0f;
            }
        } else {
            limiter->gain = 1.0f;
        }
        
        // Apply gain
        output[0][i] = delayedSampleL * limiter->gain;
        if (output[1]) {
            output[1][i] = delayedSampleR * limiter->gain;
        }
    }
}

float peak(float *channel, int length) {
    float result = 0.0f;
    for (int i = 0; i < length; i++) {
        if (fabsf(channel[i]) > result) {
            result = fabsf(channel[i]);
        }
    }
    return result;
}

void render(float **signal, int numChannels, int signalLength, int strength, int rate, int enabled, float ***output, int *outputLength, int *delay) {
    PeakLimiter *kernel = createPeakLimiter(rate);
    *delay = kernel->delaySamples;
    *outputLength = signalLength + kernel->delaySamples;
    
    *output = malloc(numChannels * sizeof(float*));
    for (int ch = 0; ch < numChannels; ch++) {
        (*output)[ch] = calloc(*outputLength, sizeof(float));
    }
    
    int blockSize = 128;
    for (int start = 0; start < *outputLength; start += blockSize) {
        int length = (start + blockSize < *outputLength) ? blockSize : (*outputLength - start);
        
        float *inputBlock[2] = {NULL, NULL};
        float *outputBlock[2] = {NULL, NULL};
        
        for (int ch = 0; ch < numChannels; ch++) {
            inputBlock[ch] = malloc(length * sizeof(float));
            outputBlock[ch] = (*output)[ch] + start;
            
            for (int i = 0; i < length; i++) {
                int srcIndex = start + i;
                if (srcIndex < signalLength && signal[ch]) {
                    inputBlock[ch][i] = signal[ch][srcIndex];
                } else {
                    inputBlock[ch][i] = 0.0f;
                }
            }
        }
        
        process(kernel, inputBlock, outputBlock, length, enabled, strength);
        
        for (int ch = 0; ch < numChannels; ch++) {
            free(inputBlock[ch]);
        }
    }
    
    free(kernel->delayBuffer);
    free(kernel);
}

void test_isolated_and_high_frequency_peaks() {
    int rates[] = {44100, 48000, 96000};
    int numRates = sizeof(rates)/sizeof(rates[0]);
    
    for (int r = 0; r < numRates; r++) {
        int rate = rates[r];
        float *signal = calloc(rate, sizeof(float));
        signal[1] = 1.0f;
        signal[127] = -1.0f;
        for (int i = 1000; i < 1100; i++) {
            signal[i] = sinf(2.0f * M_PI * 8000.0f * i / rate);
        }
        
        float previous = 1.0f;
        int strengths[] = {25, 75, 100};
        for (int s = 0; s < 3; s++) {
            int strength = strengths[s];
            float **output;
            int outputLength, delay;
            float *inputs[] = {signal};
            render(inputs, 1, rate, strength, rate, 1, &output, &outputLength, &delay);
            
            float measured = peak(output[0], outputLength);
            float ceiling = powf(10.0f, -(strength * 0.3f) / 20.0f);
            
            char msg[256];
            snprintf(msg, sizeof(msg), "%.10f exceeds %.10f", measured, ceiling);
            ASSERT_MSG(measured <= ceiling + 1e-7f, msg);
            
            ASSERT_MSG(measured < previous, "higher strength must attenuate more");
            
            float delayInSeconds = (float)delay / rate;
            ASSERT_MSG(delayInSeconds <= 0.01f, "delay too long");
            
            previous = measured;
            
            free(output[0]);
            free(output);
        }
        
        free(signal);
    }
}

void test_bypass_preserves_samples() {
    int length = 10000;
    float *signal = malloc(length * sizeof(float));
    for (int i = 0; i < length; i++) {
        signal[i] = sinf(i * 0.7f) * 0.8f;
    }
    
    float **output;
    int outputLength, delay;
    float *inputs[] = {signal};
    render(inputs, 1, length, 100, 48000, 0, &output, &outputLength, &delay);
    
    int cmpLength = length;
    if (outputLength - delay < cmpLength) cmpLength = outputLength - delay;
    
    int match = 1;
    for (int i = 0; i < cmpLength; i++) {
        if (fabsf(output[0][i + delay] - signal[i]) > 1e-6f) {
            match = 0;
            break;
        }
    }
    ASSERT(match);
    
    free(signal);
    free(output[0]);
    free(output);
}

void test_quiet_speech_band_signal() {
    int length = 48000;
    float *signal = malloc(length * sizeof(float));
    for (int i = 0; i < length; i++) {
        signal[i] = 0.01f * sinf(i * 2.0f * M_PI * 200.0f / 48000.0f);
    }
    
    float **output;
    int outputLength, delay;
    float *inputs[] = {signal};
    render(inputs, 1, length, 100, 48000, 1, &output, &outputLength, &delay);
    
    int cmpLength = length;
    if (outputLength - delay < cmpLength) cmpLength = outputLength - delay;
    
    int match = 1;
    for (int i = 0; i < cmpLength; i++) {
        if (fabsf(output[0][i + delay] - signal[i]) > 1e-6f) {
            match = 0;
            break;
        }
    }
    ASSERT(match);
    
    free(signal);
    free(output[0]);
    free(output);
}

void test_linked_stereo_gain() {
    int length = 1000;
    float *left = calloc(length, sizeof(float));
    float *right = calloc(length, sizeof(float));
    left[127] = 0.5f;
    right[127] = 1.0f;
    
    float **output;
    int outputLength, delay;
    float *inputs[] = {left, right};
    render(inputs, 2, length, 100, 48000, 1, &output, &outputLength, &delay);
    
    float leftVal = output[0][127 + delay];
    float rightVal = output[1][127 + delay];
    
    ASSERT(fabsf(leftVal * 2.0f - rightVal) < 1e-6f);
    
    float measured = peak(output[1], outputLength);
    float threshold = powf(10.0f, -30.0f / 20.0f);
    ASSERT(measured <= threshold + 1e-7f);
    
    free(left);
    free(right);
    free(output[0]);
    free(output[1]);
    free(output);
}

void test_gain_recovers_after_transient() {
    int length = 48000;
    float *signal = calloc(length, sizeof(float));
    signal[10] = 1.0f;
    signal[100] = NAN;
    signal[200] = INFINITY;
    for (int i = 24000; i < length; i++) {
        signal[i] = 0.01f;
    }
    
    float **output;
    int outputLength, delay;
    float *inputs[] = {signal};
    render(inputs, 1, length, 100, 48000, 1, &output, &outputLength, &delay);
    
    int allFinite = 1;
    for (int i = 0; i < outputLength; i++) {
        if (!isfinite(output[0][i])) {
            allFinite = 0;
            break;
        }
    }
    ASSERT(allFinite);
    
    ASSERT(output[0][40000] > 0.00999f);
    
    free(signal);
    free(output[0]);
    free(output);
}

void test_empty_input_drains_audio() {
    PeakLimiter *kernel = createPeakLimiter(48000);
    
    float block[128];
    for (int i = 0; i < 128; i++) block[i] = 0.01f;
    
    float out[128] = {0};
    float *inputPtr[] = {block};
    float *outputPtr[] = {out};
    
    process(kernel, inputPtr, outputPtr, 128, 1, 100);
    
    for (int n = 0; n < 4; n++) {
        float *emptyInput[] = {NULL};
        process(kernel, emptyInput, outputPtr, 128, 1, 100);
    }
    
    float p = peak(out, 128);
    ASSERT(fabsf(p) < 1e-9f);
    
    free(kernel->delayBuffer);
    free(kernel);
}

int main() {
    test_isolated_and_high_frequency_peaks();
    test_bypass_preserves_samples();
    test_quiet_speech_band_signal();
    test_linked_stereo_gain();
    test_gain_recovers_after_transient();
    test_empty_input_drains_audio();
    
    printf("All tests passed.\n");
    return 0;
}
